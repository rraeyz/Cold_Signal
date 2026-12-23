# Cold Signal — Kapsamlı Yeniden Tasarım & Gelişim Yol Haritası (`YAPILACAKLAR.md`)

> **Durum:** Canlı RTX 4050 oynanış testi ve ekran görüntüsü/kod denetimi sonucunda mevcut sürümün **temel prototip kalitesinin dahi altında** olduğu tespit edilmiştir.  
> **Hedef:** Oyunu "boş odalarda gezip objelere `[E]` basılan, eşyaları havada uçan, ışığı patlayan kırık bir sahne" olmaktan çıkarıp; **ilk 30 saniyede oyuncuyu içine çeken, dokunsal fiziksel dedektiflik mekaniklerine sahip, mimarisi ve ışıklandırması inandırıcı, 10–20 kat daha derin ve cilalı bir psikolojik dedektiflik oyununa** dönüştürmek.  
> **Strateji (Vertical Slice Önce):** 5 yarım haritaya paralel dağılmak yerine **önce yalnızca Pilot Vaka 1 (`Daire 4B — Saat 03:14`)** tüm sistemlerle birlikte eksiksiz hedef kaliteye çıkarılacak; canlı oynanışta gerçekten içine çektiği kanıtlandıktan sonra aynı standart diğer vakalara uygulanacaktır.

---

## 0. Acımasız Teşhis — Canlı Testte Tespit Edilen Kök Sorunlar

Canlı oynanış, 12 ekran görüntüsü (`shot_00`–`shot_16`), konsol logları ve kaynak kod denetiminden çıkan somut arızalar:

| # | Alan | Tespit Edilen Gerçek Hata | Kod / Teknik Kök Neden |
|---|---|---|---|
| 1 | **`TAB` Kanıt Panosu** | Ekranın üst %25 şeridine sıkışıp kesiliyor + runtime crash | `scripts/ui/evidence_board.gd:1050` (`_rebuild_suspects` Dictionary `'name'` erişim hatası) + `CanvasLayer` altındaki `Control` full-rect boyutlandırma / `TabContainer` genişleme bozukluğu |
| 2 | **Ayarlar Ekranı** | Sıkışık, kötü düzenli, okunması zor | `scripts/ui/settings_panel.gd` sabit küçük panel (`720×560`), sıkışık tek sütun, zayıf görsel hiyerarşi |
| 3 | **Çekmece & Animasyonlar** | `[E]` basınca çekmece açılmıyor; etkileşimler cansız | `scripts/world/apartment_4b.gd:1034-1054`: `CommodeDrawerPivot` içinde **hiçbir 3D mesh yok**, sadece görünmez bir `CollisionShape3D` hareket ediyor; komodin statik `.gltf` |
| 4 | **Bozuk Eşya Konumları** | Salon kapısı ortasında **havada uçan dev kırmızı telefon**, çalışma masası kenarından taşan şişeler, boşlukta yüzen sarı-yeşil notlar, iç içe lambalar | `apartment_4b.gd:786` (`vintage_telephone_wall_clock` tam `door_living` boşluğuna `z=0.20` konmuş), `AssetSlot.fit_scale_to_expected = false`, pivot/yüzey kontrolsüz kör koordinatlar |
| 5 | **"Backrooms" Duvarlar** | Tüm duvarlar aynı sarı-kahverengi yıpranmış kağıt gibi, tekdüze ve yapay | `scripts/world/pbr_material_loader.gd:43-44`: doku yüklenince `mat.albedo_color = Color.WHITE` yaparak tüm oda renk tonlarını siliyor! |
| 6 | **Dar Odalar & Alçak Tavan** | Odalar klostrofobik dar, kapı açınca hol tıkanıyor, tavan basık | `CEILING_H = 2.8m` (alçak), Hol `2.5m` (mobilya + açılan kapı ile ~1m boşluk kalıyor), Banyo `2.5×3.0m`, Çalışma `4.0×3.5m` |
| 7 | **Duvarlarda Işık Patlaması / Git-Gel** | Yürürken bazı duvarlarda ışık aniden parlayıp sönüyor; sahanlık fener kapalıyken bile gündüz gibi | `scripts/world/dynamic_shadow_manager.gd`: 0.25 sn'de bir gölge ışıklarını aniden aç/kapa yapıyor + `LandingStairwellLight` (`omni_range=5.6, shadow_enabled=false`) duvarlardan sızıyor |
| 8 | **Oda Adı & Sahanlık Mantığı** | Sahanlıkta pencereye yaklaşınca HUD `Banyo`, sağ duvarda `Salon` yazıyor; sahanlıktaki dekoratif sigorta kutusu oyuncuyu kandırıyor | `apartment_4b.gd:1353` `get_room_id_at()` içinde `z > 2.25` sahanlık kontrolü yok; sahanlığa etkileşimsiz açık `power_box_01` konmuş; hedef metni önce `"4B kapısını aç"` demiyor |
| 9 | **Erken Surge & UI Çakışması** | Daha daireye girmeden sahanlıkta `SURGE` patlıyor, kırmızı bant üstteki `HEDEF:` yazısının üstüne biniyor | Sahanlık güvenli bölge (safe zone) değil; `hud.gd` `SurgeBanner` (`anchor_top=0.04`) ile `top_left_box` (`anchor_top=0.025`) aynı y bandında |
| 10 | **Yağmur Camı & 4. Kat Hatası** | Pencere yağmuru mavi dikey çizgi ızgarası gibi; dış sokak 4. kat yerine zemin kat hizasında | `shaders/rain_window.gdshader` belirgin grid pattern + mavi emission; `cobblestone_street_night` zemin seviyesi HDRI'ı |
| 11 | **Kapanış Bellek Sızıntısı** | Oyun kapanırken `33 Texture RID` + `1 CanvasItem RID` + `1 Resource` sızıntısı | `LiveMirror` / `SubViewport` / dinamik dokular `_exit_tree()`'de serbest bırakılmıyor |
| 12 | **Boş & İçine Çekmeyen Oynanış (EN KRİTİK)** | "Girdim boş boş gezdim, objelere E bastım çıktım." EMF ve Kamera işlevsiz; amaç ve merak duygusu yok; fiziksel dedektif eylemi yok | Tüm 10 kanıt düz `[E]` ile toplanabiliyor; EMF/Kamera/UV zorunlu kilit açmıyor; toz/buğu silme, parmak izi pudrası, fiziksel açma-kapama, kasa/bulmaca zinciri yok |

