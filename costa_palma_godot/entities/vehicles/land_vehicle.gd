class_name LandVehicle
extends BaseVehicle
## Raycast süspansiyonlu Araba (4 teker) ve Motosiklet (2 teker + yatma) kontrolcüsü.

@export var wheel_raycasts: Array[RayCast3D] = []
@export var wheel_meshes: Array[Node3D] = []
@export var is_front_wheel: Array[bool] = [true, true, false, false]
@export var visual_body: Node3D

var _prev_compressions: Array[float] = []
var _current_steer: float = 0.0


func _ready() -> void:
	super._ready()
	_prev_compressions.resize(wheel_raycasts.size())
	_prev_compressions.fill(0.0)


func _process_vehicle_physics(delta: float) -> void:
	var throttle := InputManager.get_vehicle_throttle() if driver != null else 0.0
	var steer_input := InputManager.get_vehicle_steer() if driver != null else 0.0
	var handbrake := InputManager.is_action_held(&"handbrake") if driver != null else true
	
	_current_steer = lerpf(_current_steer, steer_input, config.steer_speed * delta)
	var steer_rad := -_current_steer * deg_to_rad(config.max_steer_deg)
	var forward_dir := -global_transform.basis.z
	var forward_speed_mps := linear_velocity.dot(forward_dir)
	var forward_speed_kmh := forward_speed_mps * 3.6
	var grounded_wheels := 0
	
	for i in range(wheel_raycasts.size()):
		var ray := wheel_raycasts[i]
		var is_front := is_front_wheel[i] if i < is_front_wheel.size() else false
		if is_front:
			ray.rotation.y = steer_rad
		ray.target_position = Vector3(0.0, -config.suspension_rest_dist, 0.0)
		ray.force_raycast_update()
		
		var compression := 0.0
		if ray.is_colliding():
			grounded_wheels += 1
			var dist := ray.global_position.distance_to(ray.get_collision_point())
			compression = clampf(config.suspension_rest_dist - dist, 0.0, config.suspension_rest_dist)
			var spring_vel := (compression - _prev_compressions[i]) / maxf(delta, 0.001)
			var susp_force := maxf(0.0, (compression * config.spring_stiffness) + (spring_vel * config.spring_damping))
			var force_pos := ray.global_position - global_position
			apply_force(global_transform.basis.y * susp_force, force_pos)
			
			var wheel_fwd := -ray.global_transform.basis.z
			var wheel_right := ray.global_transform.basis.x
			if throttle > 0.05 and forward_speed_kmh < config.max_speed_kmh:
				apply_force(wheel_fwd * (config.engine_force / wheel_raycasts.size()) * throttle, force_pos)
			elif throttle < -0.05:
				if forward_speed_kmh > 4.0:
					apply_force(-wheel_fwd * (config.brake_force / wheel_raycasts.size()), force_pos)
				elif forward_speed_kmh > -config.reverse_speed_kmh:
					apply_force(wheel_fwd * (config.engine_force * 0.65 / wheel_raycasts.size()) * throttle, force_pos)
			elif handbrake:
				apply_force(-wheel_fwd * signf(forward_speed_mps) * (config.brake_force * 0.25), force_pos)
			
			var grip := config.front_lateral_grip if is_front else (config.handbrake_rear_grip if handbrake else config.rear_lateral_grip)
			var lateral_vel := linear_velocity.dot(wheel_right)
			apply_force(-wheel_right * lateral_vel * (mass / wheel_raycasts.size()) * grip * 10.0, force_pos)
		
		_prev_compressions[i] = compression
		if i < wheel_meshes.size() and wheel_meshes[i] != null:
			var mesh := wheel_meshes[i]
			mesh.position.y = ray.position.y - (config.suspension_rest_dist - compression) + 0.32
			if is_front:
				mesh.rotation.y = steer_rad
			mesh.rotate_x(-forward_speed_mps * delta * 2.2)
	
	if grounded_wheels > 0:
		apply_central_force(-Vector3.UP * config.downforce * absf(forward_speed_mps))
	
	if config.vehicle_type == VehicleConfig.VehicleType.MOTORCYCLE:
		var up_correction := global_transform.basis.y.cross(Vector3.UP)
		apply_torque(up_correction * config.upright_torque - angular_velocity * 320.0)
		if visual_body:
			var speed_factor := clampf(absf(forward_speed_kmh) / 60.0, 0.0, 1.0)
			var target_lean := -_current_steer * deg_to_rad(config.max_lean_deg) * speed_factor
			visual_body.rotation.z = lerpf(visual_body.rotation.z, target_lean, 7.0 * delta)
