class_name DialogueBox
extends PanelContainer
## Ekranın alt ortasında TR/EN altyazı ve konuşmacı adını gösteren noir diyalog kutusu.

@onready var speaker_label: Label = $VBox/SpeakerLabel
@onready var line_label: Label = $VBox/LineLabel

var _timer: float = 0.0


func _ready() -> void:
	visible = false
	EventBus.dialogue_line_requested.connect(_on_dialogue_requested)


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			visible = false


func _on_dialogue_requested(speaker: String, line_key: String, duration: float) -> void:
	speaker_label.text = "[%s]" % speaker
	line_label.text = tr(line_key)
	_timer = duration
	visible = true
