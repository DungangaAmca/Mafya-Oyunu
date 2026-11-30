class_name TouchActionButton
extends Control
## Çoklu dokunmatik uyumlu, kodla çizilen mobil aksiyon butonu.

@export var action_name: StringName = &"jump"
@export var label_text: String = "JUMP"
@export var toggle_mode: bool = false
@export var normal_color: Color = Color(0.08, 0.09, 0.12, 0.52)
@export var active_color: Color = Color(0.95, 0.55, 0.18, 0.78)
@export var border_color: Color = Color(1.0, 1.0, 1.0, 0.45)

var _active_finger: int = -1
var _is_pressed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg := active_color if _is_pressed else normal_color
	draw_rect(rect, bg, true)
	draw_rect(rect, border_color, false, 2.0)
	var font := ThemeDB.fallback_font
	var font_size := 14
	var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var text_pos := (size - text_size) * 0.5 + Vector2(0, font.get_ascent(font_size) * 0.85)
	draw_string(font, text_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


func try_handle_touch(finger_id: int, pos: Vector2, pressed: bool) -> bool:
	if pressed:
		if get_global_rect().has_point(pos):
			_active_finger = finger_id
			_is_pressed = (not _is_pressed) if toggle_mode else true
			InputManager.set_virtual_action(action_name, _is_pressed)
			queue_redraw()
			return true
	elif finger_id == _active_finger:
		_active_finger = -1
		if not toggle_mode:
			_is_pressed = false
			InputManager.set_virtual_action(action_name, false)
			queue_redraw()
		return true
	return false
