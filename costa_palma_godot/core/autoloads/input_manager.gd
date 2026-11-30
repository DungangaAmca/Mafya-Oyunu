extends Node
## Klavye/Fare, Gamepad ve Mobil Dokunmatik girdilerini tek arayüzde soyutlar.

var _virtual_move: Vector2 = Vector2.ZERO
var _virtual_look_accum: Vector2 = Vector2.ZERO
var _virtual_held: Dictionary = {}
var _virtual_prev_held: Dictionary = {}
var _mouse_look_accum: Vector2 = Vector2.ZERO

var is_touch_mode: bool = false
var _is_cursor_captured: bool = false


func _ready() -> void:
	_setup_default_input_map()
	var mobile_platform := OS.has_feature("android") or OS.has_feature("ios")
	is_touch_mode = mobile_platform or DisplayServer.is_touchscreen_available()
	if not is_touch_mode:
		_set_mouse_captured(true)
	call_deferred("_emit_touch_state")


func _emit_touch_state() -> void:
	EventBus.touch_controls_toggled.emit(is_touch_mode)


func _process(_delta: float) -> void:
	for action_name: StringName in _virtual_held.keys():
		_virtual_prev_held[action_name] = _virtual_held[action_name]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _is_cursor_captured and not is_touch_mode:
		_mouse_look_accum += (event as InputEventMouseMotion).relative
	if event.is_action_pressed("ui_cancel") and not is_touch_mode:
		_set_mouse_captured(not _is_cursor_captured)
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_F1:
			set_touch_mode(not is_touch_mode)


func set_touch_mode(enabled: bool) -> void:
	is_touch_mode = enabled
	if is_touch_mode:
		_set_mouse_captured(false)
	else:
		_set_mouse_captured(true)
		_virtual_move = Vector2.ZERO
		_virtual_held.clear()
	EventBus.touch_controls_toggled.emit(is_touch_mode)


func _set_mouse_captured(captured: bool) -> void:
	_is_cursor_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func get_move_vector() -> Vector2:
	var physical := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var combined := physical + _virtual_move
	return combined.normalized() if combined.length() > 1.0 else combined


func consume_look_delta(delta: float, mouse_sens: float, gamepad_sens: float, touch_sens: float) -> Vector2:
	var mouse_delta := _mouse_look_accum * mouse_sens
	_mouse_look_accum = Vector2.ZERO
	var touch_delta := _virtual_look_accum * touch_sens
	_virtual_look_accum = Vector2.ZERO
	var pad_look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	return mouse_delta + touch_delta + (pad_look * gamepad_sens * delta)


func get_vehicle_throttle() -> float:
	var forward := 1.0 if (is_action_held(&"vehicle_gas") or Input.is_action_pressed("move_forward")) else 0.0
	var reverse := 1.0 if (is_action_held(&"vehicle_brake") or Input.is_action_pressed("move_backward")) else 0.0
	return clampf(forward - reverse, -1.0, 1.0)


func get_vehicle_steer() -> float:
	var physical := Input.get_axis("move_left", "move_right")
	var touch_left := -1.0 if is_action_held(&"vehicle_steer_left") else 0.0
	var touch_right := 1.0 if is_action_held(&"vehicle_steer_right") else 0.0
	return clampf(physical + touch_left + touch_right, -1.0, 1.0)


func is_action_held(action: StringName) -> bool:
	var physical := Input.is_action_pressed(action) if InputMap.has_action(action) else false
	return physical or bool(_virtual_held.get(action, false))


func is_action_just_pressed(action: StringName) -> bool:
	var physical := Input.is_action_just_pressed(action) if InputMap.has_action(action) else false
	var cur_virtual := bool(_virtual_held.get(action, false))
	var prev_virtual := bool(_virtual_prev_held.get(action, false))
	return physical or (cur_virtual and not prev_virtual)


func set_virtual_move(vec: Vector2) -> void:
	_virtual_move = vec


func add_virtual_look(relative: Vector2) -> void:
	_virtual_look_accum += relative


func set_virtual_action(action: StringName, pressed: bool) -> void:
	_virtual_held[action] = pressed


func _setup_default_input_map() -> void:
	_ensure_key("move_forward", KEY_W)
	_ensure_key("move_backward", KEY_S)
	_ensure_key("move_left", KEY_A)
	_ensure_key("move_right", KEY_D)
	_ensure_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_ensure_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_ensure_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_ensure_joy_axis("move_backward", JOY_AXIS_LEFT_Y, 1.0)
	
	_ensure_joy_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_ensure_joy_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_ensure_joy_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_ensure_joy_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	
	_ensure_key("jump", KEY_SPACE)
	_ensure_key("handbrake", KEY_SPACE)
	_ensure_key("sprint", KEY_SHIFT)
	_ensure_key("cover", KEY_C)
	_ensure_key("melee", KEY_V)
	_ensure_key("interact", KEY_E)
	_ensure_key("radio_next", KEY_R)
	
	_ensure_mouse_button("fire", MOUSE_BUTTON_LEFT)
	_ensure_joy_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_ensure_mouse_button("aim", MOUSE_BUTTON_RIGHT)
	_ensure_joy_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_ensure_key("reload", KEY_R)
	_ensure_joy_button("reload", JOY_BUTTON_X)
	_ensure_key("weapon_next", KEY_Q)
	_ensure_mouse_button("weapon_next", MOUSE_BUTTON_WHEEL_UP)
	_ensure_key("throw_grenade", KEY_G)
	
	_ensure_joy_button("jump", JOY_BUTTON_A)
	_ensure_joy_button("cover", JOY_BUTTON_B)
	_ensure_joy_button("interact", JOY_BUTTON_Y)
	_ensure_key("heli_up", KEY_SHIFT)
	_ensure_key("heli_down", KEY_CTRL)


func _ensure_key(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action, 0.2)
	var ev := InputEventKey.new()
	ev.keycode = keycode
	if not InputMap.action_has_event(action, ev): InputMap.action_add_event(action, ev)


func _ensure_mouse_button(action: StringName, button_idx: MouseButton) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action, 0.2)
	var ev := InputEventMouseButton.new()
	ev.button_index = button_idx
	if not InputMap.action_has_event(action, ev): InputMap.action_add_event(action, ev)


func _ensure_joy_button(action: StringName, button_idx: JoyButton) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action, 0.2)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button_idx
	if not InputMap.action_has_event(action, ev): InputMap.action_add_event(action, ev)


func _ensure_joy_axis(action: StringName, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action, 0.25)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = axis_value
	if not InputMap.action_has_event(action, ev): InputMap.action_add_event(action, ev)
