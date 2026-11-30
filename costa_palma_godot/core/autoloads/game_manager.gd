extends Node
## Oyun içi ekonomi, saat, hava durumu, yerelleştirme ve grafik kalite profillerini yönetir.

enum QualityPreset { LOW, MEDIUM, HIGH }
enum WeatherType { CLEAR, SUNSET_HAZE, OVERCAST, RAIN }

var money: int = 1250
var clean_reputation: int = 0
var time_minutes: float = 19.5 * 60.0
var time_scale_minutes_per_sec: float = 1.0

var current_weather: WeatherType = WeatherType.CLEAR
var quality_preset: QualityPreset = QualityPreset.HIGH
var _weather_timer: float = 180.0
var _last_emitted_minute: int = -1


func _ready() -> void:
	_load_csv_translations_fallback()
	if OS.has_feature("android") or OS.has_feature("ios"):
		apply_quality_preset(QualityPreset.LOW)
	else:
		apply_quality_preset(QualityPreset.HIGH)
	call_deferred("_emit_initial_state")


func _emit_initial_state() -> void:
	EventBus.money_changed.emit(money, 0)
	EventBus.weather_changed.emit(_weather_to_name(current_weather))


func _process(delta: float) -> void:
	time_minutes = fmod(time_minutes + delta * time_scale_minutes_per_sec, 1440.0)
	var cur_min := int(time_minutes)
	if cur_min != _last_emitted_minute:
		_last_emitted_minute = cur_min
		EventBus.time_of_day_changed.emit(cur_min / 60, cur_min % 60)
	
	_weather_timer -= delta
	if _weather_timer <= 0.0:
		_weather_timer = randf_range(120.0, 240.0)
		set_weather(randi() % 4 as WeatherType)


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	EventBus.money_changed.emit(money, amount)


func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	EventBus.money_changed.emit(money, -amount)
	return true


func set_weather(w: WeatherType) -> void:
	current_weather = w
	EventBus.weather_changed.emit(_weather_to_name(w))


func apply_quality_preset(preset: QualityPreset) -> void:
	quality_preset = preset
	var vp := get_viewport()
	if vp == null:
		return
	match preset:
		QualityPreset.LOW:
			vp.scaling_3d_scale = 0.75
			vp.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
		QualityPreset.MEDIUM:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
		QualityPreset.HIGH:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)


func get_max_traffic_count() -> int:
	match quality_preset:
		QualityPreset.LOW: return 6
		QualityPreset.MEDIUM: return 9
		_: return 14


func get_max_pedestrian_count() -> int:
	match quality_preset:
		QualityPreset.LOW: return 8
		QualityPreset.MEDIUM: return 12
		_: return 18


func _weather_to_name(w: WeatherType) -> StringName:
	match w:
		WeatherType.CLEAR: return &"CLEAR"
		WeatherType.SUNSET_HAZE: return &"SUNSET_HAZE"
		WeatherType.OVERCAST: return &"OVERCAST"
		WeatherType.RAIN: return &"RAIN"
		_: return &"CLEAR"


## CSV dosyası proje ayarlarından import edilmemiş olsa bile TR/EN çevirileri belleğe yükler.
func _load_csv_translations_fallback() -> void:
	if not FileAccess.file_exists("res://localization/translations.csv"):
		return
	var f := FileAccess.open("res://localization/translations.csv", FileAccess.READ)
	if f == null:
		return
	var tr_res := Translation.new()
	tr_res.locale = "tr"
	var en_res := Translation.new()
	en_res.locale = "en"
	
	var header := f.get_csv_line()
	if header.size() < 3:
		f.close()
		return
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3 and not row[0].is_empty():
			tr_res.add_message(row[0], row[1])
			en_res.add_message(row[0], row[2])
	f.close()
	TranslationServer.add_translation(tr_res)
	TranslationServer.add_translation(en_res)
	if not TranslationServer.get_locale().begins_with("en"):
		TranslationServer.set_locale("tr")
