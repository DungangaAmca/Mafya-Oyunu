class_name SideActivityManager
extends Node
## Taksi/Kurye teslimatları ve süreli sokak yarışı kontrol noktalarını yönetir.

enum ActivityType { NONE, TAXI_COURIER, STREET_RACE }

var active_type: ActivityType = ActivityType.NONE
var _checkpoints: Array[Vector3] = []
var _cp_index: int = 0
var _time_left: float = 0.0


func start_taxi_job() -> void:
	if active_type != ActivityType.NONE or MissionManager.is_mission_active:
		return
	active_type = ActivityType.TAXI_COURIER
	var dest := Vector3(randf_range(-280, 280), 0.2, randf_range(-80, 280))
	_checkpoints = [dest]
	_cp_index = 0
	_time_left = 75.0
	EventBus.mission_step_updated.emit("SIDE_TAXI_START", dest, true)


func start_street_race() -> void:
	if active_type != ActivityType.NONE or MissionManager.is_mission_active:
		return
	active_type = ActivityType.STREET_RACE
	_checkpoints = [Vector3(60, 0.2, 0), Vector3(60, 0.2, 95), Vector3(-60, 0.2, 95), Vector3(0, 0.2, 0)]
	_cp_index = 0
	_time_left = 90.0
	EventBus.mission_step_updated.emit("SIDE_RACE_START", _checkpoints[0], true)


func _process(delta: float) -> void:
	if active_type == ActivityType.NONE:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		active_type = ActivityType.NONE
		EventBus.mission_failed.emit(&"side_job", "UI_MISSION_FAILED")
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player and player.global_position.distance_to(_checkpoints[_cp_index]) < 5.5:
		_cp_index += 1
		if _cp_index >= _checkpoints.size():
			var reward := 350 if active_type == ActivityType.TAXI_COURIER else 1200
			active_type = ActivityType.NONE
			GameManager.add_money(reward)
			EventBus.mission_completed.emit(&"side_job", reward)
		else:
			EventBus.mission_step_updated.emit("SIDE_RACE_START", _checkpoints[_cp_index], true)
