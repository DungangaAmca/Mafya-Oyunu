class_name MinimapRadar
extends Control
## Oyuncu yönü, düşmanlar, polisler, trafik ve aktif görev hedefini gösteren radar.

@export var radar_range: float = 55.0
var _player: Node3D = null
var _blink_t: float = 0.0
var _has_mission_target: bool = false
var _mission_target_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.mission_step_updated.connect(func(_k, pos: Vector3, has_t: bool):
		_has_mission_target = has_t
		_mission_target_pos = pos
	)
	EventBus.mission_completed.connect(func(_id, _r): _has_mission_target = false)
	EventBus.mission_failed.connect(func(_id, _r): _has_mission_target = false)


func _process(delta: float) -> void:
	_blink_t += delta * 6.0
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.48
	draw_circle(center, radius, Color(0.06, 0.08, 0.12, 0.78))
	var ring_col := Color(0.2, 0.5, 1.0) if (WantedManager.wanted_level > 0 and sin(_blink_t) > 0.0) else Color(0.9, 0.6, 0.25, 0.85)
	draw_arc(center, radius, 0.0, TAU, 48, ring_col, 3.0, true)
	if _player == null:
		return
	var scale_px := radius / radar_range
	
	for p in get_tree().get_nodes_in_group(&"police"):
		_draw_blip(p, center, scale_px, radius, Color(0.25, 0.65, 1.0), 4.0)
	for e in get_tree().get_nodes_in_group(&"enemy"):
		if not e.is_in_group(&"police"):
			_draw_blip(e, center, scale_px, radius, Color(0.95, 0.22, 0.22), 3.5)
	for c in get_tree().get_nodes_in_group(&"traffic_car"):
		_draw_blip(c, center, scale_px, radius, Color(0.7, 0.7, 0.7, 0.65), 2.5)
	
	if _has_mission_target:
		var m_off := _mission_target_pos - _player.global_position
		var mp := Vector2(m_off.x, m_off.z) * scale_px
		if mp.length() > radius - 6.0:
			mp = mp.normalized() * (radius - 6.0)
		draw_circle(center + mp, 5.5, Color(1.0, 0.82, 0.15))
	
	draw_circle(center, 4.5, Color.WHITE)


func _draw_blip(node: Node, center: Vector2, scale_px: float, max_r: float, col: Color, dot_r: float) -> void:
	if not (node is Node3D):
		return
	var offset := (node as Node3D).global_position - _player.global_position
	var p2 := Vector2(offset.x, offset.z) * scale_px
	if p2.length() <= max_r - 5.0:
		draw_circle(center + p2, dot_r, col)