---

## FAZ 1 — Acil Kırıkların, Arayüzlerin ve Stabilitenin Kökten Düzeltilmesi (Gün 1)

### 1.1 `TAB` Kanıt Panosu (`scripts/ui/evidence_board.gd`) Tam Yeniden Yapım
- [ ] **`_rebuild_suspects` Crash Düzeltmesi (`satır 1050`):** Tüm şüpheli/kanıt/soru sözlük erişimlerini güvenli `str(s.get("name", s.get("display_name", "")))` ile koru; eksik anahtarda asla `SCRIPT ERROR` verme.
- [ ] **Tam Ekran Layout & Sıkışma Fixi:** `EvidenceBoardUI`'ı `CanvasLayer` içinde tam viewport boyutuna kilitle (`PRESET_FULL_RECT` + `custom_minimum_size` / viewport resize senkronu); üst %25'e sıkışmayı tamamen bitir.
- [ ] **Gerçek Mantar Pano Deneyimi:**
  - Yakınlaştırma (Mouse Wheel) ve sürükleyerek kaydırma (Pan) destekli tam ekran çalışma yüzeyi.
  - Sürüklenebilir kanıt kartları + gerçek Polaroid fotoğraf kartları + renkli raptiyeler + serbest kırmızı/sarı/mavi ip bağlama.
  - Sağda geniş, kaydırılabilir **Adli Dosya İnceleme Paneli** (büyük okunaklı font, belge sıcak nokta butonu, fotoğraf karanlık oda büyütme butonu).
  - Tüm 5 sekme (`Mantar Pano`, `Polis Dosyaları`, `Final Raporu`, `Saha Günlüğü`, `Zaman Çizelgesi`) taşma/kesilme olmadan 1280×720 ve 1920×1080'de test edilecek.

### 1.2 Modern & Temiz Ayarlar Ekranı (`scripts/ui/settings_panel.gd`, `scripts/ui/pause_menu.gd`)
- [ ] Sabit dar `720×560` kutuyu kaldır; ekranın ~%82'sini kaplayan, ferah **Sol Kategori Şeridi + Sağ Kaydırılabilir İçerik Paneli** düzenine geç (`Ekran & Grafik`, `Ses & Akustik`, `Kontroller & Tuşlar`, `Oynanış & Erişilebilirlik`, `Dil / Language`).
- [ ] Her ayarı 2 sütunlu hizalı satırlar (`Sol: Başlık + kısa açıklama`, `Sağ: Slider + canlı sayısal değer / Toggle / Dropdown`) haline getir.
- [ ] **Canlı Gama Kalibrasyon Şeridi**'ni gerçek koyu görsel referansla düzgün hizala; `Varsayılana Sıfırla`, `Uygula` ve `Geri` butonlarını sabit alt çubuğa yerleştir.
- [ ] Ana menüden ve `ESC` Duraklat Menüsü'nden açıldığında arka plan karartması ve klavye/ESC kapatma tutarlı olsun.

### 1.3 HUD, Oda Algılama & Güvenli Bölge Düzeltmeleri (`scripts/ui/hud.gd`, `scripts/world/apartment_4b.gd`)
- [ ] **`get_room_id_at(pos)` Sahanlık Fixi:** `pos.z > 2.25` (yeni kat planında kapı dışındaki tüm alan) kesin olarak `"landing"` döndürecek; sahanlıkta asla `Banyo` veya `Salon` yazmayacak.
- [ ] **HUD Çakışmasının Giderilmesi:** `SurgeBanner`'ı ekranın üst-ortasına, `top_left_box` ile çakışmayacak şekilde (`anchor_left = 0.28`, `anchor_right = 0.72`, `anchor_top = 0.08` veya üst şeritten ayrı) taşı; toast ve altyazı panelleriyle üst üste binmesini engelle.
- [ ] **Bağlamsal Hedef Metni:** Daireye girmeden önce üst hedefte `"4B kapısındaki polis mührünü sök ve içeri gir"` yazacak; içeri girdikten sonra `"Holdeki sigorta kutusunu açıp elektriği kontrol et"` aşamasına geçecek.
- [ ] **Kapanış RID Sızıntısı Fixi:** `LiveMirror`, `MenuDiorama`, `PhotoCapture` SubViewport'ları ve `PBRMaterialLoader` / `AssetSlot` cache'leri çıkışta (`_exit_tree`) temizlenecek → **0 Texture RID leak, 0 CanvasItem leak, 0 ObjectDB leak**.

