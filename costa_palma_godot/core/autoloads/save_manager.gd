extends Node
## PC, Android ve iOS için user:// üzerinde JSON tabanlı kayıt ve yükleme yöneticisi.

const SAVE_PATH := "user://save_slot_0.json"

var completed_missions: Array[String] = []
var current_unlocked_mission: StringName = &"mission_01"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_F6:
			save_game()
		elif k == KEY_F9:
			load_game()


func save_game() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var p_pos := player.global_position if player else Vector3.ZERO
	
	var data := {
		"version": 1,
		"money": GameManager.money,
		"clean_reputation": GameManager.clean_reputation,
		"time_minutes": GameManager.time_minutes,
		"locale": TranslationServer.get_locale(),
		"completed_missions": completed_missions,
		"current_unlocked_mission": String(current_unlocked_mission),
		"player_pos": [p_pos.x, p_pos.y, p_pos.z]
	}
	
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	EventBus.toast_message_requested.emit("UI_SAVED")
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	
	GameManager.money = int(data.get("money", 1250))
	GameManager.clean_reputation = int(data.get("clean_reputation", 0))
	GameManager.time_minutes = float(data.get("time_minutes", 19.5 * 60.0))
	EventBus.money_changed.emit(GameManager.money, 0)
	TranslationServer.set_locale(data.get("locale", "tr"))
	
	completed_missions.clear()
	for m in data.get("completed_missions", []):
		completed_missions.append(String(m))
	current_unlocked_mission = StringName(data.get("current_unlocked_mission", "mission_01"))
	
	var pos_arr: Array = data.get("player_pos", [0.0, 0.5, 0.0])
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player and pos_arr.size() == 3:
		player.global_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	
	WantedManager.clear_wanted()
	EventBus.toast_message_requested.emit("UI_LOADED")
	return true


func mark_mission_completed(mission_id: StringName, next_id: StringName) -> void:
	var id_str := String(mission_id)
	if not completed_missions.has(id_str):
		completed_missions.append(id_str)
	if not next_id.is_empty():
		current_unlocked_mission = next_id
	save_game()
