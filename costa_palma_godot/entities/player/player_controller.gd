class_name PlayerController
extends CharacterBody3D
## Ana karakter (Mateo) kontrolcüsü: yaya mekanikleri, siper, yakın dövüş ve araca binme/inme.

enum State { IDLE, MOVE, SPRINT, AIR, COVER, MELEE, IN_VEHICLE }

@export var config: PlayerConfig

@onready var body_collision: CollisionShape3D = $CollisionShape3D
@onready var visual_root: Node3D = $VisualRoot
@onready var camera_rig: ThirdPersonCamera = $CameraRig
@onready var melee_hitbox: Area3D = $VisualRoot/MeleeHitbox
@onready var health: HealthComponent = $HealthComponent

var current_state: State = State.IDLE
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stamina: float = 100.0
var _stamina_regen_cooldown: float = 0.0
var _cover_normal: Vector3 = Vector3.ZERO
var _melee_combo_index: int = 0
var _melee_attack_timer: float = 0.0
var _melee_combo_window_timer: float = 0.0
var _melee_lunge_dir: Vector3 = Vector3.ZERO

var _nearby_vehicle: BaseVehicle = null
var _current_vehicle: BaseVehicle = null


func _ready() -> void:
	add_to_group(&"player")
	if config == null:
		config = load("res://config/default_player_config.tres")
	_stamina = config.max_stamina
	melee_hitbox.monitoring = false
	
	if health:
		health.health_changed.connect(func(cur: float, mx: float): EventBus.player_health_changed.emit(cur, mx))
		EventBus.player_health_changed.emit(health.current_health, health.max_health)
	
	EventBus.interactable_vehicle_changed.connect(_on_nearby_vehicle_changed)
	EventBus.player_stamina_changed.emit(_stamina, config.max_stamina)
	EventBus.player_state_changed.emit(_state_to_name(current_state))


func _physics_process(delta: float) -> void:
	if current_state == State.IN_VEHICLE:
		if _current_vehicle and is_instance_valid(_current_vehicle):
			global_position = _current_vehicle.global_position
		return
	
	_update_timers(delta)
	_handle_state_transitions()
	
	match current_state:
		State.IDLE, State.MOVE, State.SPRINT:
			_process_ground_movement(delta)
		State.AIR:
			_process_air_movement(delta)
		State.COVER:
			_process_cover_movement(delta)
		State.MELEE:
			_process_melee(delta)
	
	_update_stamina(delta)
	move_and_slide()
	camera_rig.set_sprint_fx(current_state == State.SPRINT)
	camera_rig.set_cover_fx(current_state == State.COVER)


func _on_nearby_vehicle_changed(vehicle: Node3D) -> void:
	_nearby_vehicle = vehicle as BaseVehicle


func _enter_vehicle(vehicle: BaseVehicle) -> void:
	_current_vehicle = vehicle
	_set_state(State.IN_VEHICLE)
	body_collision.disabled = true
	visual_root.visible = false
	velocity = Vector3.ZERO
	vehicle.enter_driver(self)


func on_exit_vehicle(safe_world_pos: Vector3) -> void:
	_current_vehicle = null
	global_position = safe_world_pos
	body_collision.disabled = false
	visual_root.visible = true
	_set_state(State.IDLE)


func _update_timers(delta: float) -> void:
	if _stamina_regen_cooldown > 0.0:
		_stamina_regen_cooldown -= delta
	if _melee_combo_window_timer > 0.0:
		_melee_combo_window_timer -= delta
	else:
		_melee_combo_index = 0


func _handle_state_transitions() -> void:
	if current_state == State.MELEE:
		return
	if _nearby_vehicle != null and is_instance_valid(_nearby_vehicle) and InputManager.is_action_just_pressed(&"interact"):
		_enter_vehicle(_nearby_vehicle)
		return
	if not is_on_floor():
		_set_state(State.AIR)
		return
	if InputManager.is_action_just_pressed("jump"):
		velocity.y = config.jump_velocity
		_set_state(State.AIR)
		return
	if InputManager.is_action_just_pressed("cover"):
		if current_state == State.COVER:
			_set_state(State.IDLE)
		elif _try_enter_cover():
			_set_state(State.COVER)
		return
	if InputManager.is_action_just_pressed("melee") and _stamina >= config.melee_stamina_cost:
		_start_melee_attack()
		return
	if current_state == State.COVER:
		return
	
	var move_input := InputManager.get_move_vector()
	if move_input.length() > 0.1:
		var wants_sprint := InputManager.is_action_held("sprint") and _stamina > 5.0
		_set_state(State.SPRINT if wants_sprint else State.MOVE)
	else:
		_set_state(State.IDLE)


func _process_ground_movement(delta: float) -> void:
	var move_dir := _get_camera_relative_move_dir()
	var target_speed := config.sprint_speed if current_state == State.SPRINT else config.walk_speed
	if move_dir != Vector3.ZERO:
		velocity.x = lerpf(velocity.x, move_dir.x * target_speed, config.ground_acceleration * delta)
		velocity.z = lerpf(velocity.z, move_dir.z * target_speed, config.ground_acceleration * delta)
		_rotate_visual_toward(move_dir, delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, config.ground_deceleration * delta)
		velocity.z = lerpf(velocity.z, 0.0, config.ground_deceleration * delta)
	velocity.y = 0.0


