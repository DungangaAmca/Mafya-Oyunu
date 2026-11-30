class_name TrafficCarAI
extends CharacterBody3D
## Düşük maliyetli AI trafik aracı. Oyuncu 'E' ile çalarsa gerçek fizikli LandVehicle'a dönüşür.

@export var drivable_car_scene: PackedScene
@export var max_speed: float = 11.0

@onready var front_ray: RayCast3D = $FrontSensor
@onready var interaction_area: Area3D = $InteractionArea

var current_waypoint: TrafficWaypoint = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _player_near: PlayerController = null


func _ready() -> void:
	add_to_group(&"traffic_car")
	interaction_area.body_entered.connect(func(b): if b is PlayerController: _player_near = b)
	interaction_area.body_exited.connect(func(b): if b == _player_near: _player_near = null)


func _physics_process(delta: float) -> void:
	if _player_near != null and InputManager.is_action_just_pressed(&"interact"):
		_hijack_vehicle()
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	if current_waypoint == null:
		return
	
	var target_pos := current_waypoint.global_position
	var to_wp := target_pos - global_position
	to_wp.y = 0.0
	if to_wp.length() < 2.4:
		current_waypoint = current_waypoint.get_random_next()
		return
	
	var blocked := front_ray != null and front_ray.is_colliding()
	var target_speed := 0.0 if blocked else minf(max_speed, current_waypoint.speed_limit_kmh / 3.6)
	var dir := to_wp.normalized()
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 5.5 * delta)
	var fwd := -global_transform.basis.z
	velocity.x = lerpf(velocity.x, fwd.x * target_speed, 4.0 * delta)
	velocity.z = lerpf(velocity.z, fwd.z * target_speed, 4.0 * delta)
	move_and_slide()


func _hijack_vehicle() -> void:
	if drivable_car_scene == null:
		return
	var real_car := drivable_car_scene.instantiate() as BaseVehicle
	get_tree().current_scene.add_child(real_car)
	real_car.global_transform = global_transform
	EventBus.crime_committed.emit(&"car_theft", 16.0, global_position)
	_player_near.call("_enter_vehicle", real_car)
	queue_free()
