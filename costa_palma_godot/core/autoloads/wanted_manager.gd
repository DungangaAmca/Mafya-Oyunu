extends Node
## 1-5 yıldız polis arananlık seviyesini, polis spawn'ını ve kaçış sayacını yönetir.

@export var police_officer_scene: PackedScene
@export var max_police_units: int = 8

var wanted_level: int = 0
var _heat: float = 0.0
var _is_evading: bool = false
var _evade_timer: float = 0.0
var _spawn_timer: float = 0.0
var _last_known_player_pos: Vector3 = Vector3.ZERO
var _active_police: Array[Node3D] = []


func _ready() -> void:
	EventBus.crime_committed.connect(_on_crime_committed)
	EventBus.player_died.connect(clear_wanted)


func _process(delta: float) -> void:
	if wanted_level <= 0:
		return
	_active_police = _active_police.filter(func(n): return is_instance_valid(n))
	
	if _is_evading:
		_evade_timer -= delta
		if _evade_timer <= 0.0:
			clear_wanted()
			return
	else:
		_evade_timer = _get_evade_duration(wanted_level)
		_is_evading = true
		EventBus.wanted_level_changed.emit(wanted_level, _is_evading)
	
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = maxf(2.0, 6.0 - wanted_level)
		var desired := mini(max_police_units, 1 + wanted_level * 2)
		if _active_police.size() < desired:
			_spawn_police_unit()


func _on_crime_committed(_crime_type: StringName, heat_amount: float, world_pos: Vector3) -> void:
	_last_known_player_pos = world_pos
	_heat = clampf(_heat + heat_amount, 0.0, 200.0)
	_is_evading = false
	var new_stars := _heat_to_stars(_heat)
	if new_stars != wanted_level:
		wanted_level = new_stars
	_evade_timer = _get_evade_duration(wanted_level)
	EventBus.wanted_level_changed.emit(wanted_level, _is_evading)


func report_player_spotted(player_pos: Vector3) -> void:
	if wanted_level <= 0:
		return
	_last_known_player_pos = player_pos
	if _is_evading:
		_is_evading = false
		_evade_timer = _get_evade_duration(wanted_level)
		EventBus.wanted_level_changed.emit(wanted_level, false)


func clear_wanted() -> void:
	wanted_level = 0
	_heat = 0.0
	_is_evading = false
	EventBus.wanted_level_changed.emit(0, false)


func _heat_to_stars(h: float) -> int:
	if h >= 150.0: return 5
	if h >= 100.0: return 4
	if h >= 60.0: return 3
	if h >= 30.0: return 2
	if h >= 10.0: return 1
	return 0


func _get_evade_duration(stars: int) -> float:
	return 10.0 + float(stars) * 4.5


func _spawn_police_unit() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var spawn_pos := _find_spawn_pos_around(player.global_position, 28.0, 52.0)
	var cop: PoliceOfficerAI = police_officer_scene.instantiate() as PoliceOfficerAI if police_officer_scene else _create_fallback_police()
	get_tree().current_scene.add_child(cop)
	cop.global_position = spawn_pos
	cop.configure_for_wanted_level(wanted_level)
	_active_police.append(cop)


func _find_spawn_pos_around(center: Vector3, min_r: float, max_r: float) -> Vector3:
	var angle := randf_range(0.0, TAU)
	var dist := randf_range(min_r, max_r)
	return center + Vector3(cos(angle) * dist, 0.5, sin(angle) * dist)


func _create_fallback_police() -> PoliceOfficerAI:
	var cop := PoliceOfficerAI.new()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	cop.add_child(col)
	
	var vis := Node3D.new()
	vis.name = "VisualRoot"
	var mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.25, 0.65)
	cm.material = mat
	mesh.mesh = cm
	mesh.position.y = 0.9
	vis.add_child(mesh)
	cop.add_child(vis)
	
	var nav := NavigationAgent3D.new()
	nav.name = "NavigationAgent3D"
	cop.add_child(nav)
	
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	cop.add_child(hc)
	
	cop.collision_layer = 4
	cop.collision_mask = 1
	return cop
