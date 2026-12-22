# Cold Signal — Case 01 (4B) & Bonus Case 02 (Karasu Ward 4) | Faz 2 Yerel Devir Rehberi (RTX 4050)

Bu rehber, **Faz 1 (Bulut — %100 otonom inşa, M0–M11)** tamamlandıktan sonra **yerel RTX 4050 bilgisayarınızda** yapacağınız en hızlı ve eksiksiz **Faz 2** adımlarını içerir.

Faz 1 sonunda depoda yalnızca **Pilot Vaka 1 ("Daire 4B — Saat 03:14")** değil, aynı zamanda onun hikâyesini 1978'e bağlayan **Bonus Vaka 2 ("Karasu 4. Koğuş — 1978 Yankısı")**, etkileşimli **Analog 104.7 MHz FM Telsiz Ayarlayıcısı**, **Adli Kontrastlı Fotoğraf İnceleyici (Lightbox)**, **Yapışkan Notlar & Saha Günlüğü**, **Soğuk Nokta Termometresi + Frost Efekti**, **6 fotorealistik shader**, **Co-op SHA-256 senkron çekirdeği** ve **hazır Windows/Linux export şablonları** tamamen test edilmiş hâlde hazır.

---

## 1. Tek Tık Hızlı Kurulum (Windows / Linux)

Ön koşullar: **Godot 4.6.2-stable (Standard, Forward+)**, **Python 3.10+**, **Git**.

```bash
git clone https://github.com/rraeyz/Cold_Signal.git
cd Cold_Signal
```

### Windows (RTX 4050 PC — Tek Komut):
```bat
tools\run_local_setup.bat
```

### Linux / macOS (Tek Komut):
```bash
./tools/run_local_setup.sh
```

Bu script sırayla şunları otomatik yapar:
1. `python3 tools/fetch_assets.py --all` → Tüm **32 Poly Haven 1K `.gltf`/`.fbx` model**, **10 PBR doku**, **2 Gece HDRI**, **5 AmbientCG nem/sızıntı Decal** paketini gitignored `assets/` klasörüne indirir ve `CREDITS.md`'yi günceller.
2. `python3 tools/fetch_audio.py` → İndirilen Kenney CC0 ses arşivlerini otomatik yerleştirir ve eksik sesleri raporlar.
3. `python3 tools/verify_project.py` → Tüm JSON şemalarını, 250+ EN/TR anahtar eşitliğini ve kırmızı çizgi kurallarını doğrular.
4. `godot --headless --path . --import --quit` → Tüm 3D modelleri ve PBR dokuları içe aktarır.
5. `godot --headless --path . --script res://tests/run_tests.gd` → Her iki vakanın tüm E2E testlerini (154+ test, 0 hata) çalıştırır.

---

## 2. Gerçek CC0 Ses Kurulumu (Sıfır Sentez)

### 2.1. Kenney CC0 Paketleri (Ücretsiz, 1 Dakika)
1. Aşağıdaki iki CC0 paketi tarayıcınızdan `Downloads` klasörüne indirin:
   - **Interface Sounds:** https://kenney.nl/assets/interface-sounds
   - **Impact Sounds:** https://kenney.nl/assets/impact-sounds
2. Otomatik yerleştirme komutunu çalıştırın:
   ```bash
   python3 tools/fetch_audio.py --from-dir ~/Downloads
   ```

### 2.2. Ortam & Korku Sesleri (Önerilen Ücretsiz Kaynaklar)
- **Sonniss GDC Game Audio Bundles (Ücretsiz Royalty-Free):** https://sonniss.com/gameaudiogdc
- **Freesound CC0 Filtreli Arama:** https://freesound.org/search/?f=license:%22Creative+Commons+0%22

Aşağıdaki `.ogg` dosyalarını ilgili yollara yerleştirin (eksik dosya olursa oyun hata vermeden güvenli sessiz fallback ile çalışır):

