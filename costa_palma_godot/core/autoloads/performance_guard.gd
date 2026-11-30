extends CanvasLayer
## Mobilde 30 FPS'yi korumak için dinamik çözünürlük ölçekler; F3 ile debug sayacını açar.

var _debug_label: Label
var _low_fps_streak: float = 0.0
var _is_mobile: bool = false


func _ready() -> void:
	layer = 60
	_is_mobile = OS.has_feature("android") or OS.has_feature("ios")
	_debug_label = Label.new()
	_debug_label.position = Vector2(20, 140)
	_debug_label.visible = false
	add_child(_debug_label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_F3:
			_debug_label.visible = not _debug_label.visible


func _process(delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if _is_mobile and fps > 0 and fps < 26:
		_low_fps_streak += delta
		if _low_fps_streak > 2.5:
			get_viewport().scaling_3d_scale = 0.65
			_low_fps_streak = 0.0
	else:
		_low_fps_streak = maxf(0.0, _low_fps_streak - delta)
	
	if _debug_label.visible:
		var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
		_debug_label.text = "FPS: %d | DrawCalls: %d | VRAM: %.1f MB | Scale: %.2f" % [
			fps, int(draw_calls), vram_mb, get_viewport().scaling_3d_scale
		]
