class_name BoatVehicle
extends BaseVehicle
## Su kaldırma kuvveti ve dümen fiziklerine sahip sürat teknesi.

@export var water_level_y: float = 0.0
@export var float_points: Array[Marker3D] = []


func _process_vehicle_physics(_delta: float) -> void:
	for pt in float_points:
		var depth := water_level_y - pt.global_position.y
		if depth > 0.0:
			var lift := Vector3.UP * clampf(depth, 0.0, 1.5) * (config.buoyancy_force / maxf(1, float_points.size()))
			apply_force(lift, pt.global_position - global_position)
	
	var is_in_water := global_position.y < water_level_y + 0.8
	linear_damp = config.water_drag if is_in_water else 0.1
	angular_damp = 2.4 if is_in_water else 0.2
	if driver == null or not is_in_water:
		return
	var throttle := InputManager.get_vehicle_throttle()
	var steer := InputManager.get_vehicle_steer()
	apply_central_force((-global_transform.basis.z) * throttle * config.engine_force)
	apply_torque(Vector3.UP * (-steer * 2200.0 * (0.4 + absf(throttle))))
