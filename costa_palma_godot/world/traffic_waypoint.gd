class_name TrafficWaypoint
extends Node3D
## Trafik araçları ve yayalar için yol/kaldırım düğümü.

@export var next_waypoints: Array[TrafficWaypoint] = []
@export var speed_limit_kmh: float = 42.0
@export var is_pedestrian_path: bool = false


func _ready() -> void:
	add_to_group(&"ped_waypoint" if is_pedestrian_path else &"car_waypoint")


func get_random_next() -> TrafficWaypoint:
	if next_waypoints.is_empty():
		return null
	return next_waypoints[randi() % next_waypoints.size()]