func _process_air_movement(delta: float) -> void:
	velocity.y -= _gravity * config.gravity_multiplier * delta
	var move_dir := _get_camera_relative_move_dir()
	if move_dir != Vector3.ZERO:
		velocity.x = lerpf(velocity.x, move_dir.x * config.walk_speed, config.air_acceleration * delta)
		velocity.z = lerpf(velocity.z, move_dir.z * config.walk_speed, config.air_acceleration * delta)
	if is_on_floor() and velocity.y <= 0.0:
		_set_state(State.IDLE)


func _try_enter_cover() -> bool:
	var space_state := get_world_3d().direct_space_state
	var forward_dir := -visual_root.global_transform.basis.z.normalized()
	var origin := global_position + Vector3.UP * config.cover_ray_height
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward_dir * config.cover_detect_distance, config.cover_collision_mask)
	query.exclude = [get_rid()]
	var hit := space_state.intersect_ray(query)
	if hit.is_empty() or absf(hit["normal"].y) > 0.35:
		return false
	_cover_normal = Vector3(hit["normal"].x, 0.0, hit["normal"].z).normalized()
	global_position.x = hit["position"].x + _cover_normal.x * config.cover_wall_offset
	global_position.z = hit["position"].z + _cover_normal.z * config.cover_wall_offset
	return true


func _process_cover_movement(delta: float) -> void:
	var wall_right := Vector3.UP.cross(_cover_normal).normalized()
	var move_dir := _get_camera_relative_move_dir()
	if move_dir.dot(_cover_normal) > 0.78:
		_set_state(State.IDLE)
		return
	var shimmy := move_dir.dot(wall_right)
	var next_origin := global_position + Vector3.UP * config.cover_ray_height + wall_right * shimmy * 0.35
	var query := PhysicsRayQueryParameters3D.create(next_origin, next_origin - _cover_normal * (config.cover_wall_offset + 0.45), config.cover_collision_mask)
	query.exclude = [get_rid()]
	var has_wall := not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	if has_wall and absf(shimmy) > 0.1:
		var slide_vel := wall_right * shimmy * config.cover_move_speed
		velocity.x = lerpf(velocity.x, slide_vel.x, config.ground_acceleration * delta)
		velocity.z = lerpf(velocity.z, slide_vel.z, config.ground_acceleration * delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, config.ground_deceleration * delta)
		velocity.z = lerpf(velocity.z, 0.0, config.ground_deceleration * delta)
	_rotate_visual_toward(_cover_normal, delta * 1.5)
	velocity.y = 0.0


func _start_melee_attack() -> void:
	_stamina = maxf(0.0, _stamina - config.melee_stamina_cost)
	_stamina_regen_cooldown = config.stamina_regen_delay
	_melee_combo_index = (_melee_combo_index % 3) + 1
	_melee_attack_timer = config.melee_attack_duration
	_melee_combo_window_timer = config.melee_combo_window + config.melee_attack_duration
	var input_dir := _get_camera_relative_move_dir()
	_melee_lunge_dir = input_dir if input_dir != Vector3.ZERO else -visual_root.global_transform.basis.z.normalized()
	melee_hitbox.monitoring = true
	_set_state(State.MELEE)
	EventBus.player_melee_triggered.emit(_melee_combo_index)
	EventBus.camera_shake_requested.emit(0.03 * _melee_combo_index, 0.12)


func _process_melee(delta: float) -> void:
	_melee_attack_timer -= delta
	_rotate_visual_toward(_melee_lunge_dir, delta * 2.0)
	var lunge := clampf(_melee_attack_timer / config.melee_attack_duration, 0.0, 1.0)
	velocity.x = _melee_lunge_dir.x * config.melee_lunge_speed * lunge
	velocity.z = _melee_lunge_dir.z * config.melee_lunge_speed * lunge
	if not is_on_floor():
		velocity.y -= _gravity * config.gravity_multiplier * delta
	if _melee_attack_timer <= 0.0:
		melee_hitbox.monitoring = false
		_set_state(State.IDLE)


func _update_stamina(delta: float) -> void:
	var prev := _stamina
	if current_state == State.SPRINT:
		_stamina = maxf(0.0, _stamina - config.sprint_stamina_cost * delta)
		_stamina_regen_cooldown = config.stamina_regen_delay
	elif _stamina_regen_cooldown <= 0.0 and _stamina < config.max_stamina:
		_stamina = minf(config.max_stamina, _stamina + config.stamina_regen_rate * delta)
	if not is_equal_approx(prev, _stamina):
		EventBus.player_stamina_changed.emit(_stamina, config.max_stamina)


func _get_camera_relative_move_dir() -> Vector3:
	var input_vec := InputManager.get_move_vector()
	if input_vec.length() < 0.05:
		return Vector3.ZERO
	var dir := camera_rig.get_yaw_basis() * Vector3(input_vec.x, 0.0, input_vec.y)
	dir.y = 0.0
	return dir.normalized()


func _rotate_visual_toward(target_dir: Vector3, delta: float) -> void:
	if target_dir.length_squared() < 0.001:
		return
	var target_yaw := atan2(-target_dir.x, -target_dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, config.rotation_speed * delta)


func _set_state(new_state: State) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	EventBus.player_state_changed.emit(_state_to_name(current_state))


func _state_to_name(s: State) -> StringName:
	match s:
		State.IDLE: return &"IDLE"
		State.MOVE: return &"MOVE"
		State.SPRINT: return &"SPRINT"
		State.AIR: return &"AIR"
		State.COVER: return &"COVER"
		State.MELEE: return &"MELEE"
		State.IN_VEHICLE: return &"IN_VEHICLE"
		_: return &"UNKNOWN"