**Faz 1 Bitti Kriteri:** `Tab`, `ESC → Ayarlar`, `I`, `M`, `J` ekranları 1080p'de tam ekran, taşmasız ve 0 `SCRIPT ERROR` ile açılıp kapanır; oyun kapanış logunda 0 RID/ObjectDB sızıntısı görünür.

---

## FAZ 2 — Mimarinin Yeniden İnşası: "Backrooms"u Öldürmek, Gerçek Apartman Hissi (Gün 2–3)

### 2.1 Oda Boyutları & Tavan Yüksekliği (`scripts/world/apartment_4b.gd`, `data/cases/case_01_4b.json`)
- [ ] **Tavan Yüksekliği:** `CEILING_H: 2.80 m → 3.35 m` (gerçek eski apartman ferahlığı, nefes alan dikey hacim, avize ve kirişlerin başa basmaması).
- [ ] **Ferah Kat Planı (Her odada rahat yürüme ve bakış açıları):**
  - **4. Kat Sahanlığı:** `4.6 m × 3.4 m` — gerçek merdiven boşluğu derinliği (aşağı inen 5–6 karanlık basamak + demir korkuluk + karşı kapalı `4A` dairesi kapısı + sahanlık tavan lambası + apartman zil/posta detayı).
  - **Giriş Holü:** `3.2 m × 5.2 m` — geniş koridor; kapılar odaların içine doğru açılacak, hol yürüyüş hattı en az `1.6 m` boş kalacak.
  - **Salon:** `6.2 m × 5.4 m` — oturma alanı, TV/konsol alanı, kütüphane köşesi ve yağmurlu geniş çift kanat pencere.
  - **Çalışma Odası:** `4.8 m × 4.4 m` — Mert Kaya'nın telsiz/elektronik atölye masası, raflar, komodin, gizli kasa duvarı, pencere.
  - **Yatak Odası:** `4.8 m × 4.8 m` — yatak etrafında rahat eğilip bakılacak genişlik, gardırop, komodin, gece lambası, pencere.
  - **Banyo:** `3.2 m × 3.6 m` — seramik tezgâh, gerçek boyutlu ayna, duş/küvet bölmesi, borular, ecza dolabı.

### 2.2 Oda Bazlı Gerçekçi Malzeme & Renk Paleti (`scripts/world/pbr_material_loader.gd`)
- [ ] **`PBRMaterialLoader` Renk Tonlama Hatasının Düzeltilmesi:**
  - `if diff_tex != null: mat.albedo_color = Color.WHITE` satırını kaldır! Bunun yerine parametre olarak `tint_color: Color = Color.WHITE` al ve gerçek dokuyu oda atmosferine göre kontrollü biçimde tonla (koyulaştır/soğut/eskit).
  - Duvar/zemin UV ölçeklerini dünya-uzayı triplanar (`uv1_world_triplanar = true`) ile tutarlı metre başına ölçeğe (`0.45–0.65`) sabitle → duvar dokularının uzaması/sıkışması ve yapay tekrar (tiling) hissi bitsin!
- [ ] **Oda Bazlı Benzersiz Görsel Kimlik (Asla Tek Tip Duvar Yok!):**
  - **4. Kat Sahanlığı:** Alt 1.25m koyu rutubetli yağlı boya (`#2d3834`, düşük roughness parlaklığı), üst kısım çatlak soğuk gri sıva (`cracked_concrete_wall`, soğuk tint), mozaik/beton zemin.
  - **Giriş Holü:** Alt 1.05m koyu ceviz ahşap lambri (`wainscoting` + çıtalar), üst kısım soluk küflü bej-gri sıva, ortada uzun aşınmış yolluk halı + kenarlarda koyu parke.
  - **Salon:** Soluk koyu zeytin/hardal-gri tonlu eski duvar kağıdı (`decrepit_wallpaper`, düşük satürasyonlu koyu tint), balıksırtı parke (`herringbone_parquet`), kartonpiyer tavan, gerçek kumaş kıvrımlı perde.
  - **Çalışma Odası:** Koyu arduvaz/petrol mavisi eskitilmiş sıva (`blue_plaster_weathered`), yıpranmış ahşap döşeme (`old_wood_floor`), duvar boyunca kablo kanalları ve mantar/not panosu.
  - **Yatak Odası:** Loş soğuk gri-lila sıva, aşınmış ahşap zemin (`wood_floor_worn`), tavan ahşap kirişleri.
  - **Banyo:** Kirli eski beyaz/soluk turkuaz duvar seramiği (`dirty_tiles`, ıslak bölgelerde parlak roughness), mavi-gri yer karosu (`blue_floor_tiles_01`), tavan nem lekeleri (`AmbientCG Leaking*` decals).

