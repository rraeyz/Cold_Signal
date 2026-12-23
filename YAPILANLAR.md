# Cold Signal — YAPILANLAR (Faz 1 Bulut İnşası Tam Envanteri)

> **Motor:** Godot `4.6.2-stable` (Standard, GDScript, `Forward+` + `OpenGL3` fallback, Jolt Physics)  
> **Durum:** Faz 1 (Bulut / Otonom İnşa, M0–M25) **%100 Tamamlandı, Doğrulandı ve GitHub CI Yeşil**

---

## Genel Sayısal Özet

| Kalem | Doğrulanmış Değer |
|---|---|
| GDScript Modülü (`scripts/`) | **70** modül |
| Toplam GDScript Kodu (`scripts/` + `tests/`) | **19.117** satır |
| Özel Atmosfer Shader'ı (`shaders/`) | **6** shader |
| Sahne Dosyası (`scenes/`) | **7** sahne |
| Otomasyon & QA Aracı (`tools/`) | **16** araç / defter |
| Oynanabilir 3D Harita & Vaka | **5** tam vaka (toplam **33** oda + 4. Kat Sahanlığı) |
| CC0 3D Model (`AssetSlot`, Poly Haven 1K `.gltf`) | **89 / 89** (%100 gerçek model, 0 kutu mobilya) |
| CC0 PBR Doku / HDRI / AmbientCG Decal | **14** PBR doku, **5** gece HDRI, **9** nem/sızıntı decal |
| Yerelleştirme (TR + EN) | **621 / 621** anahtar (%100 birebir eşleşme) |
| Otomatik Headless Test Paketi | **389 / 389 PASS** (`0` FAIL, `0` `SCRIPT ERROR`) |
| GDScript Statik Lint & Soft-Lock Analizi | **0** hata, **0** uyarı, **5/5** harita **0 soft-lock** |
| Toplam Commit | **33+** temiz commit (`İdris Avlar <rraeyz@hotmail.com>`) |

---

## 1. Saf Oyun Çekirdeği & Co-op'a Hazır Mimari (`scripts/core/`)

- [x] **`case_data.gd`:** JSON vaka verisi yükleme, katı şema doğrulama, oda/kanıt/şüpheli/soru erişimi.
- [x] **`case_state.gd`:** Tek doğruluk kaynağı (`apply_action` üzerinden deterministik durum makinesi; `serialize()` / `deserialize()` birebir kayıt-yükleme ve Co-op senkron uyumlu).
- [x] **`deduction_engine.gd`:** 3 final sorusu + destekleyici kanıt doğrulaması, S / A / B derecelendirme, kısmi kilitleme ve çelişki ipuçları.
- [x] **`tension_director.gd`:** Valve AI Director tarzı 4 fazlı ritim döngüsü (`BUILD_UP` → `SUSTAIN_PEAK` → `PEAK_FADE` → `RELAX`), 0–100 gerilim skoru, sigorta atması ve Surge karşı hamlesi (`F` fener kapatıp 4 sn hareketsiz kalma veya non-lethal bayılma).
- [x] **`psych_director.gd`:** 8 psikolojik korku mikro-olayı ve deterministik oda gaslighting olayları.
- [x] **`cold_case_engine.gd`:** 16 odalı Karasu Kompleksi için özgün prosedürel suç/soruşturma motoru (6 suç türü, 4 şüpheli, alibi matrisi, Adli Arama Emri kilitleme + 45 sn Kanıt Muhafaza & Tahliye döngüsü).
- [x] **`bureau_progression.gd`:** Vaka tamamlama ödülleri ve 4 saha ekipmanı için Tier 1 → Tier 3 geliştirme sistemi.
- [x] **`mutator_rules.gd`:** 3 zorluk seviyesi (`Dedektif`, `Standart`, `Kâbus`) + 5 özel Büro mutatörü ve puan çarpanı.
- [x] **`achievements_service.gd`:** 12 tam yerelleştirilmiş başarım (`ach_first_clue` ... `ach_speedrun_10m`).
- [x] **`dispatch_hint_service.gd`:** Yayıncı ve oyuncu dostu, spoiler vermeyen **`[H]` Merkez Telsiz İpucu** motoru.
- [x] **`save_manager.gd`:** Atomik kayıt sistemi (`.tmp` / `.bak` koruması, otomatik kayıt, 3 manuel kayıt slotu + profil/derece saklama).
- [x] **`i18n.gd`:** Çalışma anında anlık TR ↔ EN dil geçişi (`621/621` anahtar).
- [x] **`graphics_manager.gd`:** `Low / Medium / High / Ultra` kalite önayarları, gölge bütçesi kontrolü, Gama ve atmosfer profilleri.
- [x] **`dossier_exporter.gd` & `error_report_manager.gd`:** Vaka dosyasını HTML / Markdown dışa aktarma ve hata raporlama.

