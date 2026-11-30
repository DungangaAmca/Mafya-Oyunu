class_name BaseVehicle
extends RigidBody3D
## Tüm kara, deniz ve hava araçlarının temel sınıfı: binme/inme, güvenli iniş ve hasar.

@export var config: VehicleConfig

@onready var driver_seat: Marker3D = $DriverSeat
@onready var interaction_area: Area3D = $InteractionArea
@onready var smoke_particles: GPUParticles3D = get_node_or_null("SmokeParticles")

var driver: Node3D = null
var current_health: float = 100.0
var is_wrecked: bool = false
var _last_speed: float = 0.0


func _ready() -> void:
	if config == null:
		config = load("res://config/vehicles/sedan_config.tres")
	current_health = config.max_health
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)
	if smoke_particles:
		smoke_particles.emitting = false


func _physics_process(delta: float) -> void:
	var speed_kmh := linear_velocity.length() * 3.6
	_last_speed = linear_velocity.length()
	if driver != null:
		EventBus.vehicle_speed_changed.emit(speed_kmh)
		if InputManager.is_action_just_pressed(&"interact"):
			exit_driver()
			return
	if not is_wrecked:
		_process_vehicle_physics(delta)


func _process_vehicle_physics(_delta: float) -> void:
	pass


func enter_driver(player_node: Node3D) -> void:
	if is_wrecked or driver != null:
		return
	driver = player_node
	EventBus.vehicle_entered.emit(self)
	EventBus.vehicle_health_changed.emit(current_health, config.max_health)


func exit_driver() -> void:
	if driver == null:
		return
	var exiting_player := driver
	var safe_pos := _find_safe_exit_position()
	driver = null
	exiting_player.call("on_exit_vehicle", safe_pos)
	EventBus.vehicle_exited.emit(self)


func _find_safe_exit_position() -> Vector3:
	var offsets := [-global_transform.basis.x * 2.1, global_transform.basis.x * 2.1, Vector3.UP * 2.4]
	var space_state := get_world_3d().direct_space_state
	for off: Vector3 in offsets:
		var target := global_position + off + Vector3.UP * 0.5
		var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, target, 1)
		query.exclude = [get_rid()]
		if space_state.intersect_ray(query).is_empty():
			return global_position + off
	return global_position + Vector3.UP * 2.5


func apply_damage(amount: float) -> void:
	if is_wrecked:
		return
	current_health = maxf(0.0, current_health - amount)
	if driver != null:
		EventBus.vehicle_health_changed.emit(current_health, config.max_health)
		EventBus.camera_shake_requested.emit(clampf(amount * 0.008, 0.03, 0.25), 0.18)
	if smoke_particles and current_health <= config.max_health * 0.45:
		smoke_particles.emitting = true
	if current_health <= 0.0:
		_trigger_wrecked()


func _trigger_wrecked() -> void:
	is_wrecked = true
	if driver != null:
		exit_driver()
	apply_impulse(Vector3.UP * mass * 3.5)


func _on_body_entered(_body: Node) -> void:
	var current_spd := linear_velocity.length()
	var impact := absf(_last_speed - current_spd)
	if impact > config.min_impact_speed:
		apply_damage((impact - config.min_impact_speed) * config.impact_damage_multiplier)


func _on_interaction_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"player") and driver == null and not is_wrecked:
		EventBus.interactable_vehicle_changed.emit(self)


func _on_interaction_body_exited(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		EventBus.interactable_vehicle_changed.emit(null)
