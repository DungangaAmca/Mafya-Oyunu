# GitHub Üzerinden Otomatik Derleme (CI/CD) Rehberi

Bu proje, kendi bilgisayarınızda Godot veya Android SDK kurmanıza gerek kalmadan **GitHub Actions** üzerinden otomatik olarak **Windows (`.exe`)** ve **Android (`.apk`)** kurulum dosyaları üretecek şekilde yapılandırılmıştır.

Hazır iş akışı dosyası: `.github/workflows/build-release.yml`

---

## Adım 1: Projeyi GitHub'a Yükleyin
`costa_palma_godot` klasörünün **içini** (kök dizinde `project.godot` ve `.github/` olacak şekilde) yeni bir GitHub deposuna yükleyin:

```bash
cd costa_palma_godot
git init
git add .
git commit -m "Costa Palma: Son Cikis - Ilk derlenebilir surum"
git branch -M main
git remote add origin https://github.com/KULLANICI_ADINIZ/costa-palma-godot.git
git push -u origin main
```

> **Önemli Kontrol:** GitHub deponuzun ana sayfasında `project.godot`, `export_presets.cfg` ve `.github/workflows/build-release.yml` dosyaları doğrudan kök dizinde görünmelidir. Eğer tüm klasörü alt klasör olarak yüklediyseniz workflow tetiklenmez veya çalışma dizini eklemeniz gerekir.

---

## Adım 2: GitHub Actions İzinlerini Doğrulayın (Release İçin)
1. GitHub deponuzda **Settings -> Actions -> General** bölümüne gidin.
2. **Workflow permissions** altında **Read and write permissions** seçeneğini işaretleyip **Save** butonuna basın. *(Tag atıldığında otomatik GitHub Release oluşturabilmek için gereklidir.)*

---

## Adım 3: Derlemeyi Başlatın

### Yöntem A — Her Push veya Manuel Tetikleme (Artifact Olarak İndirme)
- `main` dalına her `git push` yaptığınızda veya GitHub'da **Actions -> Costa Palma Build & Export -> Run workflow** butonuna bastığınızda iki iş paralel başlar:
  1. **Windows Desktop (`.exe`)**
  2. **Android (`.apk`)**
- İşlem ~3–5 dakika sürer. İş bittiğinde **Actions** sayfasının en altındaki **Artifacts** bölümünden:
  - `CostaPalma-Windows-x64.zip`
  - `CostaPalma-Android-arm64.zip`
  dosyalarını doğrudan indirip Windows PC veya Android telefonunuza kurabilirsiniz.

### Yöntem B — Sürüm Etiketiyle Otomatik GitHub Release Yayınlama
Oyunun bir sürümünü yayınlamak için `v` ile başlayan bir tag gönderin:
```bash
git tag v0.8.0
git push origin v0.8.0
```
Derleme bittiğinde GitHub deponuzun sağ tarafındaki **Releases** sekmesinde `v0.8.0` sürümü altında `.exe` ve `.apk` dosyaları otomatik olarak yayınlanır.

---

## Adım 4: Google Play İçin İmzalı Release APK / AAB Üretmek (İsteğe Bağlı)
Varsayılan workflow test kurulumu için otomatik **Debug Keystore** ile imzalanmış `.apk` üretir. Mağaza yayını için kendi keystore'unuzu kullanmak isterseniz:
1. Bilgisayarınızda keystore üretin:
   ```bash
   keytool -genkey -v -keystore release.keystore -alias costapalma -keyalg RSA -keysize 2048 -validity 10000
   ```
2. Base64'e çevirin: `base64 -w 0 release.keystore`
3. GitHub deponuzda **Settings -> Secrets and variables -> Actions** altına şu 4 gizli anahtarı ekleyin:
   - `ANDROID_KEYSTORE_BASE64`
   - `ANDROID_KEYSTORE_USER` (`costapalma`)
   - `ANDROID_KEYSTORE_PASS`
   - `ANDROID_KEY_PASS`
4. `build-release.yml` içindeki `--export-debug "Android"` satırını `--export-release "Android"` yapıp `export_presets.cfg` içinde `gradle_build/export_format=1` (AAB) olarak güncelleyin.

---

## Sık Karşılaşılan GitHub Derleme Sorunları ve Çözümleri
| Sorun | Nedeni | Çözüm |
|---|---|---|
| `No export_presets.cfg found` | Depo kökü yanlış yerde | `project.godot` ve `export_presets.cfg` dosyalarının repo kökünde olduğundan emin olun. |
| `Invalid scene / Missing resource` | `.gd` veya `.tres` yolu hatalı | Yeni dosya eklediğinizde Godot'daki `res://` yolunun büyük/küçük harfine dikkat edin (Linux CI büyük/küçük harf duyarlıdır!). |
| `Android APK telefona kurulmuyor` | Debug imza çakışması | Telefonunuzda önceki bir sürüm varsa kaldırıp yeni APK'yı kurun (`Bilinmeyen Kaynaklar` iznini açın). |
| `iOS neden workflow'da yok?` | Apple Xcode zorunluluğu | iOS derlemesi için `.github/workflows/build-release.yml` içine `runs-on: macos-14` job'ı ve Apple sertifikalarınız (`p12` + `mobileprovision`) eklenmelidir. |