---

## 2. Oynanabilir 5 Adet 3D Harita & Fotorealizm Altyapısı (`scripts/world/`)

- [x] **Vaka 00 — Büro Eğitim Sahası (`bureau_training.gd`):** 2 odalı (Eğitim Alanı + Karanlık Oda) öğretici sahne, 5 kalibrasyon kanıtı, çelik tavan kirişleri, canlı ayna (`LiveMirror`) ve yoğun adli ekipman dekorasyonu.
- [x] **Vaka 01 — Daire 4B — Saat 03:14 (`apartment_4b.gd`):**
  - **4. Kat Apartman Sahanlığı (Dış Başlangıç):** Beton sahanlık, merdiven korkuluğu, yağmurlu koridor penceresi, yangın alarmı/tüpü, elektrik panosu, `KARASU APT. — 4. KAT` rehber panosu, kapı paspası, cereyanla sallanan sarı **`POLICE LINE — DO NOT CROSS — 4B`** şeridi ve pirinç **`4B`** plakalı menteşeli giriş kapısı (`door_entry_4b`).
  - **5 Yoğun Dekorasyonlu İç Oda (`111` CC0 AssetSlot):** Giriş Holü (etkileşimli sigorta kutusu + tuz çizgisi), Salon (avize, sallanan sandalye, kanepe/kırlentler, dolu kitaplık, CRT TV statik, duvar saati), Çalışma Odası (telsiz `104.7 MHz`, kilitli çekmece, günlük, notlar, büyüteç), Yatak Odası (tavan kirişleri, perdeler, Gotik yatak, gaz lambası, yatak altı `KS-78` şamdanı) ve Banyo (**Gerçek Zamanlı Canlı Ayna `LiveMirror`**, medikal kutu, borular, `Room_Bath` yankı bölgesi).
  - Tüm kapıların iki yüzünde pirinç kapı kolu & kilit plakası, süpürgelik, kapı pervazı, ahşap tavan kirişleri, duvar çıtaları (`wainscoting`) ve perdeler.
- [x] **Vaka 02 — Karasu Sanatoryumu Koğuş 4 (`karasu_ward4.gd`):** 5 odalı 1978 sanatoryum koğuşu, 10 kanıt, canlı ayna, beton tavan kirişleri, tekerlekli sandalye, mikroskop, arşiv rafları ve CRT CCTV statiği.
- [x] **Vaka 03 — Karasu Röle İstasyonu 09 (`karasu_relay.gd`):** 5 odalı endüstriyel telsiz/jeneratör tesisi, 10 kanıt, çelik tavan makasları, jeneratörler, kablolar, 8mm projektör ve 3 vakalık Meta-Pano Gerçek Son bağlantısı.
- [x] **Karasu Kompleksi Operasyonu (`karasu_complex.gd`):** **16 bağlantılı odalı** devasa harita (Güvenlik Komuta Merkezi + Daire 4B Kanadı + 1978 Sanatoryum Kanadı + Bodrum Jeneratör/Röle), 3 kanat sigortası, 12 adli kanıt, canlı ayna, tüm 4 kanatta çelik kirişler ve yoğun set dekorasyonu.
- [x] **Fotorealizm & Görsel Efekt Altyapısı:**
  - `asset_slot.gd` (PackedScene önbellekli `.gltf` yükleyici + gerçek AABB kalibrasyonu `data/asset_calibration.json` + offline kılavuz kutu fallback).
  - `pbr_material_loader.gd` (`Diffuse`, `nor_gl`, `arm` ORM dokuları ve AmbientCG `Leaking*` Decal yükleyici).
  - `live_mirror.gd` + `shaders/mirror_fog.gdshader`: Mesafe kırpmalı (`6.5 m`), sıfır sonsuz döngülü (Katman 5 izolasyonu) gerçek zamanlı düzlemsel ayna yansıması + gerilimde VHS bozulması ve buğu silüeti.
  - `world_animator.gd`: Gerilime duyarlı kendi kendine sallanan sandalye, sallanan avize/lambalar, cereyanlı perdeler & polis şeridi, 03:14 saat sarsıntısı ve sıralı kıvılcımlı sigorta açılışı.
  - `storm_lightning.gd`: Gölge bütçesini aşmadan (`shadow_enabled=false`) çift parlamalı soğuk mavi şimşek + mesafe gecikmeli gök gürültüsü.
  - `atmosphere_fx.gd`: Soğuk nokta nefes/partikül ve UV ayak izi rotaları.
  - `dynamic_shadow_manager.gd` & `world_opt_helper.gd`: Tüm haritalarda aktif gölge ışığını `<= 4` sınırında tutma ve `BoxOccluder3D` optimizasyonu.
  - **6 Özel Shader:** `rain_window.gdshader`, `uv_reveal.gdshader`, `film_post.gdshader`, `mirror_fog.gdshader`, `crt_static.gdshader`, `photo_enhance.gdshader`.
  - Her odada box-projected `ReflectionProbe`, `Ambient Specular Occlusion`, unbaked `LightmapGI` / `VoxelGI` iskeletleri ve `default_bus_layout.tres` oda akustiği + `occluded_audio.gd` Raycast 3D ses engelleme.

