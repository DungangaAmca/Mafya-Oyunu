class_name WorldBootstrap
extends Node3D
## main.tscn sahnesinde WorldStreamer'ı başlatır.

@onready var chunks_root: Node3D = $ChunksRoot


func _ready() -> void:
	WorldStreamer.register_world_container(chunks_root)
