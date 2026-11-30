class_name CrosshairReticle
extends Control
## Geri tepmeye göre açılan ve isabet anında kırmızıya dönen dinamik nişangah.

var _spread: float = 6.0
var _hit_timer: float = 0.0
var _is_kill_hit: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.crosshair_spread_changed.connect(func(s: float): _spread = clampf(s, 5.0, 36.0); queue_redraw())
	EventBus.hit_marker_triggered.connect(func(k: bool): _hit_timer = 0.14; _is_kill_hit = k; queue_redraw())


func _process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var col := Color(1.0, 0.2, 0.2) if (_hit_timer > 0.0 and _is_kill_hit) else (Color(1.0, 0.75, 0.2) if _hit_timer > 0.0 else Color(1, 1, 1, 0.9))
	var line_len := 7.0
	draw_line(c + Vector2(0, -_spread), c + Vector2(0, -_spread - line_len), col, 2.0)
	draw_line(c + Vector2(0, _spread), c + Vector2(0, _spread + line_len), col, 2.0)
	draw_line(c + Vector2(-_spread, 0), c + Vector2(-_spread - line_len, 0), col, 2.0)
	draw_line(c + Vector2(_spread, 0), c + Vector2(_spread + line_len, 0), col, 2.0)
	draw_circle(c, 1.8, col)
