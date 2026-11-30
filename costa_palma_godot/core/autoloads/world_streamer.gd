extends Node
## 7 bölgeyi oyuncunun konumuna göre arka planda yükler/boşaltır ve uzak HLOD siluetlerini yönetir.

var chunks: Array[WorldChunkData] = []
var _loaded_nodes: Dictionary = {}
var _loading_paths: Dictionary = {}
var _hlod_proxies: Dictionary = {}
var _active_region_id: StringName = &""
var _poll_timer: float = 0.0
var _world_container: Node3D = null


func _ready() -> void:
	_register_costa_palma_chunks()


func register_world_container(container: Node3D) -> void:
	_world_container = container
	_loaded_nodes.clear()
	_loading_paths.clear()
	_hlod_proxies.clear()
	_build_hlod_proxies()
	_poll_streaming(true)


func _process(delta: float) -> void:
	if _world_container == null or not is_instance_valid(_world_container):
		return
	_process_threaded_loads()
	_poll_timer -= delta
	if _poll_timer <= 0.0:
		_poll_timer = 0.45
		_poll_streaming(false)


func _poll_streaming(immediate: bool) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var p_pos := player.global_position
	var closest_chunk: WorldChunkData = null
	var closest_dist := INF
	
	for c in chunks:
		var dist := Vector2(p_pos.x - c.center_pos.x, p_pos.z - c.center_pos.z).length()
		if dist < closest_dist:
			closest_dist = dist
			closest_chunk = c
		
		var is_loaded := _loaded_nodes.has(c.chunk_id)
		var is_loading := _loading_paths.has(c.chunk_id)
		if not is_loaded and not is_loading and dist <= c.load_radius:
			_begin_load_chunk(c, immediate)
		elif is_loaded and dist >= c.unload_radius:
			_unload_chunk(c)
	
	if closest_chunk != null and closest_chunk.chunk_id != _active_region_id:
		_active_region_id = closest_chunk.chunk_id
		EventBus.region_changed.emit(closest_chunk.chunk_id, closest_chunk.display_name)


func _begin_load_chunk(c: WorldChunkData, immediate: bool) -> void:
	if ResourceLoader.exists(c.scene_path):
		if immediate:
			var packed := load(c.scene_path) as PackedScene
			if packed:
				_attach_chunk_node(c, packed.instantiate() as Node3D)
		else:
			if ResourceLoader.load_threaded_request(c.scene_path, "PackedScene", true) == OK:
				_loading_paths[c.chunk_id] = c.scene_path
	else:
		_attach_chunk_node(c, _create_procedural_district_blockout(c))


func _process_threaded_loads() -> void:
	for chunk_id: StringName in _loading_paths.keys():
		var path: String = _loading_paths[chunk_id]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var packed := ResourceLoader.load_threaded_get(path) as PackedScene
			_loading_paths.erase(chunk_id)
			if packed:
				var c := _find_chunk(chunk_id)
				if c:
					_attach_chunk_node(c, packed.instantiate() as Node3D)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading_paths.erase(chunk_id)


func _attach_chunk_node(c: WorldChunkData, node: Node3D) -> void:
	if _loaded_nodes.has(c.chunk_id):
		node.queue_free()
		return
	node.name = "Chunk_%s" % String(c.chunk_id)
	_world_container.add_child(node)
	node.global_position = c.center_pos
	_loaded_nodes[c.chunk_id] = node
	if _hlod_proxies.has(c.chunk_id):
		(_hlod_proxies[c.chunk_id] as MeshInstance3D).visible = false
	EventBus.chunk_loaded.emit(c.chunk_id)


func _unload_chunk(c: WorldChunkData) -> void:
	if not _loaded_nodes.has(c.chunk_id):
		return
	var node: Node3D = _loaded_nodes[c.chunk_id]
	_loaded_nodes.erase(c.chunk_id)
	if is_instance_valid(node):
		node.queue_free()
	if _hlod_proxies.has(c.chunk_id):
		(_hlod_proxies[c.chunk_id] as MeshInstance3D).visible = true
	EventBus.chunk_unloaded.emit(c.chunk_id)


