class_name BusinessProperty
extends Area3D
## Satın alınabilir ve geliştirilebilir temiz işletme: pasif saatlik gelir üretir.

@export var property_name: String = "Vega Oto Tamirhanesi"
@export var upgrade_costs: Array[int] = [5000, 12000, 25000]
@export var hourly_incomes: Array[int] = [250, 650, 1400]

var level: int = 0
var _player_inside: Node3D = null
var _last_paid_hour: int = -1


func _ready() -> void:
	collision_mask = 2
	body_entered.connect(func(b): if b.is_in_group(&"player"): _player_inside = b)
	body_exited.connect(func(b): if b == _player_inside: _player_inside = null)
	EventBus.time_of_day_changed.connect(_on_time_tick)


func _process(_delta: float) -> void:
	if _player_inside != null and InputManager.is_action_just_pressed(&"interact"):
		if level < upgrade_costs.size():
			var cost := upgrade_costs[level]
			if GameManager.spend_money(cost):
				level += 1
				GameManager.clean_reputation += 25
				EventBus.toast_message_requested.emit("SHOP_BOUGHT")
			else:
				EventBus.toast_message_requested.emit("SHOP_NO_MONEY")


func _on_time_tick(hour: int, _minute: int) -> void:
	if level > 0 and hour != _last_paid_hour:
		_last_paid_hour = hour
		GameManager.add_money(hourly_incomes[level - 1])
