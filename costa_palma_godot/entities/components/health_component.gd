class_name HealthComponent
extends Node
## Oyuncu, düşman NPC ve yıkılabilir hedefler için ortak can ve zırh bileşeni.

signal health_changed(current_hp: float, max_hp: float)
signal damaged(amount: float, attacker: Node3D)
signal died(attacker: Node3D)

@export var max_health: float = 100.0
@export var max_armor: float = 0.0

var current_health: float = 100.0
var current_armor: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	current_health = max_health
	current_armor = max_armor
	health_changed.emit(current_health, max_health)


func take_damage(amount: float, attacker: Node3D = null) -> void:
	if is_dead or amount <= 0.0:
		return
	var remaining := amount
	if current_armor > 0.0:
		var absorbed := minf(current_armor, remaining * 0.6)
		current_armor -= absorbed
		remaining -= absorbed
	current_health = maxf(0.0, current_health - remaining)
	health_changed.emit(current_health, max_health)
	damaged.emit(amount, attacker)
	if current_health <= 0.0:
		is_dead = true
		died.emit(attacker)


func heal(amount: float) -> void:
	if is_dead:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)
