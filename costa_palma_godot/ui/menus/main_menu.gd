class_name MainMenu
extends Control
## Ana Menü: Yeni Oyun, Devam Et (kayıt varsa), Dil ve Çıkış.

@onready var btn_continue: Button = $MenuPanel/VBox/BtnContinue
@onready var btn_new_game: Button = $MenuPanel/VBox/BtnNewGame
@onready var btn_lang: Button = $MenuPanel/VBox/BtnLang
@onready var btn_quit: Button = $MenuPanel/VBox/BtnQuit

const MAIN_WORLD_SCENE := "res://world/main.tscn"


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	btn_continue.disabled = not FileAccess.file_exists(SaveManager.SAVE_PATH)
	btn_continue.pressed.connect(_on_continue_pressed)
	btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_lang.pressed.connect(_on_lang_pressed)
	btn_quit.pressed.connect(func(): get_tree().quit())
	if OS.has_feature("android") or OS.has_feature("ios"):
		btn_quit.visible = false
	_update_labels()


func _on_new_game_pressed() -> void:
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		DirAccess.remove_absolute(SaveManager.SAVE_PATH)
	SaveManager.completed_missions.clear()
	SaveManager.current_unlocked_mission = &"mission_01"
	GameManager.money = 1250
	get_tree().change_scene_to_file(MAIN_WORLD_SCENE)


func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_WORLD_SCENE)
	await get_tree().process_frame
	await get_tree().process_frame
	SaveManager.load_game()


func _on_lang_pressed() -> void:
	var next_loc := "en" if TranslationServer.get_locale().begins_with("tr") else "tr"
	TranslationServer.set_locale(next_loc)
	_update_labels()


func _update_labels() -> void:
	var is_tr := TranslationServer.get_locale().begins_with("tr")
	btn_new_game.text = "YENİ OYUN" if is_tr else "NEW GAME"
	btn_continue.text = "DEVAM ET" if is_tr else "CONTINUE"
	btn_lang.text = "DİL: TÜRKÇE" if is_tr else "LANGUAGE: ENGLISH"
	btn_quit.text = "ÇIKIŞ" if is_tr else "EXIT"
