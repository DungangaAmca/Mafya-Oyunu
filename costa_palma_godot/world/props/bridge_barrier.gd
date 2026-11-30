class_name BridgeBarrier
extends StaticBody3D
## Hikaye gereği belirli görev tamamlanana kadar köprü geçişini kapatan bariyer.

@export var unlock_after_mission_id: StringName = &"mission_02"
@export var force_unlocked_for_testing: bool = true


func _ready() -> void:
	EventBus.mission_completed.connect(func(_id, _r): _refresh_lock())
	_refresh_lock()


func _refresh_lock() -> void:
	var unlocked := force_unlocked_for_testing or SaveManager.completed_missions.has(String(unlock_after_mission_id))
	visible = not unlocked
	for child in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", unlocked)
