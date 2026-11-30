class_name MissionStepData
extends Resource
## Bir hikaye görevinin tek bir aşamasını tanımlayan veri kaynağı.

enum StepType { DIALOGUE, GO_TO, DRIVE_TO, ELIMINATE_SPAWNED, EVADE_WANTED }

@export var step_type: StepType = StepType.GO_TO
@export var objective_key: String = "M01_STEP_01"
@export var target_position: Vector3 = Vector3.ZERO
@export var trigger_radius: float = 3.5

@export_group("Diyalog / Dialogue")
@export var dialogue_speaker: String = "VIC"
@export var dialogue_key: String = ""
@export var dialogue_duration: float = 4.0

@export_group("Çatışma ve Polis / Combat & Heat")
@export var enemy_spawn_positions: Array[Vector3] = []
@export var trigger_wanted_heat: float = 0.0
