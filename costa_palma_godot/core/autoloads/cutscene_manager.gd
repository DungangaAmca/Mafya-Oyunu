extends CanvasLayer
## Sinematik ara sahneleri, letterbox siyah barları ve Zorunlu Final Sahnesini yönetir.

var _top_bar: ColorRect
var _bottom_bar: ColorRect
var _fade_rect: ColorRect
var _epilogue_label: Label
var _cutscene_cam: Camera3D
var is_playing: bool = false


func _ready() -> void:
	layer = 50
	_build_cinematic_overlay()


func _build_cinematic_overlay() -> void:
	_top_bar = ColorRect.new()
	_top_bar.color = Color.BLACK
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.custom_minimum_size.y = 0.0
	add_child(_top_bar)
	
	_bottom_bar = ColorRect.new()
	_bottom_bar.color = Color.BLACK
	_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.custom_minimum_size.y = 0.0
	add_child(_bottom_bar)
	
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)
	
	_epilogue_label = Label.new()
	_epilogue_label.set_anchors_preset(Control.PRESET_CENTER)
	_epilogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epilogue_label.visible = false
	add_child(_epilogue_label)


func play_final_ending_cutscene(pier_pos: Vector3) -> void:
	if is_playing:
		return
	is_playing = true
	
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player:
		player.set_physics_process(false)
	WantedManager.clear_wanted()
	GameManager.time_minutes = 23.0 * 60.0
	GameManager.set_weather(GameManager.WeatherType.RAIN)
	
	var bar_tw := create_tween().set_parallel(true)
	bar_tw.tween_property(_top_bar, "custom_minimum_size:y", 72.0, 0.7)
	bar_tw.tween_property(_bottom_bar, "custom_minimum_size:y", 72.0, 0.7)
	
	_cutscene_cam = Camera3D.new()
	_cutscene_cam.fov = 48.0
	get_tree().current_scene.add_child(_cutscene_cam)
	_cutscene_cam.global_position = pier_pos + Vector3(6.5, 2.2, 8.0)
	_cutscene_cam.look_at(pier_pos + Vector3(0.0, 1.3, 0.0))
	_cutscene_cam.current = true
	
	EventBus.dialogue_line_requested.emit("DANTE MORETTI", "CUTSCENE_FINAL_DANTE_01", 4.5)
	await get_tree().create_timer(4.8).timeout
	
	var cam_tw := create_tween()
	cam_tw.tween_property(_cutscene_cam, "global_position", pier_pos + Vector3(-2.5, 1.7, 3.2), 3.0)
	EventBus.dialogue_line_requested.emit("MATEO VEGA", "CUTSCENE_FINAL_MATEO_01", 4.5)
	await get_tree().create_timer(4.8).timeout
	
	EventBus.camera_shake_requested.emit(0.45, 0.4)
	if player:
		var vis := player.get_node_or_null("VisualRoot") as Node3D
		if vis:
			vis.rotation.x = deg_to_rad(-88.0)
	
	EventBus.dialogue_line_requested.emit("MATEO VEGA", "CUTSCENE_FINAL_MATEO_02", 4.5)
	
	var crane_tw := create_tween().set_parallel(true)
	crane_tw.tween_property(_cutscene_cam, "global_position", pier_pos + Vector3(0.0, 24.0, 14.0), 6.5)
	crane_tw.tween_property(_fade_rect, "color:a", 1.0, 6.5)
	await crane_tw.finished
	
	_epilogue_label.text = tr("CUTSCENE_EPILOGUE_TITLE")
	_epilogue_label.visible = true
	await get_tree().create_timer(5.0).timeout
	
	_epilogue_label.visible = false
	_fade_rect.color.a = 0.0
	_top_bar.custom_minimum_size.y = 0.0
	_bottom_bar.custom_minimum_size.y = 0.0
	if is_instance_valid(_cutscene_cam):
		_cutscene_cam.queue_free()
	if player:
		player.set_physics_process(true)
		var vis := player.get_node_or_null("VisualRoot") as Node3D
		if vis:
			vis.rotation.x = 0.0
		var p_cam := player.get_node_or_null("CameraRig/SpringArm3D/Camera3D") as Camera3D
		if p_cam:
			p_cam.current = true
	is_playing = false
