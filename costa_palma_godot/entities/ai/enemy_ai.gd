class_name EnemyAI
extends CharacterBody3D
## Siper alan, kuşatan ve takviye çağıran mafya düşman yapay zekası.

enum AIState { IDLE, ENGAGE, SEEK_COVER, IN_COVER, FLANK, DEAD }

@export var faction_id: StringName = &"moretti_syndicate"
@export var sight_range: float = 28.0
@export var move_speed: float = 4.0
@export var fire_damage: float = 9.0
@export var burst_count: int = 3
@export var is_flanker: bool = false

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var health: HealthComponent = $HealthComponent
@onready var visual_root: Node3D = $VisualRoot

var state: AIState = AIState.IDLE
var _target_player: Node3D = null
var _cover_pos: Vector3 = Vector3.ZERO
var _state_timer: float = 0.0
var _fire_timer: float = 0.0
var _burst_left: int = 0
var _called_reinforcements: bool = false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_to_group(&"enemy")
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	EventBus.reinforcements_requested.connect(_on_reinforcements_requested)


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	if _target_player == null:
		_target_player = get_tree().get_first_node_in_group(&"player") as Node3D
	
	match state:
		AIState.IDLE: _process_idle()
		AIState.ENGAGE: _process_engage(delta)
		AIState.SEEK_COVER: _process_seek_cover(delta)
		AIState.IN_COVER: _process_in_cover(delta)
		AIState.FLANK: _process_flank(delta)
	move_and_slide()


func _process_idle() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _target_player and _can_see_target(_target_player):
		_alert_and_engage()


func _alert_and_engage() -> void:
	if not _called_reinforcements:
		_called_reinforcements = true
		EventBus.reinforcements_requested.emit(global_position, faction_id)
	if is_flanker:
		state = AIState.FLANK
		_state_timer = 4.0
	elif _find_cover_point():
		state = AIState.SEEK_COVER
	else:
		state = AIState.ENGAGE


func _process_engage(delta: float) -> void:
	if _target_player == null: return
	var dist := global_position.distance_to(_target_player.global_position)
	if dist > 11.0:
		_move_toward_point(_target_player.global_position, delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, 10.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 10.0 * delta)
	_look_at_target(_target_player.global_position, delta)
	_handle_shooting(delta)


func _process_seek_cover(delta: float) -> void:
	if global_position.distance_to(_cover_pos) < 1.1:
		state = AIState.IN_COVER
		_state_timer = randf_range(1.2, 2.2)
		return
	_move_toward_point(_cover_pos, delta)


func _process_in_cover(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_timer -= delta
	if _target_player:
		_look_at_target(_target_player.global_position, delta)
	if _state_timer <= 0.0:
		_handle_shooting(delta)
		if _burst_left <= 0:
			_state_timer = randf_range(1.5, 2.6)
			if randf() < 0.25 and _find_cover_point():
				state = AIState.SEEK_COVER


func _process_flank(delta: float) -> void:
	if _target_player == null: return
	var to_player := (_target_player.global_position - global_position).normalized()
	var side := Vector3.UP.cross(to_player).normalized()
	var flank_pos := _target_player.global_position + side * 8.0 - to_player * 4.0
	_move_toward_point(flank_pos, delta)
	_look_at_target(_target_player.global_position, delta)
	_handle_shooting(delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = AIState.ENGAGE


func _handle_shooting(delta: float) -> void:
	if _target_player == null or not _can_see_target(_target_player):
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		if _burst_left <= 0:
			_burst_left = burst_count
		_fire_at_player()
		_burst_left -= 1
		_fire_timer = 0.22 if _burst_left > 0 else randf_range(1.1, 1.8)


func _fire_at_player() -> void:
	var origin := global_position + Vector3.UP * 1.4
	var target := _target_player.global_position + Vector3.UP * 1.1
	var dir := (target - origin).normalized()
	dir = dir.rotated(Vector3.UP, randf_range(-0.07, 0.07))
	dir = dir.rotated(visual_root.global_transform.basis.x, randf_range(-0.05, 0.05))
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * sight_range, 1 | 2)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		PoolManager.spawn_impact_spark(hit["position"], hit["normal"])
		var col: Object = hit["collider"]
		if col is Node:
			var hc := (col as Node).get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.take_damage(fire_damage, self)


func _find_cover_point() -> bool:
	if _target_player == null: return false
	var best_pt: Vector3 = Vector3.ZERO
	var best_dist: float = 20.0
	var space := get_world_3d().direct_space_state
	for node in get_tree().get_nodes_in_group(&"cover_point"):
		if not (node is Node3D): continue
		var pt := (node as Node3D).global_position
		var d := global_position.distance_to(pt)
		if d < best_dist:
			var q := PhysicsRayQueryParameters3D.create(pt + Vector3.UP * 0.7, _target_player.global_position + Vector3.UP * 1.1, 1)
			if not space.intersect_ray(q).is_empty():
				best_dist = d
				best_pt = pt
	if best_dist < 20.0:
		_cover_pos = best_pt
		return true
	return false


func _move_toward_point(dest: Vector3, delta: float) -> void:
	nav_agent.target_position = dest
	var next_pt := nav_agent.get_next_path_position()
	var dir := (next_pt - global_position)
	if dir.length_squared() < 0.05:
		dir = dest - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.01:
		dir = dir.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		_look_at_target(global_position + dir, delta)


func _look_at_target(pos: Vector3, delta: float) -> void:
	var dir := pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)


func _can_see_target(target: Node3D) -> bool:
	if global_position.distance_to(target.global_position) > sight_range:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.4, target.global_position + Vector3.UP * 1.1, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _on_damaged(_amount: float, attacker: Node3D) -> void:
	if attacker != null and state == AIState.IDLE:
		_target_player = attacker
		_alert_and_engage()


func _on_reinforcements_requested(target_pos: Vector3, req_faction: StringName) -> void:
	if state == AIState.IDLE and req_faction == faction_id and global_position.distance_to(target_pos) < 30.0:
		state = AIState.ENGAGE


func _on_died(attacker: Node3D) -> void:
	state = AIState.DEAD
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", true)
	visual_root.rotation.x = deg_to_rad(-85.0)
	EventBus.enemy_killed.emit(self, attacker)
	await get_tree().create_timer(6.0).timeout
	queue_free()
