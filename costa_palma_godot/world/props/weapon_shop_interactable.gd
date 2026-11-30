class_name WeaponShopInteractable
extends Area3D
## Silah dükkanı: $250 karşılığında tüm silah mermilerini ve zırhı yeniler.

@export var refill_cost: int = 250
var _player_inside: PlayerController = null


func _ready() -> void:
	collision_mask = 2
	body_entered.connect(func(b): if b is PlayerController: _player_inside = b)
	body_exited.connect(func(b): if b == _player_inside: _player_inside = null)


func _process(_delta: float) -> void:
	if _player_inside != null and InputManager.is_action_just_pressed(&"interact"):
		if GameManager.spend_money(refill_cost):
			var wc := _player_inside.get_node_or_null("VisualRoot/WeaponController") as WeaponController
			if wc:
				for w in wc.equipped_weapons:
					wc._clip_ammo[w.weapon_id] = w.clip_size
					wc._reserve_ammo[w.weapon_id] = w.max_reserve_ammo
				wc._emit_weapon_ui()
			var hc := _player_inside.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.current_armor = hc.max_armor
			EventBus.toast_message_requested.emit("SHOP_BOUGHT")
		else:
			EventBus.toast_message_requested.emit("SHOP_NO_MONEY")