### 2.3 Mimari İnce Detaylar
- [ ] **Gerçek 3D Kapı Tasarımı:** Düz dikdörtgen levha + sarı T-kutu kolu kaldır! Göbekli/panelli ahşap kapı kanadı, kapı menteşeleri, **silindirik + kavisli gerçek pirinç kapı kolu & kilit rozeti**, kapı eşiği, üst kasa pervazı.
- [ ] **Gerçek Pencere Doğramaları:** Çift kanat ahşap/PVC çerçeve, cam çıtaları, mermer denizlik, pencere altında eski döküm radyatör/boru detayları.
- [ ] **Apartman Detayları:** Prizler, duvar ışık anahtarları (etkileşimli!), kapı üstü pirinç `4B` numarası (düz `Label3D` yerine gerçekçi metal plaka görünümü), kafa karıştırmayan gerçekçi kat tabelası.
- [ ] **Sahanlıktaki Yanıltıcı Sigorta Kutusunun Düzeltilmesi:** Sahanlıktaki açık `power_box_01` kaldırılacak (veya kapalı, kilitli `"Apartman Ortak Sayacı — Kilitli"` kutusu olacak); oyuncunun açacağı tek gerçek elektrik panosu **Daire 4B Giriş Holü**'nde olacak.

**Faz 2 Bitti Kriteri:** Fenerle dolaşıldığında hiçbir oda "Backrooms" gibi tekdüze görünmez; her oda 1 saniyede (sahanlık / hol / salon / çalışma / yatak / banyo) renk, malzeme ve mimari detayından ayırt edilir; hiçbir kapı yürüyüş yolunu tıkamaz.

---

## FAZ 3 — Sıfır Hata Eşya Yerleşimi & Otomatik Yerleşim Denetçisi (Gün 3–4)

### 3.1 `AssetSlot` Kalibrasyon & Yüzey Oturtma Sistemi (`scripts/world/asset_slot.gd`)
- [ ] **Gerçek glTF Pivot & AABB Hizalama:** Her model için `data/asset_calibration.json` içinde gerçek `(min, max, center_xz, height)` ölçümü yapılacak; masa üstüne konan objeler (`surface_y`) kesin olarak destek yüzeyine oturacak, 1 mm bile havada yüzmeyecek veya masaya gömülmeyecek.
- [ ] **Bozuk Ölçekli Prop'ların Düzeltilmesi:** `wine_bottles_01`, `office_notepads`, `vintage_telephone_wall_clock`, `magnifying_glass_01`, `metal_trash_can` vb. tüm küçük prop'lar gerçek dünya santimetre ölçülerine kalibre edilecek.

