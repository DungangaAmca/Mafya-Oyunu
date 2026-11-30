class_name WorldChunkData
extends Resource
## Açık dünya haritasındaki her bir ada/bölge parçasının streaming verisi.

@export var chunk_id: StringName = &"playa_dorado"
@export var display_name: String = "Playa Dorado"
@export var scene_path: String = "res://world/chunks/chunk_01_playa_dorado.tscn"
@export var center_pos: Vector3 = Vector3.ZERO
@export var island_size: Vector2 = Vector2(260.0, 260.0)
@export var load_radius: float = 320.0
@export var unload_radius: float = 410.0
@export var accent_color: Color = Color(0.25, 0.27, 0.30)
@export var required_mission_unlocked: StringName = &""
