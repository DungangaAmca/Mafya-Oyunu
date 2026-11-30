extends Node
## Hikaye görevlerini yönetir, hedef ışık sütunu (beacon) ve görev düşmanlarını koordine eder.

@export var enemy_mafia_scene: PackedScene

var _mission_catalog: Dictionary = {}
var active_mission: MissionData = null
var current_step_index: int = -1
var is_mission_active: bool = false

var _active_enemies: Array[Node3D] = []
var _beacon_mesh: MeshInstance3D = null
var _step_timer: float = 0.0
var _player_in_vehicle: bool = false


func _ready() -> void:
	_register_initial_story_missions()
	MissionCatalog.populate_all_40_missions(_mission_catalog)
	_create_objective_beacon()
	
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.vehicle_entered.connect(func(_v): _player_in_vehicle = true)
	EventBus.vehicle_exited.connect(func(_v): _player_in_vehicle = false)


func _process(delta: float) -> void:
	if not is_mission_active or active_mission == null:
		return
	var step := active_mission.steps[current_step_index]
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	if _beacon_mesh and _beacon_mesh.visible:
		_beacon_mesh.rotate_y(1.8 * delta)
	
	match step.step_type:
		MissionStepData.StepType.DIALOGUE:
			_step_timer -= delta
			if _step_timer <= 0.0:
				_advance_step()
		MissionStepData.StepType.GO_TO:
			if player.global_position.distance_to(step.target_position) <= step.trigger_radius:
				_advance_step()
		MissionStepData.StepType.DRIVE_TO:
			if _player_in_vehicle and player.global_position.distance_to(step.target_position) <= step.trigger_radius:
				_advance_step()
		MissionStepData.StepType.EVADE_WANTED:
			if WantedManager.wanted_level == 0:
				_advance_step()


func start_mission(mission_id: StringName) -> void:
	if is_mission_active or not _mission_catalog.has(mission_id):
		return
	active_mission = _mission_catalog[mission_id]
	current_step_index = -1
	is_mission_active = true
	EventBus.mission_started.emit(active_mission.mission_id, active_mission.title_key)
	_advance_step()


func fail_mission(reason_key: String) -> void:
	if not is_mission_active:
		return
	var failed_id := active_mission.mission_id
	_cleanup_mission_entities()
	is_mission_active = false
	active_mission = null
	EventBus.mission_failed.emit(failed_id, reason_key)


func _advance_step() -> void:
	current_step_index += 1
	if current_step_index >= active_mission.steps.size():
		_complete_active_mission()
		return
	
	var step := active_mission.steps[current_step_index]
	var has_target := step.step_type in [
		MissionStepData.StepType.GO_TO,
		MissionStepData.StepType.DRIVE_TO,
		MissionStepData.StepType.ELIMINATE_SPAWNED
	]
	
	if _beacon_mesh:
		_beacon_mesh.visible = step.step_type in [MissionStepData.StepType.GO_TO, MissionStepData.StepType.DRIVE_TO]
		_beacon_mesh.global_position = step.target_position + Vector3.UP * 1.4
	
	if step.trigger_wanted_heat > 0.0:
		EventBus.crime_committed.emit(&"mission_heat", step.trigger_wanted_heat, step.target_position)
	
	match step.step_type:
		MissionStepData.StepType.DIALOGUE:
			_step_timer = step.dialogue_duration
			EventBus.dialogue_line_requested.emit(step.dialogue_speaker, step.dialogue_key, step.dialogue_duration)
		MissionStepData.StepType.ELIMINATE_SPAWNED:
			_spawn_mission_enemies(step.enemy_spawn_positions)
	
	EventBus.mission_step_updated.emit(step.objective_key, step.target_position, has_target)


func _complete_active_mission() -> void:
	var done := active_mission
	_cleanup_mission_entities()
	is_mission_active = false
	active_mission = null
	
	GameManager.add_money(done.reward_money)
	GameManager.clean_reputation += done.clean_rep_delta
	SaveManager.mark_mission_completed(done.mission_id, done.next_mission_id)
	EventBus.mission_completed.emit(done.mission_id, done.reward_money)
	
	if done.mission_id == &"mission_40":
		CutsceneManager.play_final_ending_cutscene(Vector3(0.0, 0.3, 330.0))


func _spawn_mission_enemies(positions: Array[Vector3]) -> void:
	_active_enemies.clear()
	for pos in positions:
		var enemy: EnemyAI = enemy_mafia_scene.instantiate() as EnemyAI if enemy_mafia_scene else _create_fallback_mafia()
		get_tree().current_scene.add_child(enemy)
		enemy.global_position = pos
		enemy.state = EnemyAI.AIState.ENGAGE
		_active_enemies.append(enemy)


func _on_enemy_killed(enemy: Node3D, _killer: Node3D) -> void:
	if not is_mission_active:
		return
	_active_enemies.erase(enemy)
	var step := active_mission.steps[current_step_index]
	if step.step_type == MissionStepData.StepType.ELIMINATE_SPAWNED and _active_enemies.is_empty():
		_advance_step()


