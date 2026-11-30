class_name PlayerRespawnHandler
extends Node
## Oyuncu öldüğünde arananlığı temizler, hastane ücreti keser ve güvenli noktada canlandırır.

@export var hospital_spawn_pos: Vector3 = Vector3(12.0, 0.5, 12.0)
@export var hospital_fee: int = 150


func _ready() -> void:
	var player := get_parent() as PlayerController
	if player:
		var hc := player.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			hc.died.connect(_on_player_died.bind(player, hc))


func _on_player_died(_attacker: Node3D, player: PlayerController, hc: HealthComponent) -> void:
	EventBus.player_died.emit()
	player.set_physics_process(false)
	await get_tree().create_timer(2.2).timeout
	
	WantedManager.clear_wanted()
	GameManager.spend_money(mini(GameManager.money, hospital_fee))
	hc.is_dead = false
	hc.current_health = hc.max_health
	hc.health_changed.emit(hc.current_health, hc.max_health)
	player.global_position = hospital_spawn_pos
	player.set_physics_process(true)
	EventBus.toast_message_requested.emit("Hastane Masrafı: -$%d" % hospital_fee)
