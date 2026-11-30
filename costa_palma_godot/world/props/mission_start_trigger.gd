class_name MissionStartTrigger
extends Area3D
## Haritada oyuncunun içine girerek sıradaki hikaye görevini başlattığı nokta.

@export var mission_id: StringName = &"mission_01"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	EventBus.mission_started.connect(func(_id, _t): _refresh_visibility())
	EventBus.mission_completed.connect(func(_id, _r): _refresh_visibility())
	EventBus.mission_failed.connect(func(_id, _r): _refresh_visibility())
	call_deferred("_refresh_visibility")


func _refresh_visibility() -> void:
	var should_show := (not MissionManager.is_mission_active) and (SaveManager.current_unlocked_mission == mission_id)
	visible = should_show
	monitoring = should_show


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"player") and visible:
		MissionManager.start_mission(mission_id)
