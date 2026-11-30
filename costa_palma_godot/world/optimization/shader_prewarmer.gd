class_name ShaderPrewarmer
extends Node
## Açılış karesinde materyalleri GPU'ya derleyerek mobilde ilk takılmaları önler.

@export var materials_to_warm: Array[Material] = []


func _ready() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or materials_to_warm.is_empty():
		return
	var dummy_group := Node3D.new()
	cam.add_child(dummy_group)
	dummy_group.position = Vector3(0.0, 0.0, -2.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.01, 0.01)
	for mat in materials_to_warm:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		dummy_group.add_child(mi)
	await get_tree().process_frame
	await get_tree().process_frame
	dummy_group.queue_free()