### 3.2 Otomatik 3D Oda Yerleşim Denetçisi (`tools/audit_room_layout.gd`)
- [ ] Headless çalışan yeni QA betiği yazılacak ve CI/test zincirine eklenecek:
  1. **Kapı Boşluğu Kontrolü:** Herhangi bir `AssetSlot` AABB'si bir kapı boşluğu veya açılma yayı ile kesişiyorsa **FAIL** (`vintage_telephone_wall_clock` kapı ortasında uçma bug'ı bir daha asla oluşamaz!).
  2. **Duvar Saplanma / Oda Dışı Taşma Kontrolü:** Duvar kalınlığını delip yan odaya taşan veya oda sınırının dışına çıkan prop varsa **FAIL**.
  3. **Havada Yüzme / Destek Kontrolü:** `y > 0.05` olan (duvar/tavan asılı olmayan) her objenin altında gerçek bir masa/konsol/raf yüzeyi yoksa veya objenin taban alanı destek yüzeyinden dışarı taşıyorsa **FAIL** (`wine_bottles_01` ve `office_notepads` taşma bug'ı otomatik yakalanır!).
  4. **İç İçe Girme (Overlap) Kontrolü:** İki bağımsız mobilya/prop AABB'si kabul edilemez oranda çakışıyorsa **FAIL**.
  5. **Yürünebilir Koridor Kontrolü:** Her kapıdan oda merkezine `0.85 m` çapında engelsiz geçiş yolu doğrulanacak.

### 3.3 Daire 4B'nin Hikâye Anlatan (Environmental Storytelling) Eşya Düzeni
- [ ] Tüm eşyalar rastgele "dolu görünsün" diye değil, **Mert Kaya'nın 14 Kasım 03:14 gecesi yaşadığı panik anını anlatacak** şekilde sıfırdan dizilecek:
  - **Sahanlık:** Kapı eşiğinde düşmüş polis şeridi (duvara saplanmayan, iki pervaz arasında gergin), paspas, karşıda kapalı 4A kapısı, köşede yangın tüpü, duvarda yangın alarmı.
  - **Hol:** Girişin sağında duvara sıfır konsol (üstünde tahliye ihtarı + anahtarlık + eski gaz lambası), solda 3D etkileşimli sigorta kutusu, yerde kapı önüne aceleyle dökülmüş tuz hattı, köşede aceleyle toplanmış yarım açık bavul.
  - **Salon:** Pencereye dönük kanepe/sehpa (üstünde yarım kalmış çay/şişe ve açık defter), köşede gıcırdayan sallanan sandalye, duvarda saat `03:14`'te donmuş sarkaçlı duvar saati, konsol üstünde zaman zaman parazit yapan eski CRT televizyon, düzenli kitaplık.
  - **Çalışma Odası:** Geniş çalışma masasının üstünde **hiç taşmadan** düzenli oturan amatör radyo alıcı-vericisi (`104.7 MHz`), çalışma lambası, kaset çalar, açık teknik defter, büyüteç; yan duvarda **gerçek 3D açılan çekmeceli komodin**, duvarda yana kaydırılabilen eğri tablo ve arkasında **gömülü şifreli duvar kasası**.
  - **Yatak Odası:** Düzenli yatak + altından ucu görünen gizli pirinç şamdan (`KS-78`), komodinde `03:14`'te durmuş çalar saat, açılabilir gardırop, pencere perdesi.
  - **Banyo:** Seramik tezgâh üstünde yanmış gazete parçaları + lavabo musluğu, duvarda buğulu canlı ayna, yanında açılabilir 3D ecza dolabı.

**Faz 3 Bitti Kriteri:** `tools/audit_room_layout.gd` **0 hata** verir; canlı turda havada uçan, masadan taşan, kapıya giren veya iç içe geçmiş tek bir obje kalmaz.

---

## FAZ 4 — Sinematik Korku Işıklandırması, Yağmur Camı & RTX 4050 Atmosferi (Gün 4–5)

### 4.1 Işık Patlaması & Git-Gel Bug'ının Kalıcı Çözümü
- [ ] **`DynamicShadowManager` Revizyonu (`scripts/world/dynamic_shadow_manager.gd`):**
  - Oyuncu yürürken 0.25 sn'de bir `shadow_enabled`'ı aniden `true ↔ false` yapma davranışını kaldır!
  - Bunun yerine:
    - Sadece **sabit ana yönlü ışıklar** (1x oyuncu feneri + 1x aktif oda ana ışığı + 2x ay ışığı pencere spotu = toplam ≤ 4) gölge atsın.
    - Oda değiştirirken gölge geçişi olacaksa anlık kesme yerine 0.6 sn yumuşak enerji/gölge opaklığı (`shadow_opacity`) geçişi kullan.
    - Tüm iç mekan ışıklarının menzilleri (`omni_range`) oda sınırını aşmayacak şekilde sınırlandırılsın + `omni_attenuation = 2.2` ile duvarlardan komşu odaya sızma bitsin!
- [ ] **Gerçek Gece 03:14 Karanlık Dengesi:**
  - `ambient_light_energy: 0.16 → 0.05` (sigorta atıkken daire gerçekten karanlık ve gerilimli olsun; feneri açmanın gerçek bir anlamı ve rahatlaması olsun!).
  - **Sahanlık Işığı:** `LandingStairwellLight` geniş gölgesiz `OmniLight3D` (`5.6m`) yerine dar konili, loş sıcak tungsten `SpotLight3D` (duvarlardan asla sızmaz, kapı 4B açıldığında karanlık hole dramatik bir ışık üçgeni düşürür!).
  - **Soğuk × Sıcak Kontrast:** Dış pencerelerden gelen soğuk mavi ay ışığı (`#4a82d6`, dar pencere konisi + hafif volumetric fog huzmesi) × sigorta açılınca yanan loş 2600K tungsten masa/tavan lambaları (`#ff9c4a`).

### 4.2 Yağmur Penceresi (`shaders/rain_window.gdshader`) & 4. Kat Dış Mekan
- [ ] **`rain_window.gdshader` Sıfırdan Yazım:**
  - Mavi dikey çubuk/ızgara görüntüsü veren mevcut `rain_layer` + `EMISSION` matematiğini kaldır.
  - Çok katmanlı, düzensiz boyutlu, gerçekçi yerçekimiyle kayan damlalar + hafif `SCREEN_TEXTURE` kırılması (refraction) + cam kenarlarında yumuşak buğu/yoğuşma + düşük opaklıklı gerçek cam yansıması (`Fresnel`).
- [ ] **4. Kat Pencere Dışı Atmosferi:**
  - Zemin kat arabalarını göz hizasında gösteren `cobblestone_street_night` HDRI yerine gece gökyüzü/çatı HDRI'ı (`rooftop_night`) + pencerelerin 15–25m dışında karanlık karşı apartman siluetleri (sadece 1–2 dairede uzak sarı pencere ışığı) + uzak şimşek parlaması.

### 4.3 RTX 4050 `Forward+` Işık Pişirme (Prizde)
- [ ] Daire 4B yeni kat planı ve eşya yerleşimi bittikten sonra Godot 4.6.2 Editörde **RTX 4050 OIDN denoiser** ile `LightmapGI` (High, 3 bounce, directional) + `VoxelGI` bake alınacak.
- [ ] Her oda için yeniden boyutlandırılmış `ReflectionProbe` güncellenecek; canlı `LiveMirror` FPS maliyeti ve görüntü kalitesi (buğu + gerçek yansıma) cilalanacak.

**Faz 4 Bitti Kriteri:** Yürürken hiçbir duvarda ışık patlaması veya ani gölge git-geli olmaz; fener kapalıyken daire korkutucu derecede loş, fener açılınca sinematik Volumetric Fog huzmesiyle dramatik görünür; yağmur camı gerçekçi akar.

---

## FAZ 5 — Fiziksel 3D Animasyonlar & Dokunsal Çevre Etkileşimleri (Gün 5–6)

Oyuncunun dünyaya **gerçekten dokunduğunu** hissetmesi için "bas → toast çıksın" mantığı bitirilecek; her etkileşimin 3D hareketi, kameraya/ele geri bildirimi ve gerçek foley sesi olacak:

- [ ] **1. Gerçek 3D Kayan Çekmeceler (Çalışma Komodini + Yatak Komodini):**
  - Statik komodin yerine gövde + **gerçek 3D ahşap çekmece kutusu + pirinç kulp** eklenecek; `[E]` basıldığında çekmece 0.35 sn akıcı ease-out animasyonla dışarı kayacak, ahşap sürtünme sesi çalacak ve içindeki fiziksel kâğıt/makbuz/anahtar 3D olarak gözle görülüp alınabilecek.
- [ ] **2. Fiziksel Menteşeli Dolap & Ecza Dolabı Kapakları:**
  - Yatak odası gardırobu ve banyo ecza dolabı kapağı gerçek menteşeyle açılıp kapanacak; iç raflarda alınabilir eşyalar/ipuçları bulunacak.
- [ ] **3. Polis Mührünü / Şeridini Sökme Animasyonu (`door_entry_4b`):**
  - Kapı açılmadan önce sarı polis şeridine yaklaşıp `[E]` basılı tutarak (1.0 sn) şeridi koparma; şerit bir uçtan çözülüp aşağı sarkacak, ardından 4B kapı kolu aşağı dönüp kapı gıcırtıyla içeri açılacak.
- [ ] **4. 3D Fiziksel Sigorta Kutusu (Giriş Holü):**
  - Metal kapak menteşeyle açılacak; içindeki 4 fiziksel devre şalteri (Hol, Salon, Çalışma, Yatak/Banyo) 3D olarak indirip kaldırılabilecek, her şalterde mekanik klik + kıvılcım + ilgili odanın lambasının gecikmeli ısınarak yanması görülecek.
- [ ] **5. Tablo Kaydırma & Gizli Duvar Kasası (`Study`):**
  - Çalışma odasındaki eğri asılı tablo `[E]` ile yana dönerek/kayarak arkasındaki gömülü 3D duvar kasasını ortaya çıkaracak; şifre doğru girilince kasa kapağı fiziksel menteşeyle açılıp içinden gizli kaset/dosya alınabilecek.
- [ ] **6. Kumaş/Örtü Çekme & Kapı Kolu Animasyonu:**
  - Yatak kenarındaki örtü/kutu kenara itilip `KS-78` şamdanı ortaya çıkarılacak; her kapı açılışında pirinç kapı kolu aşağı inecek ve kapı yumuşak ağırlıkla dönecek (`Shift+E` ile 20° sessiz aralama).

**Faz 5 Bitti Kriteri:** Oyuncu bir çekmeceye, dolaba, tabloya, kasaya, sigorta kutusuna veya polis şeridine dokunduğunda ekranda fiziksel 3D hareket + ses görür; görünmez collider hareketi kalmaz.

---

## FAZ 6 — Oynanışın Yeniden Doğuşu: Dokunsal Dedektiflik & İşe Yarayan Araçlar (Gün 6–8)

> **Altın Kural:** *"Sadece gidip `[E]`'ye basıp kanıt toplamak" YASAK!* Her araç (UV, EMF, Kamera, Adli Fırça/Toz) vakayı ilerletmek için **gerçekten gerekli** olacak; oyuncu bir şeyleri **kendi eliyle ortaya çıkardığını** hissedecek.

### 6.1 Yeni 4 Dokunsal Adli Etkileşim Mekaniği (Mini-Oyun Değil, Doğrudan 3D/Yakın Çekim Fiziksel Eylem!)
- [ ] **Mekanik A — Buğu / Kir / Kül Silme & Süpürme (`ForensicWipeOverlay` / 3D Yüzey Maskesi):**
  - **Banyo Aynası:** Kalın buğu ve kireçle kaplı; oyuncu yakınlaşınca fareyi basılı tutup aynayı **gerçek zamanlı maske boyama** ile kendi eliyle siler → temizlenen alandan parmak izi ve kazınmış `104.7` yazısı + canlı yansıma görünür!
  - **Kül / Toz Süpürme (Çalışma/Banyo):** Yanık kâğıt kalıntıları veya toz tabakası altındaki belge/anahtar, fırçayla fareyi sağa-sola gezdirerek toz/kül dağıtılarak (partikül + hışırtı sesi) çıkarılır.
- [ ] **Mekanik B — Parmak İzi Tozu / Pudra Serpip Üfleme (`ForensicPowderOverlay`):**
  - **Duvar Kasası Tuş Takımı & Komodin Çekmece Kulpu:** Yüzey çıplak gözle tertemiz görünür. Oyuncu **1) Sol tıkla adli pudra/toz serper** (toz partikülleri yüzeye yapışır), **2) Sağ tıkla / `Space` ile fazla tozu üfler** (toz bulutu dağılır) → sadece sık basılmış **4 kasa rakamında parmak izi** parlar (ör. `0, 3, 1, 4` — sırasını saat/radyo ipucundan çıkarırsın)!
  - Aynı teknikle çekmece kulpundan veya şamdan kaidesinden alınan parmak izi, `Tab` panosunda şüpheli dosyalarıyla karşılaştırılır.
