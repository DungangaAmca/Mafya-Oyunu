extends Node
## Mermi izi, çarpma kıvılcımı ve geçici efektler için hafif nesne havuzu.

var _spark_pool: Array[MeshInstance3D] = []
var _spark_timers: Dictionary = {}
const MAX_SPARKS := 28


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 0.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.25)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.15)
	mat.emission_energy_multiplier = 3.0
	box.material = mat
	
	for i in range(MAX_SPARKS):
		var m := MeshInstance3D.new()
		m.mesh = box
		m.visible = false
		add_child(m)
		_spark_pool.append(m)


func _process(delta: float) -> void:
	for node: MeshInstance3D in _spark_timers.keys():
		_spark_timers[node] -= delta
		if _spark_timers[node] <= 0.0:
			node.visible = false
			_spark_timers.erase(node)


func spawn_impact_spark(world_pos: Vector3, normal: Vector3) -> void:
	for m in _spark_pool:
		if not m.visible:
			m.global_position = world_pos + normal * 0.04
			m.visible = true
			_spark_timers[m] = 0.12
			return
