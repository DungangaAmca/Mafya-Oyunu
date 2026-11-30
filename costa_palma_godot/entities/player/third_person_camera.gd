class_name ThirdPersonCamera
extends Node3D
## Hem yaya omuz üstü (ADS dahil) hem de araç chase-cam modunu yöneten kamera rig'i.

@export var config: PlayerConfig

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _yaw: float = 0.0
var _pitch: float = -12.0
var _target_arm_length: float = 3.5
var _target_fov: float = 72.0

var _follow_vehicle: Node3D = null
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.0


func _ready() -> void:
	if config == null:
		config = load("res://config/default_player_config.tres")
	_target_arm_length = config.default_arm_length
	_target_fov = config.base_fov
	spring_arm.spring_length = _target_arm_length
	spring_arm.position.x = config.shoulder_offset_x
	camera.fov = _target_fov
	
	EventBus.camera_shake_requested.connect(_on_camera_shake_requested)
	EventBus.vehicle_entered.connect(_on_vehicle_entered)
	EventBus.vehicle_exited.connect(_on_vehicle_exited)


func _process(delta: float) -> void:
	var look_delta := InputManager.consume_look_delta(
		delta, config.mouse_sensitivity, config.gamepad_look_sensitivity, config.touch_look_sensitivity
	)
	_yaw -= rad_to_deg(look_delta.x)
	_pitch = clampf(_pitch - rad_to_deg(look_delta.y), config.min_pitch_deg, config.max_pitch_deg)
	
	if _follow_vehicle != null and is_instance_valid(_follow_vehicle):
		global_position = global_position.lerp(_follow_vehicle.global_position + Vector3.UP * 1.4, 18.0 * delta)
		if look_delta.length_squared() < 0.0001 and _follow_vehicle is RigidBody3D:
			var vel := (_follow_vehicle as RigidBody3D).linear_velocity
			if vel.length() > 4.0:
				var target_yaw := rad_to_deg(atan2(-vel.x, -vel.z))
				_yaw = rad_to_deg(lerp_angle(deg_to_rad(_yaw), deg_to_rad(target_yaw), 2.5 * delta))
	
	rotation_degrees.y = _yaw
	spring_arm.rotation_degrees.x = _pitch
	spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_arm_length, config.camera_smooth_speed * delta)
	camera.fov = lerpf(camera.fov, _target_fov, 8.0 * delta)
	_process_shake(delta)


func _on_vehicle_entered(vehicle: Node3D) -> void:
	_follow_vehicle = vehicle
	top_level = true
	spring_arm.position.x = 0.0
	_target_arm_length = 6.2
	_target_fov = 78.0


func _on_vehicle_exited(_vehicle: Node3D) -> void:
	_follow_vehicle = null
	top_level = false
	position = Vector3(0.0, 1.45, 0.0)
	spring_arm.position.x = config.shoulder_offset_x
	_target_arm_length = config.default_arm_length
	_target_fov = config.base_fov


func set_sprint_fx(is_sprinting: bool) -> void:
	if _follow_vehicle == null:
		_target_fov = config.sprint_fov if is_sprinting else config.base_fov


func set_cover_fx(in_cover: bool) -> void:
	if _follow_vehicle == null:
		_target_arm_length = config.cover_arm_length if in_cover else config.default_arm_length


func set_aim_fx(is_aiming: bool) -> void:
	if _follow_vehicle == null:
		_target_arm_length = 2.1 if is_aiming else config.default_arm_length
		_target_fov = 56.0 if is_aiming else config.base_fov


func add_recoil(pitch_deg: float, yaw_deg: float) -> void:
	_pitch = clampf(_pitch + pitch_deg, config.min_pitch_deg, config.max_pitch_deg)
	_yaw += yaw_deg


func get_yaw_basis() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(_yaw))


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(duration, 0.01)
	_shake_timer = _shake_duration


func _process_shake(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var ratio := clampf(_shake_timer / _shake_duration, 0.0, 1.0)
		var amp := _shake_intensity * ratio
		camera.h_offset = randf_range(-amp, amp)
		camera.v_offset = randf_range(-amp, amp)
	else:
		_shake_intensity = 0.0
		camera.h_offset = lerpf(camera.h_offset, 0.0, 15.0 * delta)
		camera.v_offset = lerpf(camera.v_offset, 0.0, 15.0 * delta)