- [ ] **Mekanik C — Gerçekten İşe Yarayan EMF Ölçer (`3`) — Görünmez Sinyal Avı & Kilitleme:**
  - Düz 5 kare LED yerine: Canlı ibre/sinyal dalgası + yakınlaştıkça artan Geiger/EMF tıkırtısı + radyo parazit hışırtısı + ekran kenarında hafif elektromanyetik titreşim.
  - **Zorunlu Oynanış Rolü:** Dairedeki 3 elektromanyetik anomali noktası (`Salon TV/Duvar`, `Çalışma Radyo Taşıyıcısı`, `Yatak Altı KS-78`) çıplak gözle normal eşya gibi durur; EMF'yi eline alıp yönü/şiddeti takip ederek **EMF-5 sıcak noktasını bulup 2.5 sn "Sinyal Kilidi" (`LMB` basılı tut)** almadan:
    - Gizli `104.7 MHz` alt-frekansı çözülemez,
    - `KS-78` şamdanının paranormal kaynağı doğrulanamaz!
- [ ] **Mekanik D — Gerçekten Kilit Açan SLR Kamera (`2`) & Polaroid Gelişimi:**
  - Çıplak gözle **kesinlikle görünmeyen 3 kritik bulgu** (yalnızca flaş anında `PhotoOnly` katmanında yakalanır):
    1. **Banyo Aynası Fotoğrafı:** Buğuyu sildikten sonra flaşla fotoğraf çekince, 2.5 sn'de gelişen Polaroid'in içinde omzunun arkasında duran gölge **Çalışma Odası'ndaki tabloyu** işaret eder → gizli duvar kasasının yerini böyle öğrenirsin!
    2. **Çalışma Odası Duvarı / Radyo Fotoğrafı:** Flaş fotoğrafında duvarda gizli frekans kayması/numara görünür → radyo şifre çözücüsünün anahtarını verir!
    3. **Yatak Odası `KS-78` Fotoğrafı:** Şamdanı fotoğraflayınca 1978 Sanatoryum yanık damgasının gölgesi Polaroid'e düşer → Final Raporu ve Kemal Demir sorgusunun **reddedilemez kanıtı** olur!
