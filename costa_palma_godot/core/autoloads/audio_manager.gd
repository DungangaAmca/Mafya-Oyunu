extends Node
## Araç radyo istasyonlarını, müzik geçişlerini ve temel ses kanallarını yönetir.

var radio_stations: Array[Dictionary] = [
	{"name": "RADYO KAPALI", "tracks": []},
	{"name": "NEON SYNTH 89", "tracks": ["Midnight Boulevard", "Palms & Chrome", "Electric Tide"]},
	{"name": "RADIO PALMA CLASSICS", "tracks": ["Costa Sunset", "Bolero Nocturno", "Havana Breeze"]},
	{"name": "NOIR JAZZ FM", "tracks": ["Rain on Pier 4", "Velvet Alibi", "Broken Neon"]},
	{"name": "COSTA TALK & NEWS", "tracks": ["Breaking: Port Strike", "Late Night Confessionals"]}
]

var _current_station_idx: int = 0
var _in_vehicle: bool = false
var _radio_player: AudioStreamPlayer


func _ready() -> void:
	_radio_player = AudioStreamPlayer.new()
	_radio_player.bus = &"Master"
	_radio_player.volume_db = -6.0
	add_child(_radio_player)
	
	EventBus.vehicle_entered.connect(_on_vehicle_entered)
	EventBus.vehicle_exited.connect(_on_vehicle_exited)


func _process(_delta: float) -> void:
	if _in_vehicle and InputManager.is_action_just_pressed(&"radio_next"):
		next_radio_station()


func next_radio_station() -> void:
	_current_station_idx = (_current_station_idx + 1) % radio_stations.size()
	_apply_station()


func _on_vehicle_entered(_vehicle: Node3D) -> void:
	_in_vehicle = true
	if _current_station_idx == 0:
		_current_station_idx = 1
	_apply_station()


func _on_vehicle_exited(_vehicle: Node3D) -> void:
	_in_vehicle = false
	_radio_player.stop()
	EventBus.radio_station_changed.emit("", "")


func _apply_station() -> void:
	var station: Dictionary = radio_stations[_current_station_idx]
	var station_name: String = station["name"]
	var tracks: Array = station["tracks"]
	if tracks.is_empty():
		_radio_player.stop()
		EventBus.radio_station_changed.emit(station_name, "")
		return
	var track_title: String = tracks[randi() % tracks.size()]
	EventBus.radio_station_changed.emit(station_name, track_title)
	var candidate_path := "res://assets/audio/radio/%s.ogg" % track_title.to_lower().replace(" ", "_")
	if ResourceLoader.exists(candidate_path):
		_radio_player.stream = load(candidate_path)
		_radio_player.play()
