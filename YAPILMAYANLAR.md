# Cold Signal — YAPILMAYANLAR & Faz 2 Yapılacaklar Listesi

Bu dosya, bulut ortamında (GPU'suz / dış ses kısıtlı sandbox) **henüz yapılmayan** veya proje kuralları gereği **bilerek Faz 2'ye (yerel RTX 4050 PC) ya da V2.0'a bırakılan** her şeyi eksiksiz ve şeffaf biçimde listeler.

---

## A. Faz 2 — Yerel RTX 4050 Bilgisayarında Yapılması Gerekenler (Zorunlu)

Bulutta GPU bulunmadığı ve büyük binary dosyalar `.gitignore` içinde tutulduğu için aşağıdaki 5 adımın yerel bilgisayarında (veya kısmen Colab GPU defteriyle) yapılması gerekir (ayrıntılı komutlar `LOCAL_HANDOFF.md` içindedir):

- [ ] **1. CC0 3D Modellerin, PBR Dokuların, HDRI ve Decal'lerin Yerel PC'ye İndirilmesi:**
  - `assets/models/`, `assets/textures/`, `assets/hdri/` Git deposunu şişirmemek için `.gitignore`'dadır.
  - Yerelde `python3 tools/fetch_assets.py` çalıştırılarak **89 Poly Haven modeli + 14 PBR doku + 5 HDRI + 9 AmbientCG decal** tek komutta indirilecek ve `godot --headless --path . --import --quit` ile içe aktarılacak.
- [ ] **2. Gerçek CC0 Ses Dosyalarının İndirilmesi (`assets/audio/` şu an `0 / 34`):**
  - Kurallar gereği Python/NumPy ile yapay ses sentezlenmedi ve bulut sandbox'ında Freesound/dış ses host'ları kısıtlı olduğu için `assets/audio/` boştur (oyun sessiz güvenli fallback ile hatasız çalışır).
  - Yerelde `python3 tools/fetch_audio.py` çalıştırılacak; eksik kalan korku/ortam efektleri (yağmur, şimşek, kapı gıcırtısı, ayak sesleri, sigorta şalteri, radyo paraziti, banyo fısıltısı) **Sonniss GDC ücretsiz ses arşivi** veya **Freesound CC0** ile `data/audio_manifest.json` yollarına yerleştirilecek.
  - İsteğe bağlı Türkçe/İngilizce radyo seslendirmesi için `assets/audio/vo/{tr,en}/radio_1047.ogg` kayıtları (`docs/VO_SCRIPT_TR_EN.md` metinlerinden okunarak) eklenebilir.
- [ ] **3. RTX 4050 `Forward+` Işık Pişirme (`LightmapGI` + `VoxelGI`) & Karanlık/Sis Göz Ayarı:**
  - Bulutta yazılım render ile ışık pişirme yapılmadı; tüm 5 haritada hazır `LightmapGI_Skeleton` ve `VoxelGI_Skeleton` düğümleri bekliyor.
  - Godot 4.6.2 editöründe 5 sahne açılıp RTX 4050 OIDN denoiser ile **`LightmapGI`** ve **`VoxelGI`** pişirilecek; **`Volumetric Fog`** (`density = 0.018`, `anisotropy = 0.7`), soğuk pencere ay ışığı (`#7fb3ff`) vs sıcak tungsten (`#ffbe76`) ve fener karanlık dengesi canlı ekranda gözle ayarlanacak.
  - *(İsteğe bağlı ön adım: `tools/Cold_Signal_Colab_GPU.ipynb` defteri Google Colab T4/L4 GPU'da çalıştırılarak 1080p Forward+ önizleme görüntüleri Drive'a alınabilir.)*
- [ ] **4. Gerçek İnsan Canlı Oynanış, Tempo & 4 Kişilik Co-op Ağ Testi:**
  - Tüm sistemler 389 otomatik testten geçti, ancak gerçek insan gözüyle 20–30 dakikalık korku temposu, 4. Kat Sahanlığı → Daire 4B akışı, canlı ayna FPS etkisi, ses engelleme (audio occlusion) dengesi ve Radmin VPN / ZeroTier / LAN üzerinden 2–4 oyuncuyla gerçek canlı Co-op oturumu yerelde test edilecek.
- [ ] **5. Son Paketleme & Dağıtım (`Windows .exe` / `Linux`):**
  - Godot 4.6.2 Export Templates kurulup `export_presets.cfg` ile yerel export alınacak veya `git tag v1.0.0 && git push --tags` atılarak `.github/workflows/release.yml` üzerinden otomatik Windows `.exe` + Linux `.zip` GitHub Release paketi üretilecek.

---

## B. Proje Kırmızı Çizgileri Gereği Bilerek Yapılmayanlar (Faz 1 Kapsam Dışı)

- [x] **3D Canlı İnsan Yüzü / 3D Karakter Modelleri:** Yasak kuralı gereği eklenmedi; şüpheliler 2D polis dosyalarında ve Telsiz Sorgu Hattı'nda (`[I]`) yer alıyor.
- [x] **3D El / Kol Viewmodel'i:** Yasak kuralı gereği eklenmedi; araçlar temiz 2D HUD + kameradan çıkan akıcı sway'li `SpotLight3D` / vizör ile sunuluyor.
- [x] **Kovalayan Canavar Yapay Zekâsı (Chasing Monster AI):** Kural gereği eklenmedi; oyun kovalama yerine psikolojik korku, gerilim dalgaları (`Surge`), dedektiflik çıkarımı ve adli araştırmaya odaklanıyor.
- [x] **Python/NumPy Sentetik Ses Üretimi:** Kural gereği hiç kullanılmadı; yalnızca gerçek CC0 ses altyapısı kuruldu.
- [x] **Bulutta CPU ile Sahte GI Pişirme:** Kural gereği yapılmadı; gerçek GPU bake Faz 2'ye bırakıldı.

---

## C. İleride Steam / V2.0 İçin Eklenebilecek İsteğe Bağlı Geliştirmeler

Aşağıdakiler oyunun çalışması veya Faz 1'in tamamlanması için gerekli değildir; oyun çıktıktan sonra büyütmek istersen sıradaki en değerli özelliklerdir:

- [ ] **Gerçek Oyuncu Seslendirmesi (Voice Acting — TR & EN):** Şüpheli sorgu hatları (`Kemal Demir`, `Selin Aksoy`), açılış telsiz brifingi ve `104.7 MHz` kaset kayıtları için profesyonel veya gönüllü seslendirme (metinler `docs/VO_SCRIPT_TR_EN.md` içinde hazır).
- [ ] **Diğer 3 Vaka İçin Ek Sorgu & Belge Sıcak Noktaları:** Şu an `data/interrogations.json` Pilot Vaka 1 (Daire 4B) için tam dolu; aynı şema kullanılarak Vaka 2 (Karasu Koğuş 4), Vaka 3 (Röle 09) ve 16 Odalı Kompleks için ek şüpheli sorguları ve eskitilmiş belgeler eklenebilir.
- [ ] **Steamworks SDK Entegrasyonu (GodotSteam):** IP/Radmin VPN yerine doğrudan Steam Arkadaş Listesi üzerinden 1 tıkla Co-op davet + Steam Başarımları + Steam Cloud kayıt senkronu.
- [ ] **Çok Katlı Apartman / Dış Sokak Girişi:** Şu an 4. Kat Sahanlığı'nda başlayan Daire 4B girişi, istenirse apartman merdiveninden 1. kattan 4. kata yürüyerek çıkılan tam çok katlı bina + yağmurlu sokak polis arabası açılışına genişletilebilir.
- [ ] **Özel 3D Sesli Sohbet (Proximity Voice Chat):** 4 kişilik Co-op modunda oyuncuların odalar ve duvarlar arkasından birbirini 3D mesafeli/boğuk duyması (`AudioEffectCapture` + Opus paketleme).
- [ ] **Steam Mağaza Görselleri, 60 sn Oynanış Fragmanı & Playtest Demosu:** RTX 4050 ışık pişirme bittikten sonra `docs/STORE_PAGE_TR_EN.md` metinleriyle Steam sayfası açılışı ve 1080p/60fps fragman kaydı.