- [ ] **Mekanik E — Gerçekten Yönlendiren UV Fener (`U`):**
  - Holdeki tuz çizgisinden başlayan görünmez UV ayak izleri, oyuncuyu karanlıkta adım adım **Banyo → Çalışma Odası → Yatak Odası** hattına yönlendirir.
  - UV altında parlayan yazılar/damgalar (`104.7 — O BURADA`, `KS-78`) **UV ışığı doğrudan 1.5 sn üzerine tutulmadan** netleşip kanıt olarak kaydedilmez.

### 6.2 Daire 4B — 3 Perdeli Sürükleyici Dedektif Senaryo Akışı (15–25 dk)
Oyuncuya "ne yapıyorum ben burada?" dedirtmeyecek net, merak uyandıran zincir:

1. **Perde 1 — Geliş & Kanca (0–3 dk, Sahanlık → Hol):**
   - Açılışta 10 sn atmosferik telsiz brifingi + elde açılış polis notu: *"Mert Kaya, 14 Kasım 03:14'te 104.7 MHz'den tek bir yardım çağrısı yaptı ve kilitli dairesinden iz bırakmadan kayboldu."*
   - Sahanlıkta polis mührünü sök → Kapıyı aç → Karanlık hole adım at → Feneri yak → Holdeki 3D sigorta panelini açıp devreleri sırayla kaldır (Salon/Çalışma ışıkları yanarken uzakta CRT TV 2 sn parazit yapıp kapanır — merak kancası!).
2. **Perde 2 — Zincirleme Adli Keşif (3–15 dk, Tüm Odalar):**
   - **Zincir 1 (Ayna → Gizli Kasa):** UV ayak izlerini takip et → Banyo aynasının buğusunu elle sil → UV yazıyı oku + **Fotoğraf çek** → Polaroid'de arkasındaki silüetin gösterdiği Çalışma Odası tablosunu bul → Tabloyu yana kaydır → Kasa tuşlarına **pudra serpip üfle** → `0-3-1-4` tuş izlerini gör → Kasayı aç → Kaset & gizli belge çıkar!
   - **Zincir 2 (Komodin → Kemal Demir'in Yalanı):** Çalışma odası komodin kulpuna **toz serp / çekmeceyi fiziksel aç** → İçinden 1978 Karasu Sanatoryumu `KS-78` satış makbuzu çıkar (Kemal Demir'in *"hiç satmadım"* yalanını çürütür!).
   - **Zincir 3 (EMF Avı → Radyo & Lanetli Şamdan):** Kül/toz altından yanık 1978 gazete kupürünü fırçala → **EMF Ölçer** ile salondan yatak odasına yükselen sinyali takip et → `-2°C` soğuk noktada yatak örtüsünü çek → `KS-78` şamdanını **EMF-5 kilitle + UV tara + Fotoğrafla** → Çalışma odası telsizinde `104.7 MHz` frekansını manuel ayarla → 03:14 son ses kaydını dinle!
3. **Perde 3 — Çıkarım, Yüzleşme & Final (15–22 dk):**
   - `Tab` Mantar Pano'da kanıtları + Polaroid fotoğrafları kırmızı iple eşleştir.
   - `[I]` Telsiz Sorgu Hattı'nda Selin Aksoy ve Kemal Demir'i dinle; Kemal'in yalanına **makbuz + Polaroid** sunarak itiraf al.
   - Son bir **03:14 Surge** gerilim dalgasını feneri kapatıp hareketsiz kalarak atlat → Final Raporu'nu mühürle ve S/A/B değerlendirmesini al!

**Faz 6 Bitti Kriteri:** Hiçbir oyuncu Daire 4B'yi "boş boş gezip E'ye bastım" diye tarif etmez; UV, EMF, Kamera, Buğu Silme, Pudra/Üfleme, Çekmece/Kasa/Radyo araçlarının **tamamı** vakayı çözmek için organik ve tatmin edici biçimde kullanılır.

---

## FAZ 7 — Ses Tasarımı, Gerilim Temposu & İlk İzlenim Cilası (Gün 8–9)

