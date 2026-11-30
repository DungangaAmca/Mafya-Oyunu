class_name CollectibleTape
extends Area3D
## Haritaya gizlenmiş, toplandığında para ve hikaye detayı veren koleksiyon kaseti.

@export var tape_id: int = 1
@export var cash_reward: int = 250


func _ready() -> void:
	collision_mask = 2
	body_entered.connect(_on_collected)


func _process(delta: float) -> void:
	rotate_y(2.0 * delta)


func _on_collected(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		GameManager.add_money(cash_reward)
		EventBus.toast_message_requested.emit("Kaset #%d Toplandı (+$%d)" % [tape_id, cash_reward])
		queue_free()