func _on_player_died() -> void:
	if is_mission_active:
		fail_mission("UI_MISSION_FAILED")


func _cleanup_mission_entities() -> void:
	if _beacon_mesh:
		_beacon_mesh.visible = false
	for e in _active_enemies:
		if is_instance_valid(e):
			e.queue_free()
	_active_enemies.clear()


func _create_objective_beacon() -> void:
	_beacon_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.65
	cyl.height = 2.8
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.78, 0.15, 0.48)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.1)
	mat.emission_energy_multiplier = 2.2
	cyl.material = mat
	_beacon_mesh.mesh = cyl
	_beacon_mesh.visible = false
	call_deferred("add_child", _beacon_mesh)


func _create_fallback_mafia() -> EnemyAI:
	var e := EnemyAI.new()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	e.add_child(col)
	var vis := Node3D.new()
	vis.name = "VisualRoot"
	var m := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.15, 0.15)
	cm.material = mat
	m.mesh = cm
	m.position.y = 0.9
	vis.add_child(m)
	e.add_child(vis)
	var nav := NavigationAgent3D.new()
	nav.name = "NavigationAgent3D"
	e.add_child(nav)
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 75.0
	e.add_child(hc)
	e.collision_layer = 4
	e.collision_mask = 1
	return e


func _register_initial_story_missions() -> void:
	var m1 := MissionData.new()
	m1.mission_id = &"mission_01"
	m1.title_key = "M01_TITLE"
	m1.reward_money = 500
	m1.next_mission_id = &"mission_02"
	m1.steps = [
		_make_dialogue("VIC", "M01_DLG_01", 3.5),
		_make_goto("M01_STEP_01", Vector3(8.0, 0.0, -10.0), 3.5),
		_make_driveto("M01_STEP_02", Vector3(52.0, 0.0, -40.0), 5.5),
		_make_eliminate("M01_STEP_03", Vector3(52.0, 0.0, -40.0), [Vector3(56, 0.2, -35), Vector3(48, 0.2, -45)]),
		_make_goto("M01_STEP_04", Vector3(0.0, 0.0, 0.0), 3.5)
	]
	_mission_catalog[m1.mission_id] = m1
	
	var m2 := MissionData.new()
	m2.mission_id = &"mission_02"
	m2.title_key = "M02_TITLE"
	m2.reward_money = 800
	m2.next_mission_id = &"mission_03"
	m2.steps = [
		_make_dialogue("SAL", "M02_DLG_01", 3.5),
		_make_goto("M02_STEP_01", Vector3(-28.0, 0.0, -22.0), 3.2),
		_make_goto("M02_STEP_02", Vector3(-35.0, 0.0, 26.0), 3.2),
		_make_eliminate("M02_STEP_03", Vector3(26.0, 0.0, 32.0), [Vector3(28, 0.2, 34), Vector3(22, 0.2, 30)])
	]
	_mission_catalog[m2.mission_id] = m2
	
	var m3 := MissionData.new()
	m3.mission_id = &"mission_03"
	m3.title_key = "M03_TITLE"
	m3.reward_money = 1000
	m3.next_mission_id = &"mission_04"
	m3.steps = [
		_make_dialogue("VIC", "M03_DLG_01", 3.5),
		_make_goto("M03_STEP_01", Vector3(-18.0, 0.0, 42.0), 3.5),
		_make_eliminate("M03_STEP_02", Vector3(-18.0, 0.0, 42.0), [Vector3(-12, 0.2, 46), Vector3(-24, 0.2, 48), Vector3(-16, 0.2, 52)], 22.0),
		_make_evade("M03_STEP_03")
	]
	_mission_catalog[m3.mission_id] = m3


func _make_dialogue(spk: String, key: String, dur: float) -> MissionStepData:
	var s := MissionStepData.new()
	s.step_type = MissionStepData.StepType.DIALOGUE
	s.dialogue_speaker = spk
	s.dialogue_key = key
	s.dialogue_duration = dur
	s.objective_key = key
	return s


func _make_goto(key: String, pos: Vector3, rad: float) -> MissionStepData:
	var s := MissionStepData.new()
	s.step_type = MissionStepData.StepType.GO_TO
	s.objective_key = key
	s.target_position = pos
	s.trigger_radius = rad
	return s


func _make_driveto(key: String, pos: Vector3, rad: float) -> MissionStepData:
	var s := MissionStepData.new()
	s.step_type = MissionStepData.StepType.DRIVE_TO
	s.objective_key = key
	s.target_position = pos
	s.trigger_radius = rad
	return s


func _make_eliminate(key: String, pos: Vector3, spawns: Array[Vector3], heat: float = 0.0) -> MissionStepData:
	var s := MissionStepData.new()
	s.step_type = MissionStepData.StepType.ELIMINATE_SPAWNED
	s.objective_key = key
	s.target_position = pos
	s.enemy_spawn_positions = spawns
	s.trigger_wanted_heat = heat
	return s


func _make_evade(key: String) -> MissionStepData:
	var s := MissionStepData.new()
	s.step_type = MissionStepData.StepType.EVADE_WANTED
	s.objective_key = key
	return s
