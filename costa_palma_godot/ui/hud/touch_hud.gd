class_name TouchHUD
extends CanvasLayer
## Tüm oyun HUD göstergelerini ve PC/Mobil çakışmasız çoklu dokunmatik yönlendirmesini yönetir.

@onready var touch_container: Control = $TouchControls
@onready var on_foot_touch: Control = $TouchControls/OnFootTouch
@onready var vehicle_touch: Control = $TouchControls/VehicleTouch
@onready var joystick: VirtualJoystick = $TouchControls/OnFootTouch/VirtualJoystick
@onready var btn_enter_vehicle: TouchActionButton = $TouchControls/OnFootTouch/BtnEnterVehicle

@onready var status_label: Label = $SafeMargin/HUDFrame/TopLeftInfo/StatusLabel
@onready var mission_label: Label = $SafeMargin/HUDFrame/TopLeftInfo/MissionObjectiveLabel
@onready var hp_bar: ProgressBar = $SafeMargin/HUDFrame/TopLeftInfo/PlayerHpBar
@onready var stamina_bar: ProgressBar = $SafeMargin/HUDFrame/TopLeftInfo/StaminaBar
@onready var vehicle_hp_bar: ProgressBar = $SafeMargin/HUDFrame/TopLeftInfo/VehicleHpBar

@onready var radio_label: Label = $TopCenterRadioLabel
@onready var toast_label: Label = $ToastLabel
@onready var wanted_label: Label = $SafeMargin/HUDFrame/TopRightInfo/WantedLabel
@onready var clock_money_label: Label = $SafeMargin/HUDFrame/TopRightInfo/ClockMoneyLabel
@onready var speed_label: Label = $SafeMargin/HUDFrame/TopRightInfo/TopRightSpeedLabel
@onready var weapon_label: Label = $SafeMargin/HUDFrame/WeaponLabel
@onready var region_label: Label = $SafeMargin/HUDFrame/RegionLabel

var _in_vehicle: bool = false
var _look_finger: int = -1
var _mouse_look_dragging: bool = false
var _foot_buttons: Array[TouchActionButton] = []
var _vehicle_buttons: Array[TouchActionButton] = []

var _toast_timer: float = 0.0
var _region_timer: float = 0.0
var _wanted_stars: int = 0
var _wanted_evading: bool = false
var _blink_t: float = 0.0
var _cur_hour: int = 19
var _cur_min: int = 30
var _cur_money: int = 1250
var _cur_weapon: String = "9mm Tabanca"


func _ready() -> void:
	for child in $TouchControls/OnFootTouch/ActionButtons.get_children():
		if child is TouchActionButton:
			_foot_buttons.append(child as TouchActionButton)
	_foot_buttons.append(btn_enter_vehicle)
	btn_enter_vehicle.visible = false
	
	for child in vehicle_touch.get_children():
		if child is TouchActionButton:
			_vehicle_buttons.append(child as TouchActionButton)
	
	vehicle_touch.visible = false
	vehicle_hp_bar.visible = false
	speed_label.visible = false
	radio_label.visible = false
	toast_label.visible = false
	region_label.visible = false
	mission_label.text = ""
	
	EventBus.touch_controls_toggled.connect(_on_touch_controls_toggled)
	EventBus.player_health_changed.connect(func(c: float, m: float): hp_bar.max_value = m; hp_bar.value = c)
	EventBus.player_stamina_changed.connect(func(c: float, m: float): stamina_bar.max_value = m; stamina_bar.value = c)
	EventBus.player_state_changed.connect(_on_state_changed)
	EventBus.interactable_vehicle_changed.connect(_on_nearby_vehicle_changed)
	EventBus.vehicle_entered.connect(_on_vehicle_entered)
	EventBus.vehicle_exited.connect(_on_vehicle_exited)
	EventBus.vehicle_health_changed.connect(func(c: float, m: float): vehicle_hp_bar.max_value = m; vehicle_hp_bar.value = c)
	EventBus.vehicle_speed_changed.connect(func(s: float): speed_label.text = "%d km/h" % int(roundf(s)))
	EventBus.radio_station_changed.connect(_on_radio_changed)
	EventBus.weapon_equipped.connect(func(wn: String, _wt: int): _cur_weapon = wn)
	EventBus.weapon_ammo_changed.connect(func(clip: int, res: int): weapon_label.text = "%s  [%d / %d]" % [_cur_weapon, clip, res])
	EventBus.wanted_level_changed.connect(func(st: int, ev: bool): _wanted_stars = st; _wanted_evading = ev)
	EventBus.money_changed.connect(func(amt: int, _d: int): _cur_money = amt; _refresh_clock_money())
	EventBus.time_of_day_changed.connect(func(h: int, m: int): _cur_hour = h; _cur_min = m; _refresh_clock_money())
	EventBus.mission_step_updated.connect(func(k: String, _p: Vector3, _ht: bool): mission_label.text = "▶ " + tr(k))
	EventBus.mission_completed.connect(func(_id, rew: int): mission_label.text = ""; _show_toast("%s (+$%d)" % [tr("UI_MISSION_COMPLETE"), rew]))
	EventBus.mission_failed.connect(func(_id, rk: String): mission_label.text = ""; _show_toast(tr(rk)))
	EventBus.region_changed.connect(func(_rid, dname: String): region_label.text = dname.to_upper(); region_label.visible = true; _region_timer = 3.2)
	EventBus.toast_message_requested.connect(func(k: String): _show_toast(tr(k)))
	
	_refresh_clock_money()
	_on_touch_controls_toggled(InputManager.is_touch_mode)


