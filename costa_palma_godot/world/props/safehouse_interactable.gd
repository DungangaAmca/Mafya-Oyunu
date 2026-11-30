class_name SafehouseInteractable
extends Area3D
## Güvenli Ev: Can yenileme, oyunu kaydetme ve kıyafet değiştirerek düşük arananlığı silme.

var _player_inside: PlayerController = null


func _ready() -> void:
	collision_mask = 2
	body_entered.connect(func(b): if b is PlayerController: _player_inside = b)
	body_exited.connect(func(b): if b == _player_inside: _player_inside = null)


func _process(_delta: float) -> void:
	if _player_inside != null and InputManager.is_action_just_pressed(&"interact"):
		var hc := _player_inside.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			hc.heal(100.0)
		if WantedManager.wanted_level <= 2:
			WantedManager.clear_wanted()
		GameManager.time_minutes = fmod(GameManager.time_minutes + 360.0, 1440.0)
		SaveManager.save_game()
