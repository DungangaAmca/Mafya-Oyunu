class_name MissionData
extends Resource
## Tek bir hikaye görevinin tüm üst verilerini ve adım zincirini tutar.

@export var mission_id: StringName = &"mission_01"
@export var title_key: String = "M01_TITLE"
@export var region_id: StringName = &"playa_dorado"
@export var reward_money: int = 500
@export var clean_rep_delta: int = 0
@export var next_mission_id: StringName = &""
@export var steps: Array[MissionStepData] = []
