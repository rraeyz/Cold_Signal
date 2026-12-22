# Cold Signal — Case 4B | Faz 2 Yerel Devir Rehberi (RTX 4050)

Bu rehber, **Faz 1 (Bulut — %100 otonom mimari, oyun mantığı, 5 odalı sahne, 3 araç, Gerilim Yönetmeni, 2D Kanıt Panosu, EN+TR yerelleştirme, 3 fotorealizm shader'ı, Raycast Audio Occlusion ve tam headless test paketi)** tamamlandıktan sonra **yerel RTX 4050 bilgisayarınızda** yapacağınız kesin **Faz 2** adımlarını içerir.

> [!IMPORTANT]
> Faz 1'de GPU olmadan sahte ışık pişirme (`LightmapGI` / `VoxelGI`) veya görsel kalite iddiası **yapılmadı** ve büyük CC0 binary dosyaları `.gitignore` ile repo dışında tutuldu. Aşağıdaki sırayı takip ederek 15–20 dakika içinde tam fotorealistik sürüme geçebilirsiniz.

---

## 1. Ön Koşullar & Depoyu Klonlama

- **Godot 4.6.2-stable (Standard / GDScript, Forward+)** — https://github.com/godotengine/godot/releases/tag/4.6.2-stable
- **Python 3.10+** (ek `pip` paketi gerekmez, yalnızca standart kütüphane kullanır)
- **Git**

```bash
git clone https://github.com/rraeyz/Cold_Signal.git
cd Cold_Signal
```

---

## 2. CC0 Fotorealistik 3D Modeller, PBR Dokular, HDRI & Decals İndirme

Tüm 32 Poly Haven 1K `.gltf` (ve `.fbx` fallback) modeli, 10 Poly Haven 1K PBR dokusu (`Diffuse`, `nor_gl`, `arm`), 2 Gece HDRI (`.hdr`) ve 5 AmbientCG 1K nem/sızıntı `Decal` paketini tek komutla indirin:

```bash
python3 tools/fetch_assets.py --all
```

- İndirilen dosyalar gitignored klasörlere (`assets/models/`, `assets/textures/`, `assets/hdri/`) iner.
- `CREDITS.md` otomatik güncellenir.
- Belirli bir paketi tekrar çekmek için: `python3 tools/fetch_assets.py --only Sofa_01,Leaking013A`

---

## 3. Gerçek CC0 Ses Kurulumu (Sıfır Sentez — Gerçek Kayıtlar)

### 3.1. Kenney CC0 Otomatik Çekimi & Eksik Ses Denetimi
```bash
python3 tools/fetch_audio.py
```
Bu script Kenney CC0 arayüz ve darbe seslerini (`click`, `flashlight_click`, `pin_card`, `footstep_wood_*`, `footstep_carpet_1`, `door_slam`, `breaker_switch`) otomatik indirir ve geriye kalan ortam/korku seslerinin listesini raporlar.

### 3.2. Eksik Ortam & Korku Sesleri (Önerilen Ücretsiz Kaynaklar)
- **Sonniss GDC Game Audio Bundles (Ücretsiz Royalty-Free — Şiddetle Önerilir):** https://sonniss.com/gameaudiogdc
- **Freesound CC0 Araması:** https://freesound.org/search/?f=license:%22Creative+Commons+0%22

Aşağıdaki `.ogg` dosyalarını (`.wav` da desteklenir, manifest'te `.ogg` olarak tanımlıdır) ilgili yollara yerleştirin. Eksik olan herhangi bir ses dosyasında oyun **hata vermeden güvenli sessiz fallback** ile çalışmaya devam eder:

| Audio ID | Hedef Dosya Yolu | Bus | Önerilen Arama / İçerik |
| --- | --- | --- | --- |
| `amb_rain_window` | `assets/audio/ambience/rain_on_window.ogg` | `Ambience` | Gece pencereye vuran yağmur (loop) |
| `amb_room_tone` | `assets/audio/ambience/apartment_room_tone.ogg` | `Ambience` | Karanlık eski apartman oda uğultusu (loop) |
| `sfx_radio_1047` | `assets/audio/sfx/radio_static_1047.ogg` | `Room_Dry` | AM radyo 104.7 MHz statik/parazit (9 sn) |
| `sfx_tv_static` | `assets/audio/sfx/tv_static_burst.ogg` | `Room_Dry` | Tüplü TV 4 sn statik patlaması |
| `sfx_wood_creak` | `assets/audio/sfx/floorboard_creak.ogg` | `Room_Dry` | Eski parke/ahşap gıcırtısı |
| `sfx_bath_whisper` | `assets/audio/sfx/bathroom_whisper.ogg` | `Room_Bath` | Uzak tedirgin edici fısıltı |
| `sfx_bath_drip` | `assets/audio/sfx/bathroom_drip.ogg` | `Room_Bath` | Banyo musluğu su damlaması (loop) |
| `sfx_door_open` | `assets/audio/sfx/door_creak_open.ogg` | `Room_Dry` | Ahşap kapı menteşe gıcırtısı |
| `sfx_surge_hum` | `assets/audio/sfx/surge_sub_hum.ogg` | `Ambience` | Trafo/elektrik gerilim uğultusu |
| `sfx_camera_shutter` | `assets/audio/sfx/camera_shutter_flash.ogg` | `UI` | Eski SLR deklanşör + flaş şarj sesi |
| `sfx_emf_beep` | `assets/audio/sfx/emf_meter_tick.ogg` | `UI` | EMF/Geiger kısa elektronik bip |
| `vo_radio_1047_en` _(opsiyonel)_ | `assets/audio/vo/en/radio_1047.ogg` | `Room_Dry` | Mert Kaya 03:14 telsiz İngilizce seslendirme |
| `vo_radio_1047_tr` _(opsiyonel)_ | `assets/audio/vo/tr/radio_1047.ogg` | `Room_Dry` | Mert Kaya 03:14 telsiz Türkçe seslendirme |

---

## 4. Godot 4.6.2 Kaynak İçe Aktarma (Import) & Yerel Test Doğrulaması

```bash
godot --headless --path . --import --quit
godot --headless --path . --script res://tests/run_tests.gd
```
Beklenen çıktı: **0 `SCRIPT ERROR`**, tüm testler **`PASS`**, ve `AssetSlot dynamically loaded real Poly Haven glTF` onaylı.

---

## 5. RTX 4050 Üzerinde Işık Pişirme (`LightmapGI` + `VoxelGI`)

1. Projeyi **Godot 4.6.2 Editor** ile açın ve `scenes/game/case_4b_main.tscn` (veya `scenes/world/apartment_4b.tscn`) sahnesini çalıştırıp `AssetSlot` modellerinin gerçek Poly Haven glTF'ler olarak yerleştiğini ve ölçeklerini gözle doğrulayın.
2. **İsteğe bağlı statik sahne anlık görüntüsü (Bakery için):** `Apartment4B` şu an temiz ve modüler olarak çalışma anında inşa ediliyor; `LightmapGI` / `VoxelGI` bake için `Apartment4B` script'inin başına geçici `@tool` ekleyebilir veya `GeneratedApartment` düğümünü sahneye kaydetip (`Scene -> Save Branch as Scene`) aşağıdaki adımları uygulayabilirsiniz:
   - **`VoxelGI_Phase2Bake`** düğümünü seçin (`Size: 11.0 × 3.6 × 9.5`, `Subdiv: 128`) → üst araç çubuğundan **Bake VoxelGI** tıklayın.
   - **`LightmapGI_Phase2Bake`** düğümünü seçin (`Quality: High`, `Bounces: 3`, `Interior: On`) → statik mimari yüzeylerin `GI Mode = Static` olduğundan emin olup **Bake Lightmaps** tıklayın.
   - 5 odadaki **`ReflectionProbe`** (`RP_Hallway`, `RP_Living`, `RP_Study`, `RP_Bedroom`, `RP_Bathroom`) düğümlerinin `Box Projection = On` ve `Interior = On` olduğunu doğrulayın; `Project Settings -> Rendering -> Reflections` altında **Ambient Specular Occlusion** ayarını kontrol edin.
3. **Gölge Bütçesi Kontrolü:** Aktif `shadow_enabled = true` ışık sayısı **en fazla 4** kalmalı (2 pencere soğuk mavi ay ışığı `#7fb3ff`, 1 Salon sıcak tungsten `#ffbe76`, 1 oyuncu el feneri `SpotLight3D`).

---

## 6. Volumetric Fog, Karanlık ve Fener Denge Ayarı

Gerçek ekranda (`F5` ile çalıştırarak) aşağıdaki 4 parametreyi RTX 4050 üzerinde gözle ince ayarlayın (`scripts/world/apartment_4b.gd` ve `scripts/player/fps_controller.gd`):
- `WorldEnvironment -> Volumetric Fog`: `density = 0.018`, `anisotropy = 0.7`, `albedo = #8cadde` (fener konisinde hafif sis huzmesi görünmeli, odayı süt beyazına çevirmemeli).
- `WorldEnvironment -> Tonemap`: `AgX`, `exposure = 1.05` (sigorta atıkken odalar tamamen zifiri körlük yerine ay ışığında silüet seçilecek kadar loş olmalı).
- `FlashlightSpot`: Normal mod `light_energy = 2.85`, `spot_angle = 37°`; UV 365nm mor mod `light_energy = 2.3`, `spot_angle = 29°` (banyo aynasındaki `"104.7 / 03:14"` ve şamdandaki `"KS-78"` yalnızca UV konisinde parlamalı).
- `FilmPostRect` (`shaders/film_post.gdshader`): `grain_strength = 0.028`, `vignette_strength = 0.42` — 1080p/1440p ekranda temiz ve sinematik kaldığını kontrol edin.

---

## 7. 20 Dakikalık Gerçek İnsan Korku & Tempo Test Protokolü

- [ ] **Ana Menü:** EN ↔ TR canlı dil değişimi, Ayarlar (FOV, hassasiyet, ses), Kontroller.
- [ ] **Giriş Holü:** Sigorta atık başlangıç, UV fener (`U`) ile eşikteki yarılmış tuz çizgisini (`clue_salt_line`) ortaya çıkar, sigortayı (`E`) açıp sıcak 2700K tungsten ışıkları gör.
- [ ] **Raycast Audio Occlusion Testi:** Banyo kapısı kapalıyken banyo musluk damlaması/fısıltısının `Occluded` (900 Hz boğuk) olduğunu, kapıyı `E` ile açınca anında `Room_Bath` yüksek yankılı net sese döndüğünü kulaklıkla doğrula.
- [ ] **Çalışma Odası:** Polis dosyasını oku, komodin çekmecesini (`E`) açıp Kemal Demir'in `KS-78` faturasını bul, 104.7 MHz telsiz kaydını oynatıp zaman senkronlu altyazıları izle, Mert'in günlüğünü 3D incele (fare ile 360° döndür).
- [ ] **Yatak Odası & Banyo:** `3` EMF Ölçer ile yatak altındaki `brass_candleholders` (KS-78) yakınında (<1.5 m) 5. kırmızı LED'in yandığını doğrula; `2` Fotoğraf Makinesi ile banyo aynası ve şamdandan flaşlı fotoğraf çekip `PhotoOnly` (Katman 2) gölge silüetlerinin `user://photos/` PNG'lerine düştüğünü ve Kanıt Panosunda göründüğünü doğrula.
- [ ] **Gerilim Yönetmeni & Surge Testi:** Karanlıkta kalarak gerilimin `BUILD_UP` → `SUSTAIN_PEAK` (Surge) patlamasını tetikle; sigortanın attığını, açık panonun kapandığını ve `F` ile feneri kapatıp 4 sn hareketsiz kalınca `RELAX` (20–35 sn sessiz nefes boşluğu) fazına geçildiğini test et. İkinci bir Surge'de fener açık koşup kanıt kaybetmeden hole döndüğünü doğrula.
- [ ] **2D Kanıt Panosu (`Tab`) & Final Raporu:** Kartları sürükle, kırmızı ip bağla, Polis Dosyalarını incele, önce yanlış şüpheli (Selin Aksoy) ile rapor gönderip çelişki ipucunu gör, sonra doğru sonuç + ≥2 destekleyici kanıtla **S-Rank** kapanış ekranına ulaş.
- [ ] **Kayıt / Devam Et:** `Esc` → İlerlemeyi Kaydet → Ana Menü → Soruşturmaya Devam Et akışını doğrula.

---

## 8. Son Paketleme (Windows / Linux Export)

1. Godot Editor → **Editor → Manage Export Templates** üzerinden `4.6.2-stable` export şablonlarını kurun.
2. **Project → Export** menüsünden:
   - **Windows Desktop (x86_64):** `exports/win64/ColdSignal_Case4B.exe` (PCK gömülü veya yan yana, `data/cases/*.json` ve `data/i18n/*.json` export filtresine `*.json` ekleyin!).
   - **Linux (x86_64):** `exports/linux/ColdSignal_Case4B.x86_64`.
3. `CREDITS.md` ve `assets/fonts/OFL-LICENSE.txt` dosyalarını dağıtım klasörüne dahil edin.

---

## 9. Gelecek Co-op Hazırlık Notu

`scripts/core/case_state.gd` içindeki tüm oyun eylemleri deterministik `apply_action(action: Dictionary)` ve `serialize()`/`deserialize()` üzerinden geçtiği için Faz 3'te `MultiplayerAPI` / RPC eklendiğinde yalnızca `GameSession.dispatch()` çağrısının host üzerinden yayınlanması yeterlidir.
