class_name PauseMapMenu
extends CanvasLayer
## Tab/M ile açılan duraklatma ekranı: 7 Bölgeli Harita, Görev Günlüğü, Dil ve Kalite Ayarları.

@onready var root_panel: PanelContainer = $RootPanel
@onready var map_canvas: Control = $RootPanel/Margin/HBox/MapCanvas
@onready var quest_log_label: Label = $RootPanel/Margin/HBox/RightCol/QuestLogLabel
@onready var btn_resume: Button = $RootPanel/Margin/HBox/RightCol/BtnResume
@onready var btn_save: Button = $RootPanel/Margin/HBox/RightCol/BtnSave
@onready var btn_load: Button = $RootPanel/Margin/HBox/RightCol/BtnLoad
@onready var btn_lang: Button = $RootPanel/Margin/HBox/RightCol/BtnLang
@onready var btn_quality: Button = $RootPanel/Margin/HBox/RightCol/BtnQuality


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	root_panel.visible = false
	map_canvas.draw.connect(_on_draw_map)
	
	btn_resume.pressed.connect(toggle_menu)
	btn_save.pressed.connect(func(): SaveManager.save_game(); _refresh_quest_log())
	btn_load.pressed.connect(func(): SaveManager.load_game(); _refresh_quest_log())
	btn_lang.pressed.connect(_on_btn_lang_pressed)
	btn_quality.pressed.connect(_on_btn_quality_pressed)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_TAB or k == KEY_M:
			toggle_menu()


func toggle_menu() -> void:
	var open := not root_panel.visible
	root_panel.visible = open
	get_tree().paused = open
	if open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refresh_quest_log()
		map_canvas.queue_redraw()
	elif not InputManager.is_touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh_quest_log() -> void:
	var active_str := MissionManager.active_mission.title_key if MissionManager.active_mission else "Serbest Dolaşım"
	quest_log_label.text = "Aktif Görev: %s\nTamamlanan: %d / 40\nPara: $%d | Temiz İtibar: %d" % [
		tr(active_str), SaveManager.completed_missions.size(), GameManager.money, GameManager.clean_reputation
	]


func _on_draw_map() -> void:
	var sz := map_canvas.size
	map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.09, 0.14))
	var center := sz * 0.5
	var scale_m := 0.35
	for c in WorldStreamer.chunks:
		var p := center + Vector2(c.center_pos.x, c.center_pos.z) * scale_m
		var isz := c.island_size * scale_m
		map_canvas.draw_rect(Rect2(p - isz * 0.5, isz), c.accent_color.lightened(0.15))
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player:
		var pp := center + Vector2(player.global_position.x, player.global_position.z) * scale_m
		map_canvas.draw_circle(pp, 5.0, Color.WHITE)


func _on_btn_lang_pressed() -> void:
	var next_loc := "en" if TranslationServer.get_locale().begins_with("tr") else "tr"
	TranslationServer.set_locale(next_loc)
	_refresh_quest_log()


func _on_btn_quality_pressed() -> void:
	var next_q := (GameManager.quality_preset + 1) % 3 as GameManager.QualityPreset
	GameManager.apply_quality_preset(next_q)
	var names := ["DÜŞÜK", "ORTA", "YÜKSEK"]
	btn_quality.text = "%s: %s" % [tr("UI_QUALITY"), names[next_q]]
