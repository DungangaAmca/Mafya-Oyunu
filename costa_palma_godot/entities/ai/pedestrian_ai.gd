class_name PedestrianAI
extends CharacterBody3D
## Kaldırımda gezen, silah sesinde panikleyip kaçan sivil yaya AI.

@export var walk_speed: float = 1.8
@export var flee_speed: float = 5.4

@onready var health: HealthComponent = $HealthComponent
@onready var visual_root: Node3D = $VisualRoot

var current_waypoint: TrafficWaypoint = null
var _is_fleeing: bool = false
var _flee_origin: Vector3 = Vector3.ZERO
var _flee_timer: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_to_group(&"pedestrian")
	health.died.connect(_on_died)
	EventBus.crime_committed.connect(_on_crime_heard)


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	if _is_fleeing:
		_flee_timer -= delta
		var away := (global_position - _flee_origin)
		away.y = 0.0
		if away.length_squared() > 0.01:
			_move_dir(away.normalized(), flee_speed, delta)
		if _flee_timer <= 0.0:
			_is_fleeing = false
	elif current_waypoint != null:
		var to_wp := current_waypoint.global_position - global_position
		to_wp.y = 0.0
		if to_wp.length() < 1.2:
			current_waypoint = current_waypoint.get_random_next()
		else:
			_move_dir(to_wp.normalized(), walk_speed, delta)
	move_and_slide()


func _move_dir(dir: Vector3, spd: float, delta: float) -> void:
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)


func _on_crime_heard(_type: StringName, _heat: float, world_pos: Vector3) -> void:
	if global_position.distance_to(world_pos) < 24.0:
		_is_fleeing = true
		_flee_origin = world_pos
		_flee_timer = 7.0


func _on_died(attacker: Node3D) -> void:
	if attacker != null and attacker.is_in_group(&"player"):
		EventBus.crime_committed.emit(&"murder", 25.0, global_position)
		GameManager.add_money(randi_range(15, 45))
	$CollisionShape3D.set_deferred("disabled", true)
	visual_root.rotation.x = deg_to_rad(-85.0)
	await get_tree().create_timer(5.0).timeout
	queue_free()