| Audio ID | Hedef Dosya Yolu | Bus | İçerik |
| --- | --- | --- | --- |
| `amb_rain_window` | `assets/audio/ambience/rain_on_window.ogg` | `Ambience` | Gece pencereye vuran yağmur (loop) |
| `amb_room_tone` | `assets/audio/ambience/apartment_room_tone.ogg` | `Ambience` | Karanlık oda alt uğultusu (loop) |
| `sfx_radio_1047` | `assets/audio/sfx/radio_static_1047.ogg` | `Room_Dry` | 104.7 MHz AM radyo paraziti (9 sn) |
| `sfx_tv_static` | `assets/audio/sfx/tv_static_burst.ogg` | `Room_Dry` | CRT TV 4 sn statik patlaması |
| `sfx_wood_creak` | `assets/audio/sfx/floorboard_creak.ogg` | `Room_Dry` | Eski parke/ahşap gıcırtısı |
| `sfx_bath_whisper` | `assets/audio/sfx/bathroom_whisper.ogg` | `Room_Bath` | Uzak tedirgin edici fısıltı |
| `sfx_bath_drip` | `assets/audio/sfx/bathroom_drip.ogg` | `Room_Bath` | Banyo/Hidroterapi su damlaması (loop) |
| `sfx_door_open` | `assets/audio/sfx/door_creak_open.ogg` | `Room_Dry` | Ahşap kapı menteşe gıcırtısı |
| `sfx_surge_hum` | `assets/audio/sfx/surge_sub_hum.ogg` | `Ambience` | Elektrik/trafo Surge uğultusu |
| `sfx_camera_shutter` | `assets/audio/sfx/camera_shutter_flash.ogg` | `UI` | SLR deklanşör + flaş şarj sesi |
| `sfx_emf_beep` | `assets/audio/sfx/emf_meter_tick.ogg` | `UI` | EMF dedektörü elektronik bip |
| `vo_radio_1047_en` _(opsiyonel)_ | `assets/audio/vo/en/radio_1047.ogg` | `Room_Dry` | İngilizce telsiz seslendirmesi |
| `vo_radio_1047_tr` _(opsiyonel)_ | `assets/audio/vo/tr/radio_1047.ogg` | `Room_Dry` | Türkçe telsiz seslendirmesi |

---

## 3. RTX 4050 Üzerinde Işık Pişirme (`LightmapGI` + `VoxelGI`)

Her iki bölümde de (`scenes/world/apartment_4b.tscn` ve `scenes/world/karasu_ward4.tscn`) doğru sınırlandırılmış `VoxelGI_Phase2Bake`, `LightmapGI_Phase2Bake` ve oda başına 1'er box-projected `ReflectionProbe` (toplam 5+5=10 probe) hazırdır:

1. Projeyi **Godot 4.6.2 Editor** ile açın ve `F5` ile çalıştırıp tüm Poly Haven modellerinin ölçek/rotasyonlarını gözle doğrulayın.
2. Sahneyi bake etmek için ilgili sahneyi (`Apartment4B` ve `KarasuWard4`) düzenleyip:
   - **`VoxelGI_Phase2Bake`** → **Bake VoxelGI** (`Subdiv: 128`)
   - **`LightmapGI_Phase2Bake`** → **Bake Lightmaps** (`Quality: High`, `Bounces: 3`, `Interior: On`)
   - `Project Settings → Rendering → Reflections → Specular Occlusion → Enabled = true` (projede önceden sabitlenmiştir).
3. **Gölge Bütçesi:** Her iki sahnede de dünya gölge ışığı ≤ 3 (+ 1 oyuncu el feneri = maksimum 4 aktif gölge ışığı).

---

## 4. Volumetric Fog, Karanlık ve Shader İnce Ayarı

