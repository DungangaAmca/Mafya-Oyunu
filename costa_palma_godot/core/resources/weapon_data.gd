class_name WeaponData
extends Resource
## Silah istatistikleri, geri tepme ve mermi ayarlarını tutar.

enum WeaponType { PISTOL, SHOTGUN, SMG, RIFLE, GRENADE }

@export var weapon_id: StringName = &"pistol_9mm"
@export var display_name: String = "9mm Tabanca"
@export var weapon_type: WeaponType = WeaponType.PISTOL

@export_group("Ateş & Hasar / Firing")
@export var damage: float = 24.0
@export var fire_rate_rps: float = 4.5
@export var is_automatic: bool = false
@export var pellets_per_shot: int = 1
@export var effective_range: float = 65.0

@export_group("Mermi & Şarjör / Ammo")
@export var clip_size: int = 12
@export var max_reserve_ammo: int = 84
@export var reload_time: float = 1.4

@export_group("İsabet & Geri Tepme / Accuracy")
@export var base_spread_deg: float = 1.2
@export var max_spread_deg: float = 5.5
@export var spread_per_shot_deg: float = 0.7
@export var recoil_pitch_deg: float = 1.6
@export var recoil_yaw_deg: float = 0.5