func _process(delta: float) -> void:
	_blink_t += delta * 6.0
	if _wanted_stars <= 0:
		wanted_label.text = ""
	else:
		var stars_str := "★".repeat(_wanted_stars) + "☆".repeat(5 - _wanted_stars)
		wanted_label.visible = (not _wanted_evading) or (sin(_blink_t) > 0.0)
		wanted_label.text = stars_str
	
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.visible = false
	if _region_timer > 0.0:
		_region_timer -= delta
		if _region_timer <= 0.0:
			region_label.visible = false


func _input(event: InputEvent) -> void:
	if not touch_container.visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		_route_touch(t.index, t.position, t.pressed)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_route_drag(d.index, d.position, d.relative)
	elif event is InputEventMouseButton and not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false):
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_look_dragging = mb.pressed
			_route_touch(99, mb.position, mb.pressed)
	elif event is InputEventMouseMotion and _mouse_look_dragging and not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false):
		var mm := event as InputEventMouseMotion
		_route_drag(99, mm.position, mm.relative)


func _route_touch(finger_id: int, pos: Vector2, pressed: bool) -> void:
	if _in_vehicle:
		for btn in _vehicle_buttons:
			if btn.visible and btn.try_handle_touch(finger_id, pos, pressed):
				return
	else:
		if joystick.try_handle_touch(finger_id, pos, pressed):
			return
		for btn in _foot_buttons:
			if btn.visible and btn.try_handle_touch(finger_id, pos, pressed):
				return
	if pressed and _look_finger == -1 and pos.x > get_viewport().get_visible_rect().size.x * 0.35:
		_look_finger = finger_id
	elif not pressed and finger_id == _look_finger:
		_look_finger = -1


func _route_drag(finger_id: int, pos: Vector2, relative: Vector2) -> void:
	if not _in_vehicle and joystick.try_handle_drag(finger_id, pos):
		return
	if finger_id == _look_finger:
		InputManager.add_virtual_look(relative)


func _on_touch_controls_toggled(enabled: bool) -> void:
	touch_container.visible = enabled


func _on_nearby_vehicle_changed(vehicle: Node3D) -> void:
	btn_enter_vehicle.visible = (vehicle != null) and not _in_vehicle
	if vehicle != null:
		status_label.text = "[E] %s" % (vehicle as BaseVehicle).config.vehicle_name


func _on_vehicle_entered(_vehicle: Node3D) -> void:
	_in_vehicle = true
	on_foot_touch.visible = false
	vehicle_touch.visible = true
	stamina_bar.visible = false
	vehicle_hp_bar.visible = true
	speed_label.visible = true


func _on_vehicle_exited(_vehicle: Node3D) -> void:
	_in_vehicle = false
	on_foot_touch.visible = true
	vehicle_touch.visible = false
	stamina_bar.visible = true
	vehicle_hp_bar.visible = false
	speed_label.visible = false
	radio_label.visible = false


func _on_radio_changed(station_name: String, track_title: String) -> void:
	if station_name.is_empty():
		radio_label.visible = false
		return
	radio_label.visible = true
	radio_label.text = station_name if track_title.is_empty() else "%s  •  %s" % [station_name, track_title]


func _on_state_changed(new_state: StringName) -> void:
	if not _in_vehicle:
		status_label.text = "STATE: %s  |  [F1] Touch  |  [TAB] Menu" % String(new_state)


func _refresh_clock_money() -> void:
	clock_money_label.text = "%02d:%02d   $%d" % [_cur_hour, _cur_min, _cur_money]


func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_label.visible = true
	_toast_timer = 3.2