- [ ] **Gerilim / Surge Ritim Dengesi (`scripts/core/tension_director.gd`):**
  - Sahanlıkta ve ilk 90 saniye keşif aşamasında Surge **tamamen kilitli** (oyuncu önce atmosfere girip araçlara alışacak).
  - İlk psikolojik ipuçları (uzak tahta gıcırtısı, banyo damlası, salon TV paraziti, sallanan sandalye) oyuncunun keşfettiği kanıt sayısına (milestone'lara) bağlı tetiklenecek — rastgele spam yok!
  - Surge başladığında 2.5 sn önceden net işitsel/görsel uyarı (lambalar kısılıp titrer, derin trafo uğultusu yükselir, fener hafif pırpır eder) → oyuncu ne olduğunu anlayıp tepki verebilir.
- [ ] **Foley & Ses Mix Cilası (`default_bus_layout.tres`, `assets/audio/`):**
  - Yeni dokunsal etkileşimler için gerçek CC0 foley sesleri eklenecek: çekmece ahşap kayma, polis bandı yırtılma, cam silme/gıcırtı, pudra üfleme/fırçalama, metal kasa tuş & kilit açılma, sigorta röle şalteri, Polaroid kağıt çıkma sesi.
  - Kapalı kapı arkasında ses boğulması (`OccludedAudioPlayer3D`) gerçek kulaklıkla ayarlanacak; yağmur sesi pencereye yaklaşınca artıp hol ortasında hafifleyecek.
- [ ] **Oyuncu Dostu Yönlendirme (Elinden Tutmadan Kaybolmayı Önleme):**
  - Yeni bir araç gerektiğinde ekranda kaba öğretici pop-up yerine **kısa iç ses / telsiz cümlesi** (ör. buğulu aynaya bakınca: *"Buhar çok kalın... elimle silmeden altındaki iz görünmüyor"*, temiz kasa tuşlarında: *"Parmak izi kalmış olabilir — adli toz iş görür"*).

**Faz 7 Bitti Kriteri:** Kulaklıkla oynandığında sesler birbirini bastırmaz; gerilim eğrisi sinematik yükselir; yeni oyuncu kontrol şemasına bakmadan ilk 3 dakikada tüm araçların amacını sezgisel olarak kavrar.

---

## FAZ 8 — Canlı Doğrulama, Diğer Haritalara Yayılım & Final Paketleme (Gün 9–10)

- [ ] **Daire 4B Canlı Oynanış Kabul Testi (RTX 4050, Prizde):**
  - Baştan sona 20 dakikalık gerçek insan oynanış testi + her odadan ekran görüntüsü kontrolü.
  - 0 `SCRIPT ERROR`, 0 RID/ObjectDB sızıntısı, `tools/audit_room_layout.gd` 0 yerleşim hatası, stabil 60+ FPS (`Forward+`, `High` preset).
- [ ] **Kanıtlanmış Standardın Diğer Haritalara Taşınması:**
  - Daire 4B'de oturtulan yüksek tavan, renkli PBR, `audit_room_layout.gd` doğrulaması, fiziksel çekmece/dolap ve dokunsal adli mekanik standardı sırasıyla `Vaka 00 (Eğitim)`, `Vaka 02 (Karasu Koğuş 4)`, `Vaka 03 (Röle 09)` ve `16 Odalı Karasu Kompleksi`'ne uyarlanacak.
- [ ] **4 Kişilik Co-op Ağ & Senkron Testi:** LAN / Radmin VPN / ZeroTier üzerinden 2–4 oyuncuyla yeni fiziksel etkileşimlerin (çekmece, kasa, mühür, buğu/toz durumu) deterministik senkron doğrulaması.
- [ ] **Final Build & Yayın:** Windows `.exe` + Linux `.zip` export, Steam / itch.io 1080p ekran görüntüleri ve 60 sn oynanış fragmanı.

---

## Öncelik Sırası Özeti (Hangi Sırayla Yapacağız?)

1. **Faz 1** → Kırık `Tab` panosu + Ayarlar + HUD oda/hedef/çakışma + RID sızıntı fix *(oyun önce hatasız çalışır hale gelir)*
2. **Faz 2** → 3.35m tavan + ferah odalar + `PBRMaterialLoader` renk tonu fixi + oda bazlı duvar/malzeme + gerçek 3D kapı/pencere *(Backrooms görüntüsü biter)*
3. **Faz 3** → `tools/audit_room_layout.gd` + sıfırdan ölçülmüş, hikâye anlatan eşya yerleşimi *(havada uçan/taşan eşya biter)*
4. **Faz 4** → Işık patlaması fixi + gerçek gece karanlığı + yeni `rain_window` shader + 4. kat dış görünüm + RTX 4050 GI bake *(atmosfer sinematik olur)*
5. **Faz 5** → Gerçek 3D kayan çekmece, açılan dolap/kasa/sigorta, polis mührü sökme, tablo kaydırma *(dünya canlı ve dokunsal olur)*
6. **Faz 6** → Buğu silme, kül fırçalama, parmak izi pudrası & üfleme, kilit açan EMF avı + Polaroid flaş + UV iz takibi + 3 perdeli Daire 4B akışı *(oyun gerçekten içine çeken 10–20x derin bir dedektiflik oyunu olur)*
7. **Faz 7–8** → Ses/foley & gerilim temposu cilası → Daire 4B canlı onay → diğer haritalara yayılım & final build.