---

## 3. Birinci Şahıs Karakter, Araçlar & 4 Kişilik Co-op (`scripts/player/`, `scripts/net/`)

- [x] **`fps_controller.gd`:**
  - Fiziksel çarpışma kapsülü küçülen eğilme (`C`/`Ctrl`, `1.72 m → 1.08 m`) + tavan çarpma koruma raycast'i.
  - 8-figürlü (`Lissajous`) yürüyüş/koşu/eğilme kafa sallantısı + adım dibine tam senkronize yüzey algılamalı ayak sesleri (ahşap/halı/fayans/beton/metal).
  - Yumuşak hızlanma/yavaşlama ataleti, iniş kamera çökmesi, koşarken FOV açılması (`+4.5°`), sağ tık odak yakınlaştırma (`48°`), yana yürürken kamera yatışı, gerilim/EMF-5 mikro titremesi ve dokunsal araç geçiş hareketi.
  - **Sol El (Daima Aktif):** Normal ↔ 365nm UV Mor El Feneri (`F`/`U`), filament ısınma, akıcı sway ve `uv_reveal` shader entegrasyonu.
  - **Sağ El (`1`/`2`/`3` veya fare tekeri):** `1` İncele (`E` etkileşim, `Shift+E` sessiz kapı aralama, 3D obje döndürerek inceleme), `2` SLR Kamera (`SubViewport` gerçek PNG kaydı `user://photos/`, `PhotoOnly` katmanı silüet yakalama + Polaroid belirme), `3` 5-LED EMF Ölçer (renk körü Okabe-Ito paleti destekli).
