class_name PoliceOfficerAI
extends EnemyAI
## Arananlık seviyesine göre silahlanan ve oyuncuyu gördüğünde WantedManager'ı güncelleyen polis AI.


func _ready() -> void:
	faction_id = &"costa_pd"
	super._ready()
	add_to_group(&"police")


func configure_for_wanted_level(stars: int) -> void:
	if stars >= 4:
		health.max_health = 130.0
		health.current_health = 130.0
		fire_damage = 13.0
		move_speed = 4.6
		is_flanker = true
	elif stars == 3:
		health.max_health = 100.0
		health.current_health = 100.0
		fire_damage = 11.0
	else:
		health.max_health = 75.0
		health.current_health = 75.0
		fire_damage = 8.0


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		return
	if WantedManager.wanted_level == 0:
		queue_free()
		return
	if _target_player == null:
		_target_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _target_player:
		if state == AIState.IDLE:
			state = AIState.ENGAGE
		if _can_see_target(_target_player):
			WantedManager.report_player_spotted(_target_player.global_position)
	super._physics_process(delta)
