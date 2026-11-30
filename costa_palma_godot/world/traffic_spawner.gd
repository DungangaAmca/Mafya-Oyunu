class_name TrafficSpawner
extends Node
## Oyuncunun çevresinde performans sınırına uygun trafik ve yaya üretir.

@export var traffic_car_scene: PackedScene
@export var pedestrian_scene: PackedScene

var _car_waypoints: Array[TrafficWaypoint] = []
var _ped_waypoints: Array[TrafficWaypoint] = []
var _spawn_tick: float = 0.0


func _ready() -> void:
	await get_tree().process_frame
	for n in get_tree().get_nodes_in_group(&"car_waypoint"):
		if n is TrafficWaypoint: _car_waypoints.append(n)
	for n in get_tree().get_nodes_in_group(&"ped_waypoint"):
		if n is TrafficWaypoint: _ped_waypoints.append(n)


func _process(delta: float) -> void:
	_spawn_tick -= delta
	if _spawn_tick > 0.0:
		return
	_spawn_tick = 1.5
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	_cleanup_far_agents(player.global_position, 95.0)
	if traffic_car_scene and not _car_waypoints.is_empty():
		if get_tree().get_nodes_in_group(&"traffic_car").size() < GameManager.get_max_traffic_count():
			_try_spawn_car(player.global_position)
	if pedestrian_scene and not _ped_waypoints.is_empty():
		if get_tree().get_nodes_in_group(&"pedestrian").size() < GameManager.get_max_pedestrian_count():
			_try_spawn_ped(player.global_position)


func _try_spawn_car(player_pos: Vector3) -> void:
	var wp := _car_waypoints[randi() % _car_waypoints.size()]
	var d := wp.global_position.distance_to(player_pos)
	if d > 32.0 and d < 80.0:
		var car := traffic_car_scene.instantiate() as TrafficCarAI
		get_tree().current_scene.add_child(car)
		car.global_position = wp.global_position + Vector3.UP * 0.3
		car.current_waypoint = wp.get_random_next()


func _try_spawn_ped(player_pos: Vector3) -> void:
	var wp := _ped_waypoints[randi() % _ped_waypoints.size()]
	var d := wp.global_position.distance_to(player_pos)
	if d > 22.0 and d < 65.0:
		var ped := pedestrian_scene.instantiate() as PedestrianAI
		get_tree().current_scene.add_child(ped)
		ped.global_position = wp.global_position + Vector3.UP * 0.2
		ped.current_waypoint = wp.get_random_next()


func _cleanup_far_agents(player_pos: Vector3, max_dist: float) -> void:
	for g in [&"traffic_car", &"pedestrian"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and (n as Node3D).global_position.distance_to(player_pos) > max_dist:
				n.queue_free()