Gerçek monitörde (`F5`) aşağıdaki değerleri gözle kontrol edip zevkinize göre ince ayarlayın:
- **Volumetric Fog:** Vaka 1 `density = 0.018`, Vaka 2 `density = 0.021`, `anisotropy = 0.7`.
- **AgX Tonemap:** `exposure = 1.05` (Vaka 1) / `1.02` (Vaka 2).
- **6 Aktif Shader:** `rain_window.gdshader` (yağmurlu cam), `uv_reveal.gdshader` (TR/EN dinamik UV yazıları), `mirror_fog.gdshader` (buğulu kararmış ayna), `crt_static.gdshader` (CRT karlı TV), `film_post.gdshader` (grain + vignette + gerilim CA + soğuk nokta frost + kamera vizörü), `photo_enhance.gdshader` (fotoğraf lightbox adli kontrast filtresi).

---

## 5. 25 Dakikalık Canlı Korku & Tempo Test Listesi

- [ ] **Ana Menü & Çoklu Vaka Seçimi:** EN ↔ TR canlı geçiş, Vaka 01 / Vaka 02 seçimi, Best Rank rozeti, Ayarlar & Kontroller.
- [ ] **Vaka 01 (Daire 4B — 03:14):**
  - [ ] Giriş holünde sigortayı aç (`E`), UV (`U`) ile tuz çizgisini tara, kira ihtarını anında oku.
  - [ ] Banyo kapısı kapalı/açıkken Raycast Audio Occlusion geçişini (`Occluded` ↔ `Room_Bath`) kulaklıkla doğrula.
  - [ ] Çalışma odasında Analog FM Telsiz Ayarlayıcısında `91.4 / 98.2 / 101.9` hayalet frekanslarını tarayıp `104.7 MHz`'e kilitle, 9 sn altyazıyı izle; komodin çekmecesini açıp `KS-78` faturasını al.
  - [ ] Yatak altında EMF (`3`) Seviye 5 + `-2°C` soğuk nokta buzlanmasını gör, Kamera (`2`) ile banyo aynası ve şamdanın `PhotoOnly` silüetlerini çek, Kanıt Panosunda (`Tab`) fotoğrafa çift tıklayıp **Adli Kontrast Filtresini** dene.
  - [ ] Yapışkan not ekle, kırmızı ip bağla, Büro Saha İpucunu test et, Surge'de `F` kapatıp 4 sn bekle.
  - [ ] Yanlış şüpheli reddini gör, sonra doğru raporla **S-Rank** kapat.
- [ ] **Bonus Vaka 02 (Karasu 4. Koğuş — 1978 Yankısı):**
  - [ ] Ana Menüden Vaka 02'yi seç, 5 sanatoryum odasını tara, Hidroterapi Odası `-3°C` yanık nişinde EMF 5 + UV mühür + fotoğraf silüetini yakala ve **S-Rank** ile kapatıp Ana Menüde her iki vakanın Best Rank rozetini doğrula.

---

## 6. Tek Tık Windows & Linux Export (`export_presets.cfg` Hazır!)

1. Godot Editor → **Editor → Manage Export Templates** üzerinden `4.6.2-stable` şablonlarını indirin.
2. **Project → Export** penceresinde önceden tanımlı **Windows Desktop** (`exports/win64/ColdSignal.exe`) veya **Linux** (`exports/linux/ColdSignal.x86_64`) preset'ini seçip **Export Project** tıklayın (`*.json`, `*.md`, `*.txt` otomatik dahildir).

---

## 7. Faz 3 Co-op Genişleme Notu

[`scripts/core/coop_sync.gd`](scripts/core/coop_sync.gd) (`CoopSyncBridge`) deterministik SHA-256 durum doğrulaması, sıralı aksiyon replikasyonu ve otomatik snapshot kurtarmayla test edilmiş hâlde hazırdır; `ENetMultiplayerPeer` + `@rpc` bağlantısı doğrudan `GameSession.dispatch()` üzerine oturtulabilir.
