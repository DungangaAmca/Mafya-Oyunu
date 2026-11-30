class_name VirtualJoystick
extends Control
## Dış görsel gerektirmeyen, çoklu dokunmatik (multi-touch) destekli sanal joystick.

@export var max_radius: float = 72.0
@export var deadzone: float = 0.12
@export var base_color: Color = Color(0.08, 0.09, 0.12, 0.45)
@export var border_color: Color = Color(0.95, 0.62, 0.25, 0.7)
@export var knob_color: Color = Color(0.95, 0.95, 0.95, 0.85)

var _active_finger: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _output_vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, max_radius, base_color)
	draw_arc(center, max_radius, 0.0, TAU, 48, border_color, 2.5, true)
	draw_circle(center + _knob_offset, max_radius * 0.42, knob_color)


func try_handle_touch(finger_id: int, pos: Vector2, pressed: bool) -> bool:
	if pressed:
		if _active_finger == -1 and get_global_rect().has_point(pos):
			_active_finger = finger_id
			_update_stick(pos)
			return true
	elif finger_id == _active_finger:
		_reset_stick()
		return true
	return false


func try_handle_drag(finger_id: int, pos: Vector2) -> bool:
	if finger_id == _active_finger:
		_update_stick(pos)
		return true
	return false


func _update_stick(global_pos: Vector2) -> void:
	var center := global_position + size * 0.5
	var delta := global_pos - center
	if delta.length() > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	var normalized := delta / max_radius
	_output_vector = Vector2.ZERO if normalized.length() < deadzone else normalized
	InputManager.set_virtual_move(_output_vector)
	queue_redraw()


func _reset_stick() -> void:
	_active_finger = -1
	_knob_offset = Vector2.ZERO
	_output_vector = Vector2.ZERO
	InputManager.set_virtual_move(Vector2.ZERO)
	queue_redraw()
