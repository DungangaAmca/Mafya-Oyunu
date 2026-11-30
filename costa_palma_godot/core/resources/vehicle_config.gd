class_name VehicleConfig
extends Resource
## Araba, Motosiklet, Tekne ve Helikopter fizik ve hasar sabitleri.

enum VehicleType { CAR, MOTORCYCLE, BOAT, HELICOPTER }

@export var vehicle_name: String = "Palma Cruiser"
@export var vehicle_type: VehicleType = VehicleType.CAR

@export_group("Motor ve Hız / Engine")
@export var max_speed_kmh: float = 155.0
@export var reverse_speed_kmh: float = 45.0
@export var engine_force: float = 4800.0
@export var brake_force: float = 6500.0
@export var max_steer_deg: float = 32.0
@export var steer_speed: float = 6.5

@export_group("Süspansiyon ve Tutuş / Suspension")
@export var suspension_rest_dist: float = 0.55
@export var spring_stiffness: float = 28000.0
@export var spring_damping: float = 3400.0
@export var front_lateral_grip: float = 0.88
@export var rear_lateral_grip: float = 0.85
@export var handbrake_rear_grip: float = 0.18
@export var downforce: float = 120.0

@export_group("Motosiklet Ayarları / Motorcycle")
@export var max_lean_deg: float = 34.0
@export var upright_torque: float = 4200.0

@export_group("Tekne ve Helikopter / Boat & Heli")
@export var buoyancy_force: float = 26000.0
@export var water_drag: float = 1.8
@export var heli_lift_force: float = 22000.0
@export var heli_tilt_torque: float = 3500.0
@export var heli_yaw_torque: float = 2800.0

@export_group("Hasar / Damage")
@export var max_health: float = 100.0
@export var min_impact_speed: float = 6.5
@export var impact_damage_multiplier: float = 2.4
