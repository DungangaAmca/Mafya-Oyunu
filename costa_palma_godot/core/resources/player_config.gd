class_name PlayerConfig
extends Resource
## Oyuncu hareket, siper, yakın dövüş ve kamera sabitlerini tutan veri kaynağı.

@export_group("Hareket / Movement")
@export var walk_speed: float = 4.2
@export var sprint_speed: float = 7.6
@export var cover_move_speed: float = 2.6
@export var ground_acceleration: float = 12.0
@export var ground_deceleration: float = 15.0
@export var air_acceleration: float = 4.0
@export var rotation_speed: float = 10.0
@export var jump_velocity: float = 5.2
@export var gravity_multiplier: float = 1.4

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var sprint_stamina_cost: float = 18.0
@export var stamina_regen_rate: float = 14.0
@export var stamina_regen_delay: float = 1.1

@export_group("Siper Sistemi / Cover")
@export var cover_detect_distance: float = 1.15
@export var cover_wall_offset: float = 0.52
@export var cover_ray_height: float = 0.9
@export_flags_3d_physics var cover_collision_mask: int = 1

@export_group("Yakın Dövüş / Melee")
@export var melee_combo_window: float = 0.7
@export var melee_attack_duration: float = 0.32
@export var melee_lunge_speed: float = 3.6
@export var melee_stamina_cost: float = 10.0

@export_group("Kamera / Camera")
@export var mouse_sensitivity: float = 0.0028
@export var gamepad_look_sensitivity: float = 2.6
@export var touch_look_sensitivity: float = 0.0055
@export var min_pitch_deg: float = -45.0
@export var max_pitch_deg: float = 60.0
@export var default_arm_length: float = 3.5
@export var cover_arm_length: float = 3.0
@export var shoulder_offset_x: float = 0.52
@export var camera_smooth_speed: float = 14.0
@export var base_fov: float = 72.0
@export var sprint_fov: float = 80.0
