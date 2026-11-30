class_name MissionCatalog
extends RefCounted
## 5 Perde / 40 Ana Hikaye Görevini veri odaklı olarak oluşturur.

const REGION_CENTERS := {
	&"playa_dorado": Vector3(0, 0, 0),
	&"centro_finans": Vector3(-310, 0, 0),
	&"barrio_neon": Vector3(-310, 0, 310),
	&"puerto_viejo": Vector3(0, 0, 310),
	&"san_mateo": Vector3(310, 0, 0),
	&"los_manglares": Vector3(310, 0, 310),
	&"aeropuerto": Vector3(-620, 0, 150)
}


static func populate_all_40_missions(catalog: Dictionary) -> void:
	var specs: Array[Dictionary] = [
		{"id":"mission_04", "t":"Gece Vardiyası", "reg":&"barrio_neon", "rew":1200, "rep":0, "type":"drive"},
		{"id":"mission_05", "t":"Tamirhane Hayali", "reg":&"san_mateo", "rew":1500, "rep":10, "type":"drive"},
		{"id":"mission_06", "t":"Tuzlu Para", "reg":&"puerto_viejo", "rew":2000, "rep":0, "type":"combat"},
		{"id":"mission_07", "t":"Roxy'nin Mesajı", "reg":&"barrio_neon", "rew":2200, "rep":0, "type":"chase"},
		{"id":"mission_08", "t":"Patronun Masası", "reg":&"centro_finans", "rew":3500, "rep":-5, "type":"combat"},
		{"id":"mission_09", "t":"Kirli Rozet", "reg":&"centro_finans", "rew":2500, "rep":0, "type":"drive"},
		{"id":"mission_10", "t":"Zehirli Sevkiyat", "reg":&"puerto_viejo", "rew":3200, "rep":-10, "type":"heat"},
		{"id":"mission_11", "t":"Kayıp Parça", "reg":&"san_mateo", "rew":2000, "rep":15, "type":"drive"},
		{"id":"mission_12", "t":"Neon Gölgeleri", "reg":&"barrio_neon", "rew":3500, "rep":0, "type":"combat"},
		{"id":"mission_13", "t":"Yüksek Gerilim", "reg":&"centro_finans", "rew":4000, "rep":0, "type":"heat"},
		{"id":"mission_14", "t":"Bataklık Sırları", "reg":&"los_manglares", "rew":4200, "rep":-5, "type":"combat"},
		{"id":"mission_15", "t":"Lucia'nın Konseri", "reg":&"san_mateo", "rew":2500, "rep":20, "type":"drive"},
		{"id":"mission_16", "t":"Çift Taraflı Oyun", "reg":&"centro_finans", "rew":5000, "rep":-5, "type":"combat"},
		{"id":"mission_17", "t":"Köprüdeki Ateş", "reg":&"puerto_viejo", "rew":6000, "rep":0, "type":"heat"},
		{"id":"mission_18", "t":"Kırmızı Alarm", "reg":&"san_mateo", "rew":4500, "rep":10, "type":"combat"},
		{"id":"mission_19", "t":"İntikam Yolu", "reg":&"barrio_neon", "rew":5000, "rep":0, "type":"chase"},
		{"id":"mission_20", "t":"Çelik Kafes", "reg":&"puerto_viejo", "rew":5500, "rep":0, "type":"chase"},
		{"id":"mission_21", "t":"Köstebeğin İzi", "reg":&"barrio_neon", "rew":4800, "rep":0, "type":"combat"},
		{"id":"mission_22", "t":"Banka Kasası", "reg":&"centro_finans", "rew":8000, "rep":-10, "type":"heat"},
		{"id":"mission_23", "t":"Karanlık Kıyı", "reg":&"los_manglares", "rew":5500, "rep":10, "type":"combat"},
		{"id":"mission_24", "t":"Gökyüzü Gözcüsü", "reg":&"aeropuerto", "rew":7000, "rep":0, "type":"heat"},
		{"id":"mission_25", "t":"Dante'nin Tuzağı", "reg":&"centro_finans", "rew":6500, "rep":0, "type":"combat"},
		{"id":"mission_26", "t":"Büyük Sevkiyat", "reg":&"puerto_viejo", "rew":8500, "rep":0, "type":"combat"},
		{"id":"mission_27", "t":"Kaptan'ın Düşüşü", "reg":&"puerto_viejo", "rew":12000, "rep":0, "type":"combat"},
		{"id":"mission_28", "t":"Son Ödeme", "reg":&"centro_finans", "rew":15000, "rep":15, "type":"drive"},
		{"id":"mission_29", "t":"Yeni Tabela", "reg":&"san_mateo", "rew":3000, "rep":30, "type":"drive"},
		{"id":"mission_30", "t":"Sahilde Gün Batımı", "reg":&"playa_dorado", "rew":0, "rep":25, "type":"drive"},
		{"id":"mission_31", "t":"Eski Dosyalar", "reg":&"centro_finans", "rew":4000, "rep":0, "type":"combat"},
		{"id":"mission_32", "t":"Kırılan Zincir", "reg":&"playa_dorado", "rew":5000, "rep":0, "type":"chase"},
		{"id":"mission_33", "t":"Kral Öldü", "reg":&"centro_finans", "rew":0, "rep":0, "type":"drive"},
		{"id":"mission_34", "t":"Yanan Tulum", "reg":&"san_mateo", "rew":0, "rep":10, "type":"combat"},
		{"id":"mission_35", "t":"Son Günah", "reg":&"san_mateo", "rew":0, "rep":20, "type":"combat"},
		{"id":"mission_36", "t":"Gölge Geri Dönüyor", "reg":&"barrio_neon", "rew":5000, "rep":0, "type":"combat"},
		{"id":"mission_37", "t":"Sıçanın Sonu", "reg":&"los_manglares", "rew":0, "rep":0, "type":"combat"},
		{"id":"mission_38", "t":"Kızıl Pist", "reg":&"aeropuerto", "rew":0, "rep":25, "type":"heat"},
		{"id":"mission_39", "t":"Karanlıkta Tek Başına", "reg":&"puerto_viejo", "rew":0, "rep":20, "type":"heat"},
		{"id":"mission_40", "t":"Son Çıkış", "reg":&"puerto_viejo", "rew":0, "rep":50, "type":"final"}
	]
	
	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var m := MissionData.new()
		m.mission_id = StringName(sp["id"])
		m.title_key = sp["t"]
		m.region_id = sp["reg"]
		m.reward_money = sp["rew"]
		m.clean_rep_delta = sp["rep"]
		m.next_mission_id = StringName(specs[i + 1]["id"]) if i + 1 < specs.size() else &""
		
		var base: Vector3 = REGION_CENTERS[m.region_id]
		var target := base + Vector3(randf_range(-40, 40), 0.2, randf_range(-40, 40))
		
		var step_go := MissionStepData.new()
		step_go.step_type = MissionStepData.StepType.GO_TO
		step_go.objective_key = "%s: Hedef bölgeye ulaş" % sp["t"]
		step_go.target_position = target
		step_go.trigger_radius = 5.0
		m.steps.append(step_go)
		
		if sp["type"] in ["combat", "heat", "chase", "final"]:
			var step_fight := MissionStepData.new()
			step_fight.step_type = MissionStepData.StepType.ELIMINATE_SPAWNED
			step_fight.objective_key = "%s: Hedefleri temizle" % sp["t"]
			step_fight.target_position = target
			step_fight.enemy_spawn_positions = [
				target + Vector3(8, 0.2, 5),
				target + Vector3(-8, 0.2, -5),
				target + Vector3(0, 0.2, 10)
			]
			if sp["type"] == "heat":
				step_fight.trigger_wanted_heat = 45.0
			m.steps.append(step_fight)
		
		if sp["type"] == "heat":
			var step_evade := MissionStepData.new()
			step_evade.step_type = MissionStepData.StepType.EVADE_WANTED
			step_evade.objective_key = "Polis takibinden kurtul!"
			m.steps.append(step_evade)
		
		catalog[m.mission_id] = m
