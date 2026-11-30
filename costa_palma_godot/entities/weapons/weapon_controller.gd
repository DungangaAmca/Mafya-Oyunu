class_name WeaponController
extends Node3D
## Oyuncu silah değişimi, ateş etme, geri tepme, şarjör, bomba atma ve mobil nişan yardımı.

@export var equipped_weapons: Array[WeaponData] = []
@export var aim_assist_cone_deg: float = 7.5

@onready var owner_player: PlayerController = get_parent().get_parent() as PlayerController
@onready var camera_rig: ThirdPersonCamera = owner_player.get_node("CameraRig")

var current_index: int = 0
var _clip_ammo: Dictionary = {}
var _reserve_ammo: Dictionary = {}
var _fire_cooldown: float = 0.0
var _reload_timer: float = 0.0
var _current_spread_deg: float = 1.0
var _crime_ping_cd: float = 0.0


func _ready() -> void:
	if equipped_weapons.is_empty():
		equipped_weapons = [
			load("res://config/weapons/pistol_9mm.tres"),
			load("res://config/weapons/shotgun_12g.tres"),
			load("res://config/weapons/smg_mac90.tres"),
			load("res://config/weapons/rifle_car86.tres"),
			load("res://config/weapons/grenade_m67.tres")
		]
	for w in equipped_weapons:
		_clip_ammo[w.weapon_id] = w.clip_size
		_reserve_ammo[w.weapon_id] = w.max_reserve_ammo
	call_deferred("_emit_weapon_ui")


func _process(delta: float) -> void:
	if owner_player.current_state == PlayerController.State.IN_VEHICLE:
		return
	if _fire_cooldown > 0.0: _fire_cooldown -= delta
	if _crime_ping_cd > 0.0: _crime_ping_cd -= delta
	if _reload_timer > 0.0:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
	
	var w := get_current_weapon()
	_current_spread_deg = lerpf(_current_spread_deg, w.base_spread_deg, 8.0 * delta)
	EventBus.crosshair_spread_changed.emit(_current_spread_deg * 5.0)
	
	if InputManager.is_action_just_pressed(&"weapon_next"):
		switch_weapon((current_index + 1) % equipped_weapons.size())
	_check_number_keys()
	
	if InputManager.is_action_just_pressed(&"reload") and _reload_timer <= 0.0:
		_start_reload()
	if InputManager.is_action_just_pressed(&"throw_grenade"):
		_throw_grenade()
		return
	
	var is_aiming := InputManager.is_action_held(&"aim")
	camera_rig.set_aim_fx(is_aiming)
	
	var wants_fire := InputManager.is_action_held(&"fire") if w.is_automatic else InputManager.is_action_just_pressed(&"fire")
	if wants_fire and _fire_cooldown <= 0.0 and _reload_timer <= 0.0:
		if w.weapon_type == WeaponData.WeaponType.GRENADE:
			_throw_grenade()
		else:
			_fire_hitscan(w, is_aiming)


func get_current_weapon() -> WeaponData:
	return equipped_weapons[current_index]


func switch_weapon(idx: int) -> void:
	if idx < 0 or idx >= equipped_weapons.size() or idx == current_index:
		return
	current_index = idx
	_reload_timer = 0.0
	_emit_weapon_ui()


func _check_number_keys() -> void:
	var keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
	for i in range(mini(keys.size(), equipped_weapons.size())):
		if Input.is_key_pressed(keys[i]):
			switch_weapon(i)
			return