func _build_hlod_proxies() -> void:
	for c in chunks:
		var proxy := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(c.island_size.x * 0.65, 14.0, c.island_size.y * 0.65)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c.accent_color.darkened(0.35)
		mat.roughness = 0.9
		box.material = mat
		proxy.mesh = box
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_container.add_child(proxy)
		proxy.global_position = c.center_pos + Vector3(0.0, 5.0, 0.0)
		_hlod_proxies[c.chunk_id] = proxy


func _create_procedural_district_blockout(c: WorldChunkData) -> Node3D:
	var root := Node3D.new()
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(c.island_size.x, 2.0, c.island_size.y)
	col.shape = shape
	ground.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = shape.size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c.accent_color
	bm.material = mat
	mesh_inst.mesh = bm
	ground.add_child(mesh_inst)
	ground.position.y = -0.9
	root.add_child(ground)
	
	var b_count := 8
	for i in range(b_count):
		var b_body := StaticBody3D.new()
		var h := randf_range(12.0, 42.0) if c.chunk_id == &"centro_finans" else randf_range(6.0, 16.0)
		var b_size := Vector3(18.0, h, 18.0)
		var b_col := CollisionShape3D.new()
		var b_shp := BoxShape3D.new()
		b_shp.size = b_size
		b_col.shape = b_shp
		b_body.add_child(b_col)
		var b_mesh := MeshInstance3D.new()
		var b_bm := BoxMesh.new()
		b_bm.size = b_size
		b_mesh.mesh = b_bm
		b_mesh.visibility_range_end = 260.0
		b_body.add_child(b_mesh)
		var angle := (float(i) / float(b_count)) * TAU
		var r := minf(c.island_size.x, c.island_size.y) * 0.28
		b_body.position = Vector3(cos(angle) * r, h * 0.5, sin(angle) * r)
		root.add_child(b_body)
	return root


func _find_chunk(id: StringName) -> WorldChunkData:
	for c in chunks:
		if c.chunk_id == id:
			return c
	return null


func _register_costa_palma_chunks() -> void:
	chunks = [
		_make_chunk(&"playa_dorado", "Playa Dorado", "res://world/chunks/chunk_01_playa_dorado.tscn", Vector3(0, 0, 0), Vector2(260, 260), Color(0.24, 0.26, 0.30)),
		_make_chunk(&"centro_finans", "Centro Finans", "res://world/chunks/chunk_02_centro.tscn", Vector3(-310, 0, 0), Vector2(260, 280), Color(0.20, 0.23, 0.29)),
		_make_chunk(&"barrio_neon", "Barrio Neón", "res://world/chunks/chunk_03_barrio_neon.tscn", Vector3(-310, 0, 310), Vector2(240, 240), Color(0.25, 0.18, 0.28)),
		_make_chunk(&"puerto_viejo", "Puerto Viejo", "res://world/chunks/chunk_04_puerto.tscn", Vector3(0, 0, 310), Vector2(260, 240), Color(0.26, 0.25, 0.22)),
		_make_chunk(&"san_mateo", "San Mateo", "res://world/chunks/chunk_05_san_mateo.tscn", Vector3(310, 0, 0), Vector2(250, 250), Color(0.24, 0.29, 0.22)),
		_make_chunk(&"los_manglares", "Los Manglares", "res://world/chunks/chunk_06_manglares.tscn", Vector3(310, 0, 310), Vector2(280, 280), Color(0.16, 0.24, 0.18)),
		_make_chunk(&"aeropuerto", "Aeropuerto Costa Palma", "res://world/chunks/chunk_07_aeropuerto.tscn", Vector3(-620, 0, 150), Vector2(320, 340), Color(0.28, 0.28, 0.30))
	]


func _make_chunk(id: StringName, dname: String, path: String, center: Vector3, sz: Vector2, col: Color) -> WorldChunkData:
	var c := WorldChunkData.new()
	c.chunk_id = id
	c.display_name = dname
	c.scene_path = path
	c.center_pos = center
	c.island_size = sz
	c.accent_color = col
	return c
