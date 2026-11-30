extends Node
## Tüm oyun sistemleri arasında gevşek bağlılık sağlayan global sinyal merkezi.

# Oyuncu durumu ve istatistik sinyalleri
signal player_health_changed(current_hp: float, max_hp: float)
signal player_stamina_changed(current_stamina: float, max_stamina: float)
signal player_state_changed(new_state: StringName)
signal player_melee_triggered(combo_index: int)
signal player_died()
signal interactable_vehicle_changed(vehicle: Node3D)

# Silah ve savaş sinyalleri
signal weapon_equipped(weapon_name: String, weapon_type: int)
signal weapon_ammo_changed(clip_ammo: int, reserve_ammo: int)
signal crosshair_spread_changed(spread_px: float)
signal hit_marker_triggered(is_kill: bool)
signal enemy_killed(enemy: Node3D, killer: Node3D)
signal reinforcements_requested(target_pos: Vector3, faction_id: StringName)

# Araç ve radyo sinyalleri
signal vehicle_entered(vehicle: Node3D)
signal vehicle_exited(vehicle: Node3D)
signal vehicle_health_changed(current_hp: float, max_hp: float)
signal vehicle_speed_changed(speed_kmh: float)
signal radio_station_changed(station_name: String, track_title: String)

# Dünya, Ekonomi ve Arananlık sinyalleri
signal money_changed(new_amount: int, delta: int)
signal time_of_day_changed(hour: int, minute: int)
signal weather_changed(weather_name: StringName)
signal crime_committed(crime_type: StringName, heat_amount: float, world_pos: Vector3)
signal wanted_level_changed(stars: int, is_evading: bool)

# Görev, Diyalog ve Kayıt sinyalleri
signal mission_started(mission_id: StringName, title_key: String)
signal mission_step_updated(objective_key: String, target_pos: Vector3, has_target: bool)
signal mission_completed(mission_id: StringName, reward_money: int)
signal mission_failed(mission_id: StringName, reason_key: String)
signal dialogue_line_requested(speaker: String, line_key: String, duration: float)
signal toast_message_requested(message_key: String)

# Streaming ve Bölge sinyalleri
signal region_changed(region_id: StringName, display_name: String)
signal chunk_loaded(chunk_id: StringName)
signal chunk_unloaded(chunk_id: StringName)

# Kamera ve Arayüz sinyalleri
signal camera_shake_requested(intensity: float, duration: float)
signal touch_controls_toggled(is_enabled: bool)
