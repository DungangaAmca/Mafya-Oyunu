class_name MultiMeshPopulator
extends MultiMeshInstance3D
## Onlarca palmiye/sokak lambasını tek GPU çizim çağrısına (Draw Call) indirir.

@export var sample_mesh: Mesh
@export var placement_markers_parent: NodePath
@export var mobile_max_distance: float = 135.0
@export var pc_max_distance: float = 260.0


func _ready() -> void:
	visibility_range_end = mobile_max_distance if (OS.has_feature("android") or OS.has_feature("ios")) else pc_max_distance
	visibility_range_end_margin = 15.0
	visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if sample_mesh == null or placement_markers_parent.is_empty():
		return
	var markers_root := get_node_or_null(placement_markers_parent)
	if markers_root == null:
		return
	var points: Array[Transform3D] = []
	for child in markers_root.get_children():
		if child is Node3D:
			points.append((child as Node3D).transform)
			child.visible = false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sample_mesh
	mm.instance_count = points.size()
	for i in range(points.size()):
		mm.set_instance_transform(i, points[i])
	multimesh = mm
