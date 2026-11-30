class_name DayNightWeatherController
extends Node
## GameManager saat ve hava durumuna göre güneşi, gökyüzünü ve yağmur efektini günceller.

@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var rain_particles: GPUParticles3D

var _player: Node3D = null


func _ready() -> void:
	EventBus.time_of_day_changed.connect(_on_time_changed)
	EventBus.weather_changed.connect(_on_weather_changed)
	_on_time_changed(int(GameManager.time_minutes) / 60, int(GameManager.time_minutes) % 60)
	_on_weather_changed(GameManager._weather_to_name(GameManager.current_weather))


func _process(_delta: float) -> void:
	if rain_particles and rain_particles.emitting:
		if _player == null:
			_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player:
			rain_particles.global_position = _player.global_position + Vector3(0.0, 12.0, 0.0)


func _on_time_changed(hour: int, minute: int) -> void:
	if sun_light == null:
		return
	var day_fraction := (float(hour) * 60.0 + float(minute)) / 1440.0
	var sun_angle_deg := (day_fraction - 0.25) * -360.0
	sun_light.rotation_degrees.x = clampf(sun_angle_deg, -175.0, -5.0) if (hour >= 6 and hour <= 19) else -45.0
	var is_night := hour < 6 or hour >= 20
	var is_sunset := (hour >= 18 and hour < 20) or (hour >= 6 and hour < 7)
	if is_night:
		sun_light.light_color = Color(0.28, 0.36, 0.65)
		sun_light.light_energy = 0.28
	elif is_sunset:
		sun_light.light_color = Color(1.0, 0.56, 0.34)
		sun_light.light_energy = 0.95
	else:
		sun_light.light_color = Color(1.0, 0.95, 0.88)
		sun_light.light_energy = 1.25


func _on_weather_changed(weather_name: StringName) -> void:
	var is_rain := weather_name == &"RAIN"
	if rain_particles:
		rain_particles.emitting = is_rain
	if world_env and world_env.environment:
		var env := world_env.environment
		env.fog_enabled = is_rain or weather_name == &"SUNSET_HAZE"
		env.fog_density = 0.012 if is_rain else 0.004