func _fire_hitscan(w: WeaponData, is_aiming: bool) -> void:
	var clip: int = _clip_ammo[w.weapon_id]
	if clip <= 0:
		_start_reload()
		return
	_clip_ammo[w.weapon_id] = clip - 1
	_fire_cooldown = 1.0 / w.fire_rate_rps
	
	var cam := camera_rig.camera
	var ray_origin := cam.global_position
	var aim_dir := -cam.global_transform.basis.z
	if InputManager.is_touch_mode:
		aim_dir = _apply_mobile_aim_assist(ray_origin, aim_dir, w.effective_range)
	
	var spread_mult := 0.55 if is_aiming else 1.0
	var space := get_world_3d().direct_space_state
	
	for _p in range(w.pellets_per_shot):
		var spread_rad := deg_to_rad(_current_spread_deg * spread_mult)
		var dir := aim_dir
		dir = dir.rotated(cam.global_transform.basis.x, randf_range(-spread_rad, spread_rad))
		dir = dir.rotated(cam.global_transform.basis.y, randf_range(-spread_rad, spread_rad))
		var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + dir * w.effective_range, 1 | 4)
		query.exclude = [owner_player.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			PoolManager.spawn_impact_spark(hit["position"], hit["normal"])
			var col: Object = hit["collider"]
			if col is Node:
				var hc := (col as Node).get_node_or_null("HealthComponent") as HealthComponent
				if hc:
					var was_alive := not hc.is_dead
					hc.take_damage(w.damage, owner_player)
					EventBus.hit_marker_triggered.emit(was_alive and hc.is_dead)
				elif col is BaseVehicle:
					(col as BaseVehicle).apply_damage(w.damage * 0.7)
	
	_current_spread_deg = minf(w.max_spread_deg, _current_spread_deg + w.spread_per_shot_deg)
	camera_rig.add_recoil(w.recoil_pitch_deg, randf_range(-w.recoil_yaw_deg, w.recoil_yaw_deg))
	EventBus.camera_shake_requested.emit(0.025, 0.07)
	if _crime_ping_cd <= 0.0:
		_crime_ping_cd = 0.8
		EventBus.crime_committed.emit(&"gunfire", 6.0, owner_player.global_position)
	_emit_weapon_ui()


func _apply_mobile_aim_assist(origin: Vector3, forward_dir: Vector3, max_range: float) -> Vector3:
	var best_dir := forward_dir
	var best_angle := deg_to_rad(aim_assist_cone_deg)
	for node in get_tree().get_nodes_in_group(&"enemy"):
		if not (node is Node3D): continue
		var enemy := node as Node3D
		var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if hc and hc.is_dead: continue
		var target_pos := enemy.global_position + Vector3.UP * 1.15
		if origin.distance_to(target_pos) > max_range: continue
		var to_enemy := (target_pos - origin).normalized()
		var angle := forward_dir.angle_to(to_enemy)
		if angle < best_angle:
			best_angle = angle
			best_dir = to_enemy
	return forward_dir.slerp(best_dir, 0.7)


func _throw_grenade() -> void:
	var gren_id := &"grenade_m67"
	var count: int = _reserve_ammo.get(gren_id, 0)
	if count <= 0:
		return
	_reserve_ammo[gren_id] = count - 1
	_fire_cooldown = 0.8
	var g := FragGrenade.new()
	g.thrower = owner_player
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.14
	col.shape = sph
	g.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	mesh_inst.mesh = sm
	g.add_child(mesh_inst)
	get_tree().current_scene.add_child(g)
	var cam := camera_rig.camera
	g.global_position = owner_player.global_position + Vector3.UP * 1.5 - cam.global_transform.basis.z * 0.7
	g.linear_velocity = (-cam.global_transform.basis.z * 14.0) + Vector3.UP * 5.0
	_emit_weapon_ui()


func _start_reload() -> void:
	var w := get_current_weapon()
	if _clip_ammo[w.weapon_id] >= w.clip_size or _reserve_ammo[w.weapon_id] <= 0:
		return
	_reload_timer = w.reload_time


func _finish_reload() -> void:
	var w := get_current_weapon()
	var needed := w.clip_size - int(_clip_ammo[w.weapon_id])
	var available := mini(needed, int(_reserve_ammo[w.weapon_id]))
	_clip_ammo[w.weapon_id] += available
	_reserve_ammo[w.weapon_id] -= available
	_emit_weapon_ui()


func _emit_weapon_ui() -> void:
	var w := get_current_weapon()
	EventBus.weapon_equipped.emit(w.display_name, w.weapon_type)
	EventBus.weapon_ammo_changed.emit(_clip_ammo[w.weapon_id], _reserve_ammo[w.weapon_id])
