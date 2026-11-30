class_name SafeAreaAdapter
extends MarginContainer
## Mobil cihazlarda ekran çentiği (notch) ve alt çubuk için güvenli kenar boşluğu uygular.


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _apply_safe_area() -> void:
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_sz: Vector2i = DisplayServer.window_get_size()
	if win_sz.x <= 0 or win_sz.y <= 0:
		return
	add_theme_constant_override("margin_left", maxi(12, safe.position.x))
	add_theme_constant_override("margin_top", maxi(12, safe.position.y))
	add_theme_constant_override("margin_right", maxi(12, win_sz.x - safe.end.x))
	add_theme_constant_override("margin_bottom", maxi(12, win_sz.y - safe.end.y))