- [x] **`forensic_tools.gd`:** Kızılötesi Termometre (`V`), Kanıt İşaretleyici (`G`) ve EVP Kayıt Cihazı (`R`).
- [x] **`coop_net.gd` & `remote_agent_avatar.gd`:** Sunucu masrafsız **1–4 Kişilik Listen-Server Co-op** (ENet UDP `40314`, LAN otomatik keşif UDP `40315`, 4 uzman rol, uzak oyuncu avatarları, `Q`/`F1–F4` 3D taktiksel ping'ler, SHA-256 deterministik durum senkronu — canlı 4-peer ENet testi geçti).

---

## 4. Dedektiflik Arayüzleri & AAA Menüler (`scripts/ui/`)

- [x] **AAA Başlangıç Ekranı (`main_menu.gd` + `menu_diorama.gd`):** Tam ekran canlı 3D yağmurlu dedektif masası dioraması, sol şerit kenarlıksız korku tipografisi (`COLD SIGNAL // 104.7 MHz // 03:14`), soldan sağa yumuşak karanlık geçiş, kayar 5-vaka dosyası çekmecesi ve 4 Kişilik Co-op Lobisi (`coop_lobby_overlay.gd`).
- [x] **5 Sekmeli 2D Kanıt Panosu (`evidence_board.gd`):** Sürüklenebilir kanıt + gerçek PNG fotoğraf + yapışkan not kartları, kırmızı ip çizimi, Otomatik Dizilim, Polis Dosyaları, Final Raporu, Saha Günlüğü, **Olay Zaman Çizelgesi (`Timeline`) doğrulama**, ve **4 Modlu Karanlık Oda Fotoğraf Büyüteci** (Normal / Yüksek Kontrast / Negatif / UV Artırma).
- [x] **Şüpheli Sorgu Hattı (`[I]` — `interrogation_overlay.gd`):** Kemal Demir ve Selin Aksoy ifadelerini satır satır inceleyip elindeki somut kanıtla yalan/çelişki yakalama ve gizli itiraf alma.
- [x] **Sıcak Noktalı Belge İnceleyici (`document_reader_overlay.gd`):** Eskitilmiş dosya kâğıdı görünümünde fatura, ihtar, kupür, polis dosyası ve günlük üstündeki `KS-78`, `03:14`, `104.7 MHz` gibi kritik noktaları tıklayıp doğrulama.
- [x] **Özel Etkileşim Ekranları:** Analog `104.7 MHz` Radyo Ayarlayıcı (`radio_tuner_overlay.gd`), 4 Devreli Sigorta Paneli (`breaker_panel_overlay.gd`), Şifreli Kasa (`keypad_overlay.gd`), 3D Obje İnceleme (`inspect_3d_overlay.gd`), Canlı Bina Krokisi Haritası (`[M]` — `blueprint_map_overlay.gd`), Saha Defteri (`[J]` — `field_notebook_overlay.gd`), 16 Odalı Komuta Güvenlik Monitörü (`[K]` — `command_hub_monitor.gd`).
- [x] **Erişilebilirlik & UX:** İlk Açılış 5 Adımlı Gama Kalibrasyon Sihirbazı (`first_run_wizard.gd`), 4 Sekmeli Ayarlar (`settings_panel.gd`: Ekran/Gama, 5-Bus Ses, Tuş Atama + Gamepad, Zorluk/Mutatörler), Yönlü Altyazı (`closed_captions_overlay.gd`), Akıllı HUD (`hud.gd`: Daire 4B'de donuk/takılan `03:14` anomalisi, diğer haritalarda canlı kronometre + soğuk nokta uyarısı), Geliştirici Konsolu (`[F9]` — `dev_console_overlay.gd`), Yükleme Ekranı, Duraklat Menüsü, Vaka Kapanış Ekranı ve Emeği Geçenler (`credits_screen.gd`).

---

## 5. Araçlar, Testler, CI/CD & Colab GPU (`tools/`, `tests/`, `.github/`)

- [x] `tools/fetch_assets.py` (Poly Haven + AmbientCG CC0 indirici + otomatik `CREDITS.md` üretici) & `tools/fetch_audio.py` (CC0 ses indirici).
- [x] `tools/calibrate_assets.py` (`data/asset_calibration.json` gerçek glTF AABB ölçümü).
- [x] `tools/verify_project.py`, `tools/lint_gdscript.py`, `tools/analyze_cases.py`, `tools/benchmark_scenes.gd`, `tools/prepare_bake_scenes.gd`, `tools/export_vo_scripts.py`.
- [x] `tools/Cold_Signal_Colab_GPU.ipynb`: Google Colab GPU kredileriyle tek tıkla 1080p Forward+ render & doğrulama defteri.
- [x] `tests/run_tests.gd`: **389/389 PASS** (saf çekirdek, 5 harita Jolt fizik/sıkışma/gölge testi, E2E tam vaka, 4-peer ENet Co-op, canlı ayna, animasyonlar, sorgu hattı, belge sıcak noktaları, zaman çizelgesi, şimşek, ipuçları).
- [x] `.github/workflows/ci.yml` (her push'ta yeşil doğrulama) & `.github/workflows/release.yml` + `export_presets.cfg` (`v*` etiketinde otomatik Windows `.exe` + Linux `.zip` derleme ve GitHub Release).
- [x] `LOCAL_HANDOFF.md`, `docs/AUDIT_REPORT.md`, `docs/BENCHMARK_REPORT.md`, `docs/MODDING_GUIDE.md`, `docs/STORE_PAGE_TR_EN.md`, `docs/VO_SCRIPT_TR_EN.md`.
