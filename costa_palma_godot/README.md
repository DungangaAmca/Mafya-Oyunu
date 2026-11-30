# Costa Palma: Son Çıkış — Yerel Derleme ve Çalıştırma Rehberi

Bu klasör (`costa_palma_godot/`), Godot 4.3+ (GDScript) ile geliştirilmiş **PC (Windows)** ve **Mobil (Android/iOS)** tek kod tabanlı açık dünya aksiyon oyununun tam derlenebilir projesidir.

---

## 1. Klasör İçeriği
- `project.godot` — Tüm Autoload'lar (`EventBus`, `InputManager`, `AudioManager`, `PoolManager`, `GameManager`, `WantedManager`, `SaveManager`, `MissionManager`, `WorldStreamer`, `CutsceneManager`, `PerformanceGuard`), fizik ve mobil render ayarları.
- `export_presets.cfg` — Windows Desktop, Android ve iOS export profilleri.
- `core/` — Autoload yöneticileri ve `Resource` sınıfları (`PlayerConfig`, `VehicleConfig`, `WeaponData`, `MissionData`, `WorldChunkData`).
- `config/` — Karakter, araç ve 5 silahın `.tres` veri dosyaları.
- `entities/` — Oyuncu (`player.tscn`), Raycast araba/motosiklet (`sedan_car.tscn`, `moto_bike.tscn`), tekne/helikopter scriptleri, mafya/polis/trafik/yaya AI sahneleri.
- `missions/` — 40 görevlik hikaye kataloğu (`mission_catalog.gd`).
- `world/` — Ana dünya (`main.tscn`), *Playa Dorado* başlangıç bölgesi (`chunk_01_playa_dorado.tscn`), dinamik gün/gece & yağmur, trafik/yaya doğurucu, dükkanlar, işletme, yan aktiviteler ve optimizasyon araçları.
- `ui/` — Ana menü (`main_menu.tscn`), duraklatma & 7 bölgeli harita menüsü (`pause_map_menu.tscn`), birleşik PC/Mobil çoklu dokunmatik HUD (`touch_hud.tscn`).
- `localization/translations.csv` — Türkçe (`tr`) ve İngilizce (`en`) metin tablosu.
- `.github/workflows/build-release.yml` — GitHub üzerinden otomatik derleme için CI/CD iş akışı.

---

## 2. Bilgisayarda Çalıştırma (Godot Editör)
1. [Godot Engine 4.3+](https://godotengine.org/download) (Standart sürüm — .NET gerekmez) indirin ve açın.
2. **Import** butonuna basıp bu klasördeki `project.godot` dosyasını seçin.
3. İlk açılışta Godot kaynakları (`.csv` çeviriler dahil) otomatik içe aktaracaktır.
4. Sağ üstten **`F5` (Play)** tuşuna basın:
   - Oyun **Ana Menü** ile açılır (`YENİ OYUN`).
   - **PC Kontrolleri:** `WASD` Hareket/Sürüş, `Fare` Kamera, `Shift` Depar, `Space` Zıpla / El Freni, `C` Siper, `Sol Tık` Ateş, `Sağ Tık` Nişan, `R` Şarjör / Radyo, `G` El Bombası, `E` Araca Bin-İn / Etkileşim, `Tab/M` Harita & Ayarlar, `F3` FPS/VRAM Profiler, `F6/F9` Kayıt/Yükle.
   - **PC'de Mobil Dokunmatik Önizleme:** Oyun açıkken **`F1`** tuşuna basın.

---

## 3. Yerel Derleme / Export Alma

### A) Windows (`.exe`)
1. Godot Editör'de **Editor -> Manage Export Templates** menüsünden **4.3.0** şablonlarını indirin.
2. **Project -> Export...** penceresini açın; hazır tanımlı **Windows Desktop** profilini seçin.
3. **Export Project...** diyerek `build/windows/CostaPalma_SonCikis.exe` olarak derleyin.

### B) Android (`.apk` / `.aab`)
1. **OpenJDK 17** ve **Android SDK (Command-line tools + Platform 34 + Build-tools 34)** kurun.
2. Godot içinde **Editor -> Editor Settings -> Export -> Android** altına Android SDK yolunu ve Debug Keystore dosyanızı gösterin.
3. **Project -> Export... -> Android** seçip **Export Project...** ile `.apk` (veya Play Store için `Export Format: AAB` seçip `.aab`) üretin.

### C) iOS (`.ipa` — macOS + Xcode Gerektirir)
1. macOS üzerinde Xcode kurun ve Apple Developer Team ID edinin.
2. **Project -> Export... -> iOS** profilinde `App Store Team ID` alanını doldurun.
3. **Export Project...** ile Xcode projesini dışa aktarıp Xcode üzerinden iPhone/iPad cihazına veya App Store Connect'e derleyin.

### D) Komut Satırından (CLI) Hızlı Derleme
```bash
# 1. İlk kaynak importu
godot --headless --import --quit

# 2. Windows derlemesi
mkdir -p build/windows
godot --headless --export-release "Windows Desktop" build/windows/CostaPalma_SonCikis.exe

# 3. Android derlemesi
mkdir -p build/android
godot --headless --export-debug "Android" build/android/CostaPalma_SonCikis.apk
```
