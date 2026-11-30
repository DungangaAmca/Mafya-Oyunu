class_name HelicopterVehicle
extends BaseVehicle
## Arcade/yarı-simülasyon helikopter kontrolcüsü (Yükselme, yatış, dönüş ve pervane).

@export var main_rotor: Node3D
@export var tail_rotor: Node3D
var _rotor_speed: float = 0.0


func _process_vehicle_physics(delta: float) -> void:
	var target_rotor := 26.0 if driver != null else 0.0
	_rotor_speed = lerpf(_rotor_speed, target_rotor, 2.0 * delta)
	if main_rotor: main_rotor.rotate_y(_rotor_speed * delta)
	if tail_rotor: tail_rotor.rotate_x(_rotor_speed * 1.6 * delta)
	if driver == null:
		return
	
	var move := InputManager.get_move_vector()
	var ascend := 1.0 if InputManager.is_action_held(&"heli_up") else 0.0
	var descend := 1.0 if InputManager.is_action_held(&"heli_down") else 0.0
	var collective := ascend - descend
	var hover_force := mass * 9.81
	apply_central_force(global_transform.basis.y * (hover_force + collective * config.heli_lift_force * 0.45))
	apply_torque(global_transform.basis.x * (-move.y * config.heli_tilt_torque))
	apply_torque(Vector3.UP * (-move.x * config.heli_yaw_torque))
	var stabilize := global_transform.basis.y.cross(Vector3.UP)
	apply_torque(stabilize * config.upright_torque * 0.65 - angular_velocity * 450.0)
