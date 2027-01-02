# Cold Signal | Daire 4B’den Röle 09’a

**Uygulama ve oyun tasarımı · 26 Aralık 2026 · ilk saha incelemesi f048725 · genişletme tabanı 7a88331 · Godot 4.8 / Forward+ / Jolt**

> Oyuncu kendi yaptığı bir deneyi hatırlasın. “Şalteri ben indirdim. Radyonun fişini de çıkardım. O hâlde az önce kaydettiğim dokuz saniye nereden geldi?”

Bu dosya geliştirme sırasını belirler. Önceki yol haritalarına gerekirse Git geçmişinden ulaşılabilir. Buradaki kutular yapılacak işlerdir. Başlangıç ölçümleri düzeltilmiş sonuç sayılmaz. Süreler ve görsel eşikler ilk deneme değerleridir. Gerçek ölçüme göre değiştirirsen nedenini kaydet.

**Okuma sırası** İlk uygulama A0–A1. A–G teknik temel ve 4B pilotu, H–M kampanya tasarımıdır. Senaryo yazarı H ile, görev tasarımcısı I–J ile, animatör K ile, kayıt ve ağ geliştiricisi L ile başlasın. M1 hangi işin ne zaman birleştirileceğini belirler. I5, E4’teki destek listelerini daraltır. H–M yeni tasarım kararlarını içerir. Bunları oynanabilir sürümde hazır sayma.

[Hikâye ve karakterler](#hikaye) · [Görevler](#gorev) · [Bulmacalar](#bulmaca) · [Animasyonlar](#hareket) · [Finaller ve ortak oyun](#final) · [Teslim ve doğrulama](#teslim)

### 26 Aralık 2026 · 4B uygulama kaydı

- [x] A0/A1 · tests/scene_probe.gd ile beş vaka × TR/EN, gerçek TAB ve ESC, beş sekme, kart alanı ve çakışma kontrolü CI içinde. 1280×720 4B kökü 0×0 → 1280×720, görünür alan 909×561, önceki panel yüksekliği 35. 224 hata → 0. Godot 4.8 headless 397/397 ve beş harita geçti. -- --capture ile X11 Mesa llvmpipe Compatibility üzerinde 3B kapalı TR pano öncesi/sonrası görüldü. Model yok.
- [x] A1 · Tek kart ızgarası, kalıcı dünya konumları, kart kimliğine göre güncelleme, tekerlek ve orta tuş, şüpheli adı çözümleme, benzersiz not kimlikleri. Eski kayıtlarda düzeni değiştirmek için Otomatik Diz.
- [x] A1 · scene_probe.gd 0,6/1/1,6 fare sürükleme, JSON turu (2 px), imleç merkezli yakınlaşma, kaydırma, 12 fotoğraf + 8 not + 10 delil, kart gezinme, not silme ve 3 pencere boyutu. Önce 5 hata, sonra 0. 397 test geçti.
- [ ] A0–A1 · Kamera dizisi, çizgi görseli, dar ekran ayrıntı çekmecesi ve gerçek cihaz kontrolü açık.
- [x] A0 / G2 · Godot 4.8 Stable geçişi. CI, Colab, kurulum, arayüz ve Windows/Linux şablonları güncellendi. Headless 397/397, beş harita geçti. Linux paketi headless açıldı. Windows paketi üretildi. Gerçek GPU ve tam varlık testi açık.
- [x] A2 · Bayılmada durum ve oyuncu denetleyicisinin konum ve yön sıfırlamasını kaldır. TR/EN metinlerini değiştir. Salon açıklığındaki telefonu koridor duvarına taşı ve giriş valizini kaldır.
- [x] B2 · Beş kanatta işaretli aralama, tam açma, hızlanma ve frenleme, çift taraflı kol ve engel sorgusu uygula. Boş rotada ±20° → ±88° geçişini otomatik dene.
- [x] B3 · GothicCommode_01 modelinin üç gerçek parçasını ayrı raylara bağla. Gövde çarpışmasını böl. Fişi orta rayın iç tabanına bağla. %65 açılma ve %55 kapanma eşiklerini uygula. Fişin hareketini ve ilk karede kilitli kaldığını test et.
- [x] C2 · Kalibrasyon ve çalışma zamanı için aynı hiyerarşik AABB hesabını kullan. Çarpışma merkezini düzelt. Şamdan ve valiz setlerinden birer varyant ayır. Şamdanı, soğuk bölgeyi, EMF ve UV işaretlerini aynı referansa bağla.
- [ ] Sonraki oturumda A0 ve A1 ile başla. B1–B3 için engelli hareket, kayıt sırasında gerçek açıklık, görüş hattı, ağ ve görsel kabul hâlâ açık. Testteki engel davranışı şu an bekleyip otomatik devam eder. Durum sözlüğü hareketin hedefini tutuyor. D2 için yalnız 4B dünya gölge bütçesi üçe indirildi.

Doğrulama ortamı Godot 4.8 headless, 10 gerçek Poly Haven model ve 10 PBR seti. Kalan modellerde boyut kılavuzları kullanıldı. 4.8 Forward+ görüntü ve cihaz performansı onayı yok. Kaynak dosyalar önceki gibi tools/fetch_assets.py ile gelir.

## 1. Ürün kararı ve çalışma biçimi

**Önce tek bir çok iyi vaka.** 20–30 dakikalık tek oyunculu Daire 4B'yi, menüden kapanış raporuna ve geri dönüşe kadar bitir. Eğitim, Koğuş, Röle ve Kompleks erişilebilir kalsın. Ortak kod değişince beşini de aç. Yeni vaka, seviye puanı, rastgele görev, kovalamaca, mağaza, yeni ağ özelliği ve fragman beklesin. Yeni oyun doğrudan 4B'yi önersin. Eğitim tercihe bağlı olsun.

Godot'u koru. Sorunların çoğu dünya koordinatlarının farklı yerlerde tekrarlanması, hareket eden modelle kuralın ayrı olması, ölçülmemiş arayüz ve kanıtın erken verilmesi. Motor taşımak bu kararları çözmez. GDScript, Godot sahneleri, mevcut JSON, Blender ve mevcut Python doğrulayıcıları yeterli. Harici servis veya ücretli paket şartı koyma. Karakter yüzü, el rig'i ve düşman yapay zekâsı eklemeden ilk sürümü tamamla.

### Uygulayıcı yapay zekâ için oturum protokolü

1. Git durumunu oku. Başkasının değişikliklerini koru. Aşağıdaki sırada bağımlılığı bitmiş ilk açık kutuyu seç. Aynı oturumda bir sorunu yeniden üret, en küçük uçtan uca düzeltmeyi yap, doğrula. Dev dosyaları tek seferde yeniden yazma.
2. Başta ilgili fonksiyonları, çağrı noktalarını, testleri ve TR/EN karşılıklarını oku. Bu planda önerilen yeni dosya ve eylemlerin zaten bulunduğunu varsayma. Satır numarası yerine simge adına göre ara.
3. Önce bozulan davranışı gösteren test veya kayıt ekle. Sonra düzelt. Hata üreten testi silme. Tasarım değiştiyse eski beklentinin neden değiştiğini ve yeni beklentiyi aynı commit'e koy. Sadece fonksiyonun mevcut olduğunu ölçen test yeterli sayılmaz.
4. Her kutunun sonunda değişen dosyalar, önce/sonra ölçümü, çalıştırılan komut, elle görülen sonuç, kalan risk ve sonraki kutuyu kısa bir geliştirme günlüğüne yaz. Görüntü alınamadıysa “görsel kontrol bekliyor” de. Ölçülmeyen şeyi başarılı sayma. Ağ testini tek süreçte taklit ettiysen bunu belirt.
5. Bir düzeltme bir commit. Büyük görsel dosyaları, kullanıcı kayıtlarını ve .godot önbelleğini Git'e taşıma. Uygulama sırasında sürüm etiketi ve yayın üretme. Kabul tamamlanınca ilgili kutuyu işaretle. Eski planların sayısal vaatleri başarı ölçütü değildir.

| Sıra | İş paketi | Çıkış koşulu |
|---|---|---|
| A | Ölçüm ve acil oynanabilirlik | Pano dolu görünür, bayılma konum bozmaz, giriş açılır |
| B | Kayıt, fizik ve etkileşim | Beş kapı, gerçek çekmece, odadan devam, duvar arkası erişim testi |
| C | Mekân ve sanat | Daire boyunca kesintisiz yürüyüş, temas ve görüş denetimi |
| D | Materyal, ışık, ses | Sabit kamerayla karşılaştırılmış gece/güç/UV durumları |
| E | Soruşturma ve gerilim | İki bağımsız çözüm, yanlış hipotezden dönüş, adil final |
| F | Arayüz, erişilebilirlik, ağ | Klavyeyle tam çözüm, TR/EN, iki istemcide tutarlılık |
| G | Performans ve dağıtım | Temiz makinede gerçek varlıklarla çalışan paket, insan testi |

**İlk oturuma kopyalanacak görev**

> Sadece A0 ve A1'i uygula. Gerçek case_4b_main sahnesinde 1280×720 çözünürlükte on kartla hatayı yeniden üret. EvidenceBoardUI kökünü, arka planı ve kapsayıcılarını ölç. CanvasLayer altında tam ekran yerleşimi düzelt, kartların tümüne erişim sağla. Beş vaka, iki dil, yeniden boyutlandırma ve ESC/TAB dönüşünü test et. Önce ve sonra ölçümlerini göster. 3B dünyaya dokunma. Görsel doğrulayamıyorsan kutuyu açık bırak.

## 2. Başlangıç bulguları ve yeniden üretim

Geçici bir proje kopyasında, ayrı kullanıcı veri diziniyle yerel motor çalıştırıldı. Mevcut tests/run_tests.gd **391 başarılı, 0 başarısız** verdi. Ardından gerçek yerel varlıklarla RTX 4050 Laptop GPU, Vulkan Forward+ üzerinde hem Apartment4B + FPSController hem ana oyun sahnesi programlı olarak açıldı. Sabit görüşler için oyuncu fiziği durduruldu ve bazı katmanlar gizlendi. Bunlar kontrollü sahne denemeleri. Baştan sona insan oynanışı, performans profili ve çok oyunculu test henüz yok.

| Kanıt | Gözlenen durum | İlk kontrol |
|---|---|---|
| Ana sahnede pano | Kök 0×0, kart yüzeyi 731×27. On kartlı ayrı denemede ilk kart y=60, son satır y=430, kart 205×118. Sağ kart x=740. | Sadece kartları yukarı çekmek çözmez. Önce kök, sonra içerik koordinatları. |
| Giriş menteşesi | Arala komutundan 0,9 sn sonra +20°, aç komutundan 0,6 sn sonra −87,99999°. 108° ters salınım. | İşaret ve tek eksenli hareket. |
| Çalışma odası | Çekmece komutundan sonra cephesi yerinde. Şişeler ve kâğıtlar masa kenarını aşıyor. Şifonyerde beyaz parça gövdeye giriyor. | Gerçek alt mesh, yüzey yüksekliği ve taban izi. |
| Yatak odası | Metin yatağın altını tarif ediyor. Görüntüde birden fazla şamdan örtünün içinden çıkıyor. Yarı saydam dikdörtgenler görünüyor. | Tek kanıt modeli, ayrı katman deneyi. |
| Banyo / salon | Lavabo yerine düz blok hissi, duvarda keskin beyaz alanlar, salon duvarında büyük açık dikdörtgen. | Decal, yansıma, UV yüzeyi ve geometriyi sırayla ayır. Sebep tek görüntüden kesinleşmedi. |
| Sahanlık ve hol | Fener duvara çok yaklaşınca beyaz daire baskın. Odalar arasında aynı yoğun kir ve çok sayıda eşzamanlı HUD satırı. | Sabit pozlama deneyi ve sadeleştirme. |
| Kapanış | İki grafik denemesinde çıkışta 7 Texture RID uyarısı görüldü. | Test çalıştırıcısının erken kapanmasını ve oyun kaynaklarını ayrı ölç. Sızıntı kaynağı henüz bilinmiyor. |

### [ ] A0 — Tekrarlanabilir test alanı

- [x] `bash tools/capture_4b.sh --resolution 800x450 --rendering-method gl_compatibility` geçici profilde 6 kamera × HUD açık/kapalı, sabit tohum ve JSON rapor üretir. 4.8 Mesa llvmpipe ile 12 kare alındı, HUD kapalı seri incelendi, 109/109 model yerleşimi gerçek. Forward+ ve hedef GPU açık.

Depo kökünde çalış. Bu komutlar Linux içindir. Editördeki kullanıcı kayıtlarını test verisiyle değiştirme.

```bash
git status --short --branch
GODOT="$(command -v godot || printf '%s' "$HOME/.local/bin/Godot_v4.8-stable_linux.x86_64")"
"$GODOT" --version
export XDG_DATA_HOME="$(mktemp -d)"
python3 tools/verify_project.py
python3 tools/lint_gdscript.py
python3 tools/analyze_cases.py
"$GODOT" --headless --path . --import --quit
"$GODOT" --headless --path . --script res://tests/run_tests.gd
"$GODOT" --path . --windowed --resolution 1280x720 res://scenes/game/case_4b_main.tscn
```

- Yeni tests/scene_probe.gd bir SceneTree betiği olsun. _initialize içinden call_deferred ile başla. GameSession.start_case_by_id çağır, PackedScene.instantiate ile ana sahneyi root altına ekle. Önce iki fizik karesi bekle. Ekran görüntüsünde RenderingServer.frame_post_draw sonrasında viewport dokusunu user://qa altına yaz. Headless dalında GPU bekleme. CI'a gerçek varlık yüklenip yüklenmediğini açıkça yaz.
- İlk fikstürler boş, on delilli, on delil + 12 fotoğraf + 8 not, bir kapı aralık, çekmece açık, rapor yarım. Doğrudan dispatch ile kurulan veri yalnız UI düzen testi içindir. E2E testi gerçek input üzerinden yap.
- Referans kameraları şimdiki zeminde şu (x,z,yaw radyan) değerlerine yerleştir. Sahanlık (0,3.85,0), salon (2.02,0,−1.57), çalışma (0,−2.85,0), yatak (3.78,−2.96,0), banyo (−1.87,−1,1.57), yakın duvar (0.84,0.9,−1.57). Yeni planda isimli Marker3D kullan. Sabit FOV, sabit saat, aynı tohum, aynı grafik profili. HUD açık ve kapalı iki seri.
- Her çalıştırmada motor, GPU, renderer, çözünürlük, vaka, kalite, tohum, commit, hata sayısı ve sonuçları JSON olarak yaz. Çıkışta sahneyi queue_free et, birkaç kare bekle. SCRIPT ERROR, eksik zorunlu model ve başarısız assert süreç kodunu başarısız yapsın.

### [ ] A1 — TAB panosunu kurtar

**Dosyalar** scripts/ui/evidence_board.gd, scripts/game/case_4b_main.gd, scripts/core/case_data.gd, scripts/core/case_state.gd. Önce mevcut beş sekmeyi yaşat. Görsel temayı F aşamasına bırak.

1. _build_ui içinde kök, bg ve margin için anchor ile offset'i birlikte kur. Doğrudan CanvasLayer altındaki kökü ebeveyne eklendikten sonra set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT) ile ayarla. Aynısını düz Control altındaki arka plan ve MarginContainer'a, eklendikten sonra uygula. Container'ın yönettiği çocuklarda elle size/position yazma. TabContainer zaten dikey EXPAND_FILL alıyor. Aynı satırı ekleyip bitirme.
2. Bir sonraki karede kök, bg, margin, VBox, TabContainer, aktif tab ve cork_panel için get_global_rect ve minimum boyutu kaydet. İlk küçülen ebeveyni düzelt. Ekran boyutu değişiminde taşmayı yeniden hesapla. Kök hâlâ sıfırsa CanvasLayer altında tek tam ekran OverlayRoot oluştur, yalnız panoyu önce oraya taşı. Sabit 1920×1080 atama.
3. Başlık ve araç çubuğu altında solda kırpılan bir görünüm, içinde gerçek çalışma alanı, sağda 280–340 mantıksal piksel detay paneli oluştur. 1100 altında detay çekmeceye dönüşsün. Toolbar için HFlowContainer veya ikincil eylem menüsü kullan. Arka plan opaklığı yüksek ve mouse_filter STOP, dekoratif çocuklar IGNORE olsun. Kartın tıklanabilir alanı başlıkla sınırlı kalmasın.
4. BoardViewport altında düz Control BoardWorld, onun içinde çizgiler ve kartlar. Dünya en az 1200×760, taşan kartların birleşimi + 64 px pay kadar büyüsün. İlk açılışta sığdır. Okunabilirlik sınırının altına inerse kaydırma ve “kartı göster” kullan. Çizgi uçlarını aynı yerel uzayda gerçek kart merkezinden hesapla. Önceki 540 ve 740 başlangıçlı 205 px geniş kartlar çakışıyor. Düzenleyicide ölçülen genişlik + 20 px boşluk bırak.
5. _on_card_gui_input içindeki ekran boyutuna clamp'i kaldır. Girişte dünya konumu = BoardWorld.get_global_transform_with_canvas().affine_inverse() * viewport_fare_konumu. Basışta kartla farkı sakla. Sürüklerken aynı dönüşümü kullan. Bırakınca bir kez pin_card. Fare tekerinde işaretçi altındaki dünya noktası sabit kalsın. Orta tuş veya boşluk + sürükle kaydırsın. Pencere odağı kaybında sürüklemeyi temizle.
6. _rebuild_suspects içindeki s["name"] her vakada yok. Eğitim ve Röle name_key, 4B dahil diğerleri name taşıyor. CaseData'da tek display_name yordamı yap. Çeviri varsa name_key, sonra name, son çare yerelleştirilmiş bilinmeyen kişi. İkisi de yoksa doğrulayıcı vaka ve kimliği raporlasın. role_key, statement_key, alibi_key ve sorgu ekranını aynı şekilde denetle.
7. rebuild_all her keşifte not yazısını, kaydırmayı, seçimi ve bağlantı başlangıcını kaybetmesin. Kartları ID ile güncelle. Eski düğümler queue_free beklerken aynı isimle yenilerini kurma. Silinen notun bağlantı ve seçimini de temizle. Not ID'sini dizi boyundan türetme. Ortadaki not silinince tekrar eden kimlik oluşabilir.

**Kabul** 1280×720'de tam ekran kök, en az 400 mantıksal piksel pano yüksekliği, on kartın her birine erişim. 0,6/1/1,6 zoom altında sürükleme, çizgi ve yeniden yüklemede konum farkı ≤2 px. Beş vakanın tüm sekmelerinde TR/EN hata yok. Sekme açıldı testi tek başına yetmez.

### [ ] A2 — İlk üç rahatsızlığı hemen durdur

- scripts/world/interactable.gd içinde geçici güvenli düzeltme olarak aralık açısını signf(open_angle_deg) * minf(absf(peek_angle_deg), absf(open_angle_deg)) hesapla. Aralıktan tam açmaya kalan mesafeyle orantılı süre ver. Sıfıra sıçrama yapma. B2'de fizik motorunu kurarken bu geçici tween'i tamamen kaldır.
- scripts/core/tension_director.gd::_finish_surge ve scripts/player/fps_controller.gd::_on_surge_resolved içindeki sabit konum, yaw ve pitch yazımlarını birlikte kaldır. case_state.gd::_act_resolve_surge sonucunda teleported_hallway yanlış olmalı. Hem elle resolve hem süre sonu yolunu dene. Bayılma metnini TR/EN'de “Sinyal kesildi. Kayıt korunuyor.” şeklinde güncelle. Efekt sırasında kontrolü kalıcı kilitleme.
- apartment_4b.gd içindeki vintage_telephone_wall_clock (1.14,1.56,0.20) salon açıklığının içinde. Duvara bağlı güvenli yer bulunana kadar kaldır. Girişte valizi, salon geçişindeki ArmChair_01'i ve banyo girişindeki sandığı tek tek gizleyip çarpışmayı da kapatarak rotayı karşılaştır. Engel olanı yeniden konumlandır. Tüm mobilya çarpışmalarını topluca kapatma.
- **Kabul** her iki işaret için 0 → ±20 → ±88 boyunca açı mutlak değeri azalmıyor. Bayılma sonunda sabit oyuncunun konumu ≤1 cm değişiyor, yön ve delil korunuyor. 4B kapısından çalışma odasına takılmadan yürünebiliyor.

## 3. B — Dünyanın verdiği sözü tutması

### [ ] B1 — Durum, kayıt ve sahne açılış sırası
- [x] 4B için ilk fizik adımında kayıtlı ayak konumu zemin ve kapsülle sınanır. Engel varsa aynı odadaki en yakın geçerli Recovery marker seçilir, konum ve sebep recovery_info alanına yazılır. Yerleşim değişiminde yatak içi kayıt BedroomWest noktasına döndü. Pitch ve çömelme kayıtlı, eski kayıtlarda varsayılan nötr. `tools/test_resume.sh` 0 hata.
- [x] B1a · GameSession, SaveManager, CaseState, ana sahne ve menüler. Yeni oyunda sahanlık, devam ve elle yüklemede kayıtlı konum ve yön. Kayıttan hemen önce canlı poz. Hatalı devam aktif oturumu değiştirmeden TR/EN yuva seçicisini açar. Gelecek sürüm ve başka vaka için eski yedeğe dönme. Bozuk ana dosyayı sağlam yedeğe taşımadan atomik değiştir.
- [x] B1a · bash tools/test_resume.sh geçici profilde 15 hata → 0. Bozuk iki dosya, sağlam yedek, eksik kayıt, sürüm, yanlış vaka, konum, menü ve elle yuva. 397 test ve beş harita geçti.
- [x] B1b · SaveMigrations.v1_to_v2 eski kapı ve çekmece bool değerlerini uç konumlara dönüştürür. CaseState.mechanisms tek kaynaktır. Interactable bağlandıktan sonra gerçek açıklığı uygular, hedefe kalan hareketi fizik sorgusuyla sürdürür. is_door_open ve is_drawer_open eski komut hedefini ifade eder. bash tools/test_resume.sh içinde −20° giriş kanadı, hareketli orta ray, fiş ve v1 geçişi 5 hata → 0. 397 test geçti.
- [ ] B1c · Gerçek mobilyayla engel, yeniden bağlama ve kapanma eşiği, kurtarma noktaları, ağ snapshot ve cihaz görüntüsü açık.

**Sorun.** FPSController._sync_from_session kayıtlı pozu okuyor. Case4BMain._ready oyuncuyu ekledikten sonra tekrar get_spawn_position atıyor. Interactable._ready açık kayıt gördüğünde pivot henüz bind_pivot ile bağlanmamış olabiliyor. Hareketli parçaların kayıtla ayrışması beklenebilir. GameSession.continue_saved_case yükleyemediğinde sessizce yeni vaka başlatıyor.

**Yapılacak sıra**

1. scripts/core/game_session.gd içinde başlangıç nedenini NEW, CONTINUE, MANUAL_SLOT, NETWORK_SNAPSHOT olarak açıkça taşı. Kayıt yok, bozuk, başka vakaya ait ve desteklenmeyen sürüm sonuçlarını ayır. Başarısız devam işleminde orijinal dosyayı veya yedeğini ezme, kullanıcıya kayıt seçici göster.
2. Önce CaseData ve CaseState, sonra oda ve mekanizmalar, sonra bağlama, sonra durum uygulama, sonra oyuncu pozu, en son input. restore_from_state(silent=true) idempotent olsun. Ses, animasyon, başarı, ikinci keşif ve otomatik kayıt üretmesin. Bağlama tamamlanana kadar oyuncu hareketi kapalı. Oyun içi yükleme ve ilk açılış aynı yolu kullansın.
3. CaseState.SERIALIZATION_VERSION şu an 1 ve deserialize tam eşitlik arıyor. scripts/core/save_migrations.gd içinde kaydın derin kopyasına v1_to_v2 uygula. Dosyanın version alanıyla vaka JSON schema_version farklıdır. Eski doors[did] bool değerlerini 0.0/1.0 ilerlemeye dönüştür. drawers için aynısı. Eski kayıtta aralık bilgisi yoksa uydurma. Var olan kanıtları doğrulanmış kabul et. Fotoğraflar, notlar, rozetler, rapor, süre ve profil kaybolmasın.
4. Yeni mekanizma verisi örneği aşağıda. Kararlı kimlik kullan. Düğüm yolu veya bellekteki instance_id kaydetme. Eski is_door_open ve is_drawer_open sorgularını yeni veriden türet. İki sözlüğe ayrı ayrı yazma. Eski set_door_open eylemini adaptör üzerinden aynı hedefe çevir.

```json
{
  "version": 2,
  "case_id": "case_01_4b",
  "layout_revision": 2,
  "mechanisms": {
    "door_entry_4b": {"progress": 0.22727, "target": 0.22727, "revision": 4},
    "drawer_commode": {"progress": 0.79, "target": 1.0, "revision": 8}
  },
  "observations": {"clock_living": true},
  "story_flags": {"first_echo_heard": true}
}
```

5. Örnek kısmi kayıttır. Tam kayıtta mevcut alanlar korunur. Yüklemede son güvenli progress uygulanır. Hedef farklıysa fizik kontrolünden sonra sessizce sürdür. Eski düzenin kayıtlı noktası duvar içindeyse aynı odadaki en yakın geçerli Recovery marker'ını seç. Önce zemin ve kapsül boşluğunu doğrula. Sahanlık yalnız yeni oyunda veya geçerli başka nokta kalmadığında. Düzeltme nedenini kaydet.
6. SaveManager._write_atomic_text ve yedekten okuma yolunu koru. Pozu manuel kayıt ve menüye çıkış öncesi gerçekten oyuncudan al. Otomatik kaydı bulgu doğrulama, önemli mekanizma duruşu ve final öncesine bağla. Yakın olayları birleştir. Fotoğraf yazımı tamamlanmamışsa kayda geçersiz yol ekleme. Aynı isimli vakalar arasında dosya karışmasın.
7. **Test** v1 örneğini içe al → açık kapıdan bak → çekmeceyi kapat → not ekle → v2 kaydet → uygulamayı yeniden başlat. Bozuk ana JSON + sağlam yedek, iki bozuk dosya, gelecekteki sürüm ve yanlış vaka kimliği. Hiçbirinde fark ettirmeden yeni oyun başlatma. Aynı snapshot iki kere uygulanınca ses sayısı sıfır ve durum aynı.

### [ ] B2 — Kapı için tek hareket denetleyicisi

**Hedef his.** Oyuncu kolu indirir, aralıktan bakar, aynı yönde itmeye devam eder. Kapı ayağına değerse durur. Oyuncu çekildiğinde beklenmedik şekilde üzerine fırlamaz.

- Yeni scenes/props/hinged_door.tscn ve scripts/world/hinged_door.gd. DoorRoot sabit kasa, HingeOrigin referans Marker3D, Leaf bir AnimatableBody3D. Leaf orijini menteşede. Altında LeafMesh, LeafShape, HandleFront/Back, AudioStreamPlayer3D ve etkileşim noktaları. Kanat merkezi menteşeden yerel genişliğin yarısı uzakta. Bütün prefabları aynı yerel +X genişlik, +Y yukarı, +Z ön yüzle hazırla. Dünya yönü için DoorRoot'u döndür. Eksi ölçek verme.
- Eski Interactable bir StaticBody3D. Onu hareketli gövde altında ikinci fizik gövdesi olarak bırakma. Hedef çözümleyiciye etkileşim bileşeni kaydı ekle. Leaf'in kendisi world | interactable katmanında çalışabilir. Eski sabit hedefleri adaptörle tanı. Ses perdeleme de aynı LeafShape'i görsün. Kasa çarpışması açıklığı doldurmasın.
- **Tek serbestlik derecesi.** p ∈ [0,1]. Açı = signed_open_deg × p. Aralık p = min(20 / abs(signed_open_deg), 1). Yön bir defa sahnede seçilir. Sıfır açıyı yapılandırma hatası say. Oyuncunun baktığı yüz ilerleyen hareketin işaretini değiştiremez. Transform3D tween, fizik yazımı ve AnimationPlayer aynı property'yi sürmesin.

| Mevcut durum | Normal E | Sessiz eylem | Fizik engeli |
|---|---|---|---|
| Kapalı | Tam aç | Arala | Güvenli noktada dur |
| Aralık | Aynı yönde tam aç | Kapat | Temas öncesinde dur |
| Açık | Kapat | Sessizce aralığa getir | Üzerine kapatma |
| Hareketli | Bir kez frenle, sonra ters hedef | Aralık hedefi | Hızı sıfırla |
| Engelli | Engel kalktıysa önceki hedefi sürdür | Güvenli geri yön | İpucunu bir kez göster |
| Kilitli | Sebep ve kol sesi | Aynı | Kanat hareket etmez |

- scripts/player/fps_controller.gd::try_interact içindeki sprint + E ilişkisini ayrı yeniden atanabilir quiet_interact eylemine taşı. Eski Shift+E varsayılanını koru. Bir basışta tek komut, echo yok. Aynı anda E ile Shift+E gönderme. Aralıkta “Tam aç” ve “Sessizce kapat” göster.
- _physics_process içinde açısal hız için ilk ayar normal 100°/s, sessiz 28°/s, ivme 300°/s². Kalan açı d, durma hızı sqrt(2*a*d). Hedef hız = yön × min(v_max, durma hızı). move_toward ile ivmeyi sınırla. Son adımı hedefte bitir. 0,15° altında ve hız düşükken sabitle. Aralıktan tam açılırken kapalı poza dönme. Düşük FPS'de aynı fizik saatini kullan.
- Her önerilen dönüşü küçük açısal parçalara böl. Uç yarıçapı 0,9 m ise 1° yaklaşık 1,57 cm yay yapar. İlk sınır 1°, kritik geçişte 0,5°. Her adımda PhysicsShapeQueryParameters3D ile **aday kanat merkezinin dünya transformunu** ve BoxShape3D'yi sorgula. Kendi RID'ini ve fiziksel olmayan tetikleyicileri dışla. Oyuncu, dünya ve taşınabilir nesneleri dahil et. Dönüşü yalnız doğrusal cast_motion ile kontrol etme. En son boş pozu kullan. Kasa ve zeminle sürekli temas varsa geometri toleransını düzelt.
- Basit akış aşağıdadır. Bu sözde kod doğrudan yapıştırılacak GDScript değildir.

```text
istek geldiğinde hedefi doğrula ve hareket kimliğini artır
her fizik adımında
    hız ve önerilen açı hesapla
    güvenli = geçerli açı
    açıyı alt adımlarla tara
        engel varsa hızı sıfırla, engelli işaretle ve taramayı bitir
        güvenli = aday
    Leaf dönüşünü kapalı referans ve güvenli açıdan kur
    gerçek ilerlemeyi kaydet
    ilk hareket, aralık, duruş ve mandal eşiklerinde birer olay gönder
```

- Kapı sesi kol, mandal, kanat gıcırtısı ve kasaya oturma olarak ayrılır. Kol pivotu için AnimationPlayer ile 0→−22°→0 yaklaşık 0,22 sn. Kanat hareketi onay almadan açık sesi çalma. door_slam aynı mekanizma kuyruğundan geçsin. Ana rotada oyuncuyu kilitleyecekse yalnız uzaktan ses ver.
- **Kabul** beş kapı × iki yüz × aç/arala/kapat × güç açık/kapalı. E'yi saniyede 8 kez dene. İki oyuncu arasında, sandalye önünde, eşikte çömelirken ve 30/60/120 görüntü FPS'inde test et. Görünen kenar ile collider farkı ≤1 cm. Oyuncu itilip duvarın içine girmiyor. Kapalı kapının arkasındaki sesi Occluded hattında tekrar doğrula.

### [ ] B3 — Çekmecenin gerçekten açılması

**Mevcut modeli kullan.** Yerel assets/models/GothicCommode_01/GothicCommode_01_1k.gltf içinde dört mesh var. Ana gövde ve üç ayrı parça. Dosyadaki ölçek uygulanmadan önceki değerler aşağıda. İçe aktarılan düğüm adlarını çalışırken doğrula.

| Alt parça | Yerel merkez/pivot Y | Derinlik | Görev |
|---|---:|---:|---|
| GothicCommode_01_door01 | 0,987 m | 0,540 m | Üst, kalem izi |
| GothicCommode_01_door02 | 0,667 m | 0,550 m | Orta, drawer_commode ve fiş |
| GothicCommode_01_door03 | 0,356 m | 0,550 m | Alt, boş dosya kılıfı |

1. scripts/world/apartment_4b.gd içindeki ayrı CommodeDrawerPivot ve bağımsız dünya koordinatını kaldır. scenes/props/evidence_commode.tscn içinde model kökü, tüm çekmece sürgüleri ve üst yüzey marker'ları birlikte dursun. Model yüklenince parça isimlerini sözlükle eşle. Birden fazla eşleşme varsa doğrulamayı durdur. Orijinal kaynak glTF'yi değiştirme.
2. Her parçanın kapalı dönüşümünü sakla. Yeni RailBody (AnimatableBody3D) altına reparent(..., true) ile taşı veya ilk kurulumda yerel referans matrisini hesapla. Eski konumda ikinci çekmece kalmasın. Hareket yerel +Z yönünde, şimdiki −90° Y dönüşüyle dünya −X yönünde olmalı. Modelin gerçek ön yüzünü bir kez gözle doğrula. Gövde ölçeğini iki kez uygulama.
3. Kullanılabilir ray boyu = ölçülmüş derinlik × 0,68, gövde dışında kalacak emniyet payıyla sınırla. Ham orta parçada yaklaşık 37 cm. Süre açılış 0,50–0,65 sn, kapanış 0,40–0,55 sn. B2'nin normalize hareketini doğrusal uygula. Çekmece önü ve kutusu için basit şekiller. Gövdenin tek kapalı kutu collider'ını iki yan, arka ve tabana ayır. Çekmece kendi dolabına çarpıp kilitlenmesin. Oyuncu bacağı ve sandalye engel olabilsin.
4. Gerçek iç tabana ReceiptSocket yerleştir. Fişin kâğıt mesh'i, ön yazısı, inceleme hedefi ve etkileşim şekli aynı marker'a bağlı. Kapalıyken görünmez ışıldama ve ray hedefi yok. Açıklık ≥%65 ve görüş hattı varsa etkinleştir. Kapanırken <%55'te kapat. _on_drawer_changed yalnız hedef bool'una bakarak katmanı anında açmasın. Yüklemede eşikleri gerçek progress üzerinden kur.
5. Modelle birlikte iç kutu yoksa Blender'da 6–10 mm ahşap taban ve iki yanlık ekle. Boşluk ve kulp deliğini koru. Kaynak varlık eksikse testte açıkça eksik bildir. Yayında görünmez çekmeceye geri dönme. Üst ve altı da açılır yap. Birinde yırtılmış etiket izi, diğerinde makbuzla aynı dükkânın boş zarfı olsun. Bunlardan sahte zorunlu kanıt üretme.
6. **Kabul** yandan ve önden %0/25/70/100 görüntü. Orta mesh ve fiş dünya konumları aynı mesafe hareket ediyor. Diğerleri sabit. Açılış sırasında kapanma, fişi okurken kapanma isteği, açık kaydı geri yükleme ve iki istemcinin aynı anda denemesi test edilsin. Kâğıdı görmeden “kanıt bulundu” yok.

### [ ] B4 — Hedef seçme, yürüyüş ve nesne fiziği

- [x] İlk temas 1|2, oyuncu hariç, ±1,95° dört yardımcı ışın. Kapı/çekmece/evrak/tuz için temas menzili, fiş önceliği, hedef değişiminde 80 ms ve E için fizik adımında doğrulama. Omuz üstü kapsül, 1,65/2,85/0,95 m/sn ve 85° sınırı. `tests/contact_probe.gd` duvar, eski komut, dar hedef, baş boşluğu ve menzilleri denetler.

- FPSController.interact_ray şu an 2,65 m ve mask=2. Dünya katmanı 1 olan duvarları görmeme riski var. İlk geçişte kamera merkezinden 1 | 2 maskeli en yakın vuruşu al. Oyuncunun RID'ini dışla. Dünya önce gelirse arkasındaki hedefe ulaşma. İkinci geçişte küçük hedefler için en fazla 2° koni içinde 3–5 örnek kullan. Her aday için gerçek görüş hattını yeniden denetle. Salt merkez mesafesiyle seçme.
- Dokunma mesafesi kapı 1,7 m, çekmece 1,35 m, evrak 1,55 m başlangıç değeri. Ayaktayken zemindeki tuz için ayrı inceleme mesafesi tanımla. UV ve fotoğraf menzili farklı. Hedef mesafesini pivot yerine temas noktasından al. Küçük etkileşim yüzeylerini görünür ön yüzün birkaç mm önüne koy. E basıldığı fizik adımında hedefi tekrar doğrula.
- Kapı aralığından görülen nesne fotoğraflanabilir. Kolun uzanamayacağı taraftaki çekmece açılamaz. Aynı anda kol ve fiş hedeflenirse açık çekmecede görünen fiş öncelikli. Hedef geçişinde 80 ms tutarlılık kullan, engel girince anında sil. İstem, vurgulama, ses ve komut aynı target_id'den beslensin.
- Mevcut CharacterBody3D yarıçapı 0,30 m. Duvara sürtünmeyi düzeltmek için kapsülü iğne kadar küçültme. Yürüme 1,65 m/s, hızlı 2,85, çömelme 0,95 başlangıç. Hıza 0,16 sn'de çık, 0,12 sn'de dur. Çapraz yönü normalize et. Hızdan bağımsız fare dönüşü, azami ±85° pitch. Baş salınımını ivmeye ve zemine bağla. Durunca özgün pozuna dön.
- Ayağa kalkmada tek tavan rayı yerine hedef boydaki kapsülü oyuncu tabanına göre yerleştirip intersect_shape ile boşluk ara. Zıplama şartı koyma. Halı/süpürgelik dekoratif, eşik 2 cm altı geçilebilir. Kamera duvara giriyorsa baş ofsetini kapsül içi sınırla. Fenerin kaynağı duvarın ötesine taşmasın.
- Büyük dolap, masa ve koltuk sabit. Kapı/sürgü kontrollü. Yalnız hikâyesi olan küçük prop fiziksel. İlk sürümde 2–3 hafif nesne yeter. RigidBody3D için basit dışbükey şekil, uyku, yüksek hızda CCD, hızla eşlenen temas sesi ve tekrar bekleme süresi kullan. Vazgeçilmez nesne düşerse son güvenli yuvasına dönsün. Fırlatılan kutu tek çıkışı kapatamasın.
- İnceleme sırasında nesnenin kopyasını SubViewport'ta göster. Dünyadakini kalıcı silme. Nesne merkezini birleşik sınırdan bul, kamerayı nesne yarıçapı ve görüş açısına göre yerleştir. Sağ tık döndür, teker yakınlaştır, sıfırla, ESC dön. Kamera dönüşü dünya oyuncusuna sızmasın. Her model için başlangıç yüzü ve yakın plan noktası ayrı.
- **Kabul** duvar, cam, açık ve kapalı kanat, dolap yanı, masa altı ve yatak kenarı için pozitif/negatif hedef testleri. Hareketi bırakınca kayma yok. Alçak masa altında ayağa kalkma, merdivensiz kapı eşiği, düşük FPS ve UI açarken basılı kalan tuşlar denenmiş olsun.

## 4. C — Daireyi yeniden kurma

### [ ] C1 — Kodla saçılmış koordinatlardan düzenlenebilir odalara

- [x] 109 yerleşim artık scenes/world/4b altındaki altı sahnede. AssetSlot ve RoomShell editörde model ve zemin gösterir. RoomDefinition taban, tavan, ayak sesi, kapı komşuluğu, oda etiketi, ipucu ve kroki sınırlarını paylaşır. Betikteki eski eşya üretimi kaldırıldı. Masa 40 cm taşındığında üç hedef, EMF, ses ve lamba birlikte hareket etti. Kimlikler ve oda boyutları CI denetiminde. 4B kontrolünde 109/109, paket testinde 89/89 model, rota hatası yok.
- [ ] Ortak duvarların iki yüzünü ayır, kalan sabit ses ve ışık noktalarını bağla, editörde kontrol et.

- [x] Oda hacimlerinin XZ sınırı ve yükseklik kontrolü, landing/unknown, 12 cm + 150 ms eşik kararlılığı. Sahanlıkta süre akarken gerilim birikmez. Aktif dalga devam eder. Batı çalışma köşesi artık banyo sayılmaz. 398 test ve kayıt deneyi geçti.

Mevcut scenes/world/apartment_4b.tscn yalnız bir kök ve betik içeriyor. apartment_4b.gd yaklaşık 1.400 satırda mimari, yerleşim, delil, ışık ve ses üretiyor. Görsel kompozisyonu görmek için her defasında oyunu çalıştırmak gerekiyor. Karar, editörde açılabilen gerçek oda sahnelerine kademeli geçiş.

- scenes/world/4b altında landing, hallway, living_room, study, bathroom ve bedroom .tscn dosyaları kur. Her birinde Shell, FixedProps, Mechanisms, EvidenceSockets, Lighting, Audio, RoomVolume ve QA adlı gruplar kullan. Ortak duvar ve kapı bir kere üretilecek. İki oda tarafından paylaşılan duvarın tek sahibi ApartmentShell olsun. İki yüz için ayrı materyal yüzeyleri, tek çarpışma.
- İlk önce **çalışma odası**. Eski üreticide yalnız bu odanın prop ve hedeflerini bayrakla devre dışı bırak. Eski ve yeni aynı anda oluşmasın. Kamerayı kilitle, masa-radyo-fiş akışını doğrula. Ardından hol + sahanlık, salon, yatak, banyo. Son odadan sonra bayrağı ve eski üretimi sil. Apartment4B dış API'si ve interactables kayıt defteri geçiş boyunca çalışsın.
- Her prop için kalıcı placement_id, asset_id, parent_socket, yerel transform, gerçek ölçü, collision_profile, supports ve isteğe bağlı clue_id tut. Örnek study.desk.radio → study.desk.top.radio. Aynı modelin iki örneği aynı placement_id olamaz. Bir kanıtın iki fiziksel kaynağı varsa kaynak kimlikleri farklı, kanıt kimliği ortak.
- Godot editöründe marker'ları ve destek yüzeyini yerleştir. Odanın gerçek sınırını ve bağlantılarını RoomDefinition kaynağında tut. Oda JSON size_m, BlueprintMapOverlay._get_room_rects, DispatchHintService içindeki z>2.30, hava sıcaklığı, ayak izleri, ses, fog, spawn ve yansıma hacimlerini buna bağla. Eski koordinatı aramak için git grep ile 4.35, −4.45, 2.25 ve 3.85 kullan. Fotoğraf silüeti, EMF ve UV işaretlerini nesnenin çocuklarına taşı.
- get_room_id_at içinde x<−1.25 tüm sol alanı banyo sayıyor. Bunun yerine yerel hacim testi kullan. Eşikte 10–15 cm histerezis ve 0,15 sn kararlılık. Oda dışını unknown olarak döndür. landing ayrı room_id olsun. Sahanlıkta gerilim birikmesin. Kapı aralığında HUD adı ve ses bus'ı saniyede defalarca değişmesin.
- **Kabul** masa editörde 40 cm taşındığında radyo, düğme, ses kaynağı, notlar ve delil hedefleri beraber taşınıyor. Ana sahne dışında oda tek başına incelenebiliyor. Geçersiz ve tekrar eden ID'leri build durduruyor.

### [ ] C2 — Varlığa doğru ölçek ve temas kazandır

**Kod sorunu.** AssetSlot._compute_aabb alt mesh'lerin ham yerel kutularını birleştiriyor. Farklı konum, dönüş ve ölçeklerdeki kutular aynı uzayda değil. _add_collision_for_bounds merkez için box.position yerine varsayılan sıfırı kullanıyor. _fit_to_expected_bounds kök ölçeğini tekrar yazabiliyor. Tek başına fit_scale_to_expected=true açmak uygun değil.

1. Birimi metre yap. Blender dışa aktarımında doğru eksen ve uygulanmış ölçeği 1 m referans küpüyle sınayıp varlık başına kalibrasyon kaydı oluştur. tools/calibrate_assets.gd ile çalışma zamanında aynı ortak yardımcıyı kullan. Taban, duvar arkası, tavan ve özel pivot modlarını ayır.
2. Yeni scripts/world/model_bounds.gd içinde her MeshInstance3D'nin sekiz AABB köşesini ortak slot uzayına taşı. Aşağıdaki yordam ağaçta ve global dönüşümleri hazır düğümler içindir. Editörde ağaç dışındaysa kökten yerel Transform3D zincirini çarp. Önceki çizim yardımcılarını ve collider'ları sayma.

```gdscript
static func bounds_in_slot(slot: Node3D, meshes: Array[MeshInstance3D]) -> AABB:
    var started := false
    var result := AABB()
    for mi in meshes:
        if mi.mesh == null:
            continue
        var rel := slot.global_transform.affine_inverse() * mi.global_transform
        var box := mi.get_aabb()
        for index in range(8):
            var point := rel * box.get_endpoint(index)
            if not started:
                result = AABB(point, Vector3.ZERO)
                started = true
            else:
                result = result.expand(point)
    return result
```

3. Boş kutuyu hata olarak işle. Kalibrasyon önce, tekdüze düzeltme ikinci, nihai ölçüm üçüncü. Yassı evrakta Y'yi referans alma. Ölçek politikası metre cinsinden gerçek boy, seçili eksene sığdır veya belirli zarfı aşma olsun. Mobilya en/boy oranını ayrı ayrı esnetme. Zemin için alt Y'yi sıfırla, duvarda arka düzlemi oturt, sarkıtta üst bağlantıyı kullan.
4. Collider slot uzayındaysa merkeze result.get_center() ve boyuta result.size ver. Ölçeklenmiş model altına ikinci kez koyma. Masa dört ayak + tabla, yatak kenar ve şilte, kitaplık iki yan ve raf, sandalye oturak ve sırt. Oyuncuya pürüzsüz kaba zarf ile inceleme rayına gerçek delik gerekiyorsa iki ayrı maske kullan. Duvarı delip yatak altına bakmaya izin verme.
5. _spawn_slot sonrasında gelişigüzel .scale=0.26 veya .rotation_degrees.x=90 yazılan büyüteç gibi nesneleri profil içine taşı. Geniş nesne yerleşimi için sadece AABB merkezine ray yetmez. Yerel destek çokgeninde taban köşeleri + merkez projeksiyonunu kontrol et. Küçük kâğıt tabanının en az %95'i masa üzerinde olsun. Çerçeve/ayak gibi istisnaların temas noktalarını elle işaretle. Kulp ve bilerek sarkan örtü için açıklamalı tolerans tut.
6. Gerçek dosya gelmeden guide box ile geçen geometri testi ayrı raporlansın. 4B yayınında kritik ve görünür tüm AssetSlot.loaded_real_asset değerleri true. Eksik model adı, beklenen kaynak yolu, oda ve placement_id raporda. İçerik güncellendiğinde _missing_cache ve kalibrasyon önbelleğini geçersizleştir.

**Sınama** kökten 90° çevrilmiş iki alt mesh, merkezden kaçık pivot, 0,5 ölçek, boş model, çok parçalı şifonyer, duvar saati, tavan lambası. Referans ölçüye göre sapma büyük mobilyada %3, hassas temas yüzeyinde 3 mm başlangıç eşiği. Sanatsal istisnayı kayıt altına al.

### [ ] C3 — Yeni kat planı ve insan ölçeği

- [x] Salon kuzey duvarında 1,80 m mutfak. Blender kaynağı tools/model_karasu_kitchen.py, model assets/original/karasu_kitchen.glb. Sol evye altında gider ve iki besleme döşemeden yükseliyor. Sağ uçta sıva üstü elektrik borusu, priz ve tek ocak var. Dolap altı ışık sigortaya bağlı. TV ve ses kaynağı kapının batısındaki dolaba alındı. İkinci vitrin ve fazlalıklar çıkarıldı. 104/104 harici model yerleşimi ve iki yerel Blender modeli. tests/kitchen_probe.gd ve docs/4b/mutfak.webp.
- [ ] Kalan kat planı ve geçiş genişlikleri için C3 kabulü açık. Geçişteki duvar çıtaları yatak kapısı ve pencere açıklıklarında kesildi.

Ortak koordinat +Y yukarı, −Z pencerelere doğru. İlk beyaz kutu çalışmasında mevcut bağlantıları koru. Önce doğru ölçekli mobilya ve oyuncuyla dolaş. 2,8 m tavanı otomatik olarak yükseltme. Karanlık tavan, büyük avize, dar FOV ve geçişe konan mobilya alçaklık hissini büyütüyor. Alternatif tavanı 2,95 m ile aynı açıdan karşılaştır.

| Alan | İlk deneme iç ölçüsü | Oyuncu rotası ve boş bırakılacak yer | Odak |
|---|---|---|---|
| Sahanlık | 4,2 × 3,0 m | Kapı önünde 1,5 m derin yaklaşma. Merdiven dönüşü veya korkuluk ile dışarı devam hissi. | Hasarlı kilit, kapı numarası |
| Antre | 2,6 × 4,6 m | Merkezde ≥1,10 m serbest şerit. Duvara 28 cm sığ konsol. | Sigorta ve eşik |
| Salon | 5,1 × 4,6 m | Girişten yatak odasına ≥1 m ve pencereye ikinci dönüş | 03:14 saati |
| Çalışma | 4,2 × 3,8 m | Sandalye arkasında ≥90 cm, açık sürgünün önünde ≥80 cm | Radyo ve şifonyer |
| Yatak | 4,1 × 4,0 m | Yatak solunda ≥90 cm ve ayağında ≥1 m, açık kapıdan yürünebilir | Çalar saat, saklama izi |
| Banyo | 2,5 × 3,1 m | Lavabo önünde ≥95 cm. Kapı ile duş kesişmez. | Ayna ve ıslak kupür |

Bunlar birbirinden bağımsız kutu üretim koordinatları değildir. Ortak yüzleri ve duvar kalınlığını tek planda hizala. Hol kuzeyde çalışma, batıda banyo, doğuda salon, güneyde sahanlık ile bağlı. Salonun kuzeyinden yatak odasına geç. Arada kalan girintileri gömme dolap veya tesisat boşluğu olarak çöz. Mutfaksız daire hissini gidermek için salonda TV yanındaki gereksiz ikinci vitrini kaldır. Aynı duvara 1,8–2,2 m düz mini mutfak, küçük evye, fincan ve tek ocak koy. Su ve elektrik tesisatının makul güzergâhını çiz. Yeni kilit veya zorunlu bulmaca ekleme.

- Kasadan sonra net açıklığı ölç. Başlangıç DOOR_W=0,96 ve kanat 0,88. Geçilebilir açıklık hedefi tam açıkken ≥0,82 m. Kulp ve süpürgeliği de ölç. Kapı yayı ve önündeki bekleme alanı dekor yasak bölgesi. İki kapı açılınca birbirini kesiyorsa menteşe tarafını değiştir. Bir kez seçilen yönü oyuncuya göre tersleme.
- Ölçüleri kilitlemeden önce gri kutuda beş dakika yalnız yürü, dön, eğil ve geri geri çık. Her eşikten içerdeki bir sonraki anlamlı objeyi seçebil. Düzen yanlışsa obje sayısını düşür, hareket hızını artırarak telafi etme.

### [ ] C4 — Oda başına sanat ve hikâye düzeltmeleri

- [x] 4B giriş rotası · Blender kaynağı `tools/model_4b_entry.py`, tek kanada bağlı kabartma 4B, dürbün, posta ağzı ve zorlanmış kilit. Merdiven apliği ortak devrede, ışık camı yalnız bu örneğe ait. İlk karedeki yansımayı azaltmak için kaplama pürüzlülüğü 0,64. Hol iç yüzündeki yelpaze baskısı sıva dokusuyla aşınıyor. İki kemer ve lambrinin 236 parçası üç MultiMesh içinde. `tests/opening_probe.gd` mührün 0/20/88° konumunu, hol ışık katmanını, 1,10 m merkez şeridini ve 84 cm kapı geçişini denetler. Headless sunucusu örnek dönüşleri için birim matris verdiğinden açıklık geometrinin üretildiği matrislerden hesaplanır.
- [x] [Yedi sabit kamerada ilk dakika karşılaştırması](docs/4b/README.md#4b-kapısından-çalışma-masasına) · 5b52bc0 ve c559fae. Her iki çekimde de eksik model yok. Kapı açıldığında holün kenarları hâlâ çok koyu. Fener ve masa lambası ayrı kaydedildi. İki yürüyüş rotasında delillere ulaşıldı.
- [x] D3 · Yağmurlu camda 4,2 m kablo, 16 m karşı cephe ve 67 m uzak yapı katmanları. Oyuncu konumuna göre izdüşüm, salonun iki kanadında ortak koordinat, fırtına ile aydınlanan sıva ve çalışma odasında 13 jaluzi kanadı. f65c8a7 içindeki uzak ışıkların bulanıklığı korunuyor. Dış cephe cam shader’ında, oynanabilir alan değişmedi.
- [x] Sabit açılar için `tools/capture_4b.sh --arrival --profile-views` seçeneği. Her açı için 30 hazırlık ve 180 ölçüm karesi, p95/p99, ortalama FPS ve 60 Hz bütçesini aşan kare sayısı. Sentetik süre dizisi ve boş grafik penceresinde 180 örnekle ölçüm kodu sınandı. Hedef cihazda oyun ölçümü açık.
- [ ] Camı, kapı açıklıklarını ve yakın yüzey parlamasını hedef makinede Forward+ ile karşılaştır. Koğuş avlusunda tel örgünün karanlıkta okunurluğu açık.

- [x] Çalışma odası kuzey duvarında 3,52 m tamir tezgâhı, kablo askıları, parçalık, ölçüm cihazları, makaralı kayıt cihazı ve arşiv. Blender kaynağı tools/model_karasu_lab.py. Elektrik ve fiş osiloskopu besler. Frekans sapması eğriyi değiştirir. Kayıt sırasında iki makara, 19 cm/sn bant hızından ve sarım yarıçaplarından hesaplanan açısal hızla döner. tests/bench_probe.gd ve docs/4b/atolye.webp. Şifonyere giren dizüstü kaldırıldı. Evrak pozlaması D2 masa lambası adımında düzeltildi.

- [x] 4B ornate_mirror_01 modelinin ön camındaki 80 üçgen çerçeveden ayrıldı. Canlı yansıma bu kemere kaplanır. Silüet yalnız fotoğraf katmanında cam düzlemine sabitlendi. UV izi Türkçe ve İngilizce çizgi yazı. Tüm LiveMirror örneklerinde sanal gözden cam sınırlarına asimetrik izdüşüm, arka duvarı kesen yakın düzlem ve görüş dışında render durdurma var. tests/mirror_probe.gd üç ayrı göz konumunda köşe hatasını 1 piksel altında doğruluyor. Görüntüler docs/4b/ayna.webp. Diğer bölüm aynalarında görsel kontrol açık.

- [x] Banyoda raf ile iç içe geçen eşyaları ve sandığı kaldır. 108 × 84 cm emaye tekne, gider, çift vana, yükselen boru, pirinç duş başlığı ve askıda havlu Blender üretimi. Dört oluklu cam yüzeyinde damla ve kireç shaderı var. Sabit kabinin ön sınırı üç Jolt ışınıyla doğrulanır. Görsel docs/4b/dus.webp.
- [x] Görünmeyen kupürün lavabo içindeki tetikleyicisi kaldırıldı. Karasu Postası baskısı tools/print_karasu_news.py ile birlikte geliyor. Su lekesi, kıvrılmış köşe ve yanmış kenarlar shader ile işleniyor. Temas alanı baskıyla aynı EvidenceSockets/Clipping düğümünde. tests/shower_probe.gd bakış hedefini de doğrular. Eğilerek çok yakından bakışta fener tezgâhı aydınlatıyor, baskı karanlık kalabiliyor.

- [x] Yatak doğu duvarına döndü. Yeni komodin, çalar saat ve lambanın ışığı aynı yerleşimi izliyor. Yün örtü tools/drape_karasu_blanket.py ile Blender’da yatak ve zemin üzerinde çevrimdışı hesaplanıyor. Eski kanat yatağa giden yolu kestiği için kapı salona doğru 88° açılır. Paket yerel +Z boyunca batıya çıkar. tests/routes_4b.gd iki kanıt sırasıyla hem indirilen varlıkları hem yedek sahneyi geçti. Görüntüler docs/4b/yatak.webp ve paket.webp.

- [x] Television_01 modelinin 100 köşeli kavisli cam parçasını komşu üçgenlerden ayır, yalnız bu örneğe parazit malzemesi uygula. Öndeki bağımsız düzlem kalktı. Dört saniye sonunda sönme ve TV ses kaynağı tests/kitchen_probe.gd ile doğrulandı. Görüntüler docs/4b/crt.webp.

- [x] Salonun doğu duvarında iki uzun pencere açıldı. 03.14 saati ortadaki duvar parçasının önünde, giriş ekseninde. Kitaplık batıya alındı, oturma alanı ve kilim geçişe yer açıyor. Sandalye yalnız surge darbesiyle salınıp altı saniyede duruyor. İki saatin aktarılan mesh uçları üzerinden akrep 97°, yelkovan 84° ayarlandı. Örnek bazlı cam kaplaması opak kadranı düzeltiyor. tests/dial_probe.gd kontrolü ve iki yürüyüş rotası geçer. İlk köşe yerleşiminde erişim başarısız olduğundan bu düzen seçildi.

- [x] İlk mekân yenilemesi. Karasu girişinde yeşil seramik, pirinç yelpaze ve kademeli söve. Salonun toplanmış perdeleri, yatak odasının uzun açık kumaşı ve çalışma odasının eğri jaluzi kanatları ayrı geometriler. Negatif sinüs üzerinde pow kaynaklı siyah cam bandı giderildi. Sabit kamera karşılaştırmaları [docs/4b](docs/4b/README.md).
- [x] Banyo tezgâhına projeye özgü porselen lavabo, iki vanalı pirinç batarya ve süzgeç eklendi. Kaynak tools/model_karasu_basin.py, GLB depoda.
- [ ] Pencereden görülen çevre, odaların büyük mobilya dağılımı, ışık sızıntıları, temas gölgeleri ve malzeme yaşlandırması üzerinde çalış. RTX üzerinde görüntü ve hız karşılaştırması henüz yok.

| Sahne | Çıkar veya düzelt | Yerine kur | Görsel kabul |
|---|---|---|---|
| Sahanlık | Kapının üzerinde yüzen İngilizce bant, altın gibi ışık saçan tabela, steril kasa | Türkçe olay yeri şeridi bir ucu kopmuş, çıtada levyeyle açılma izi, kararmış 4B plakası, komşu kapısının altından ince sıcak ışık | Polis kapıyı kırdığı hâlde kapı niye tekrar kapalı anlaşılır. Kilit dili bozuk, geçici bant tutuyor. |
| Antre | Havada telefon, üst üste taşınma kutuları, yürüyüşte sürekli tıklanan dekor | Kapı yanındaki duvarda sigorta, konsol üstünde tarihli ihtar, yerde ince bozulmuş tuz izi, askıda tek yağmurluk | Fener olmadan çıkış ve sigorta silüeti okunur. |
| Salon | Aynı boy kitap dizileri, simetrik vazolar, durmadan sallanan sandalye, koltuğun üstünde boş yüzey | Saat kadranını okunur yap, sarkaç sabit. Çay bardağı dibinde halka, radyoya uzanan sökülmüş kablo, karanlık TV camında zayıf yansıma | İlk bakışta saat, ikinci bakışta Mert'in işi anlaşılır. |
| Çalışma | Masa kenarından taşan kâğıt ve şişeler, mobilya içine giren kamera/laptop | Solda dosya, ortada eski tamir defteri, sağda radyo ve görünen priz. Şifonyer üstünde fişle akraba bir zarf. Masa lambası gerçek yüzeyden yükselsin. | Her kanıtın ayrı erişilebilir açısı var. Bir noktadan üç E istemi çıkmıyor. |
| Yatak | Yorgan içinden çıkan çoklu şamdan, yüzen kareler, salonla aynı yastıklar | Yatak kenarından kısmen görünen bez paket. Çekilince tek kararmış pirinç şamdan. Sürtünme izi ve eğik komodin saati. | Ayakta ipucu görülür, eğilince paket seçilir, erişilebilir modda yakın inceleme var. |
| Banyo | Düz tezgâh, dekoratif vazo, beyaz izdüşüm alanları | Evye oyuğu, batarya, gider, sifon, duşa ait buzlu cam ve havlu, kenarı ıslanmış yanık kupür. Ayna çerçevesiyle yansıma yüzeyi eşleşsin. | Kâğıt ile dolap üstü arasında boşluk yok. Ayna üstünde çift cam yok. |

**Mikro ayrıntı kuralı.** Her odada önce bir baskın silüet, iki ikincil anlatı kümesi ve bir boş yüzey. Eşyaların kim tarafından, ne zaman ve neden kullanıldığını bir satırda açıklayamıyorsan kaldır. Kir her yere eşit dağılmasın. Priz çevresinde parmak izi, pencere altında nem, kapı kolunda aşınma, taşınmış nesnenin altında temiz iz. Duvarın yarısını kaplayan aynı lekeyi tekrar etme.

### [ ] C5 — Yerleşim ve erişilebilirlik denetçisi

- [x] 4B `godot --headless --script tools/audit_room_layout.gd -- --strict --grid` JSON ve metin haritası. Beş kapı sırayla, 2° kanat ve 2 cm çekmece taraması, yer kontrolü ve süpürülen 33 cm kapsül ile 10 cm BFS, iki bakış yüksekliği ve ilk temasta hedef. Salon dolabı yatak odası kapısını, yatak çalar saate gidişi kapatıyordu. Gerçek 109 model yerleşimiyle 4 hatadan 0’a, tüm kapılar açık 1867 hücre, orta çekmece açık 1847. Koltukla geçidi tıkayan kontrol yalnız sahanlığa ulaşır. CI yedek kutular, release gerçek varlıklar.
- [ ] Geometri desteği, havadaki nesne, görünür mesh eşleşmesi, çarpışma derinliği ve editör katmanı açık. Denetim kapı kanadına erişimi ölçer, kol geometrisi ayrı test edilecek.

Yeni tools/audit_room_layout.gd ile hem JSON raporu hem editörde açılıp kapanan çizim katmanı yap. Oyuncu sürümünde debug şekilleri yok.

1. Sahne hazır olduktan sonra iki fizik karesi bekle. Benzersiz nesne kimliği, eksik destek, görünür mesh bulunmayan hedef, model boyutu, kapı yayı ve çift collider denetimi yap. Geniş aşamada AABB, yakın adaylarda yönlü kutu veya PhysicsDirectSpaceState3D kullan. Sadece AABB çakıştı diye raf içindeki kitabı hata sayma.
2. Her kanadı 0°, aralık ve tam açık dahil en fazla 2° aralıklarla tara. Her çekmece için 0–100% arası 2 cm adım. Statik ve dinamik engelleri ayır. Çakışmada iki placement_id, oda, açı, poz ve tahmini kesişme derinliğini yaz. Kapı önündeki hareketli nesneyi de ayrı test et.
3. 10 cm XZ ızgarasında 30 cm yarıçap + 3 cm paylı kapsül ve zemin kontrolüyle yürünebilir hücreleri çıkar. Komşular arasında da süpürme yap, çapraz köşeden geçme. Sahanlıktan tüm odalara ve çıkışa BFS. Bütün kapılar açık, tek tek açılış sırası ve çekmece açık durumlarını ayrı sına. Kapalı odanın koluna ulaşmak ve açınca geçmek iki ayrı koşul.
4. Her zorunlu hedefe en az bir erişilebilir hücreden kamera yüksekliği ve menzil içinde engelsiz bakış ara. Eğilme gerektiren hedeflerde iki boyu dene. Görülebilir fakat seçilemez hedef, duvar arkasından seçilebilir hedef ve hedefe bağlı görünür mesh yok durumlarını ayrı raporla.
5. **Olumsuz kontrol** testi gerçekten sınamak için geçici fikstürde koltuğu kapıya, kitabı havaya, fişi kapalı bölmeye yerleştir. Denetçi üçünü yakalamıyorsa kabul etme. Sonra fikstürü sahneden çıkar. Son rapor sıfır zorunlu rota hatası, sıfır görünmez etkileşim, gerekçesiz havada nesne yok.

## 5. D — Görsel hedef, ışık ve ses

### [ ] D1 — Bir sahnenin ışığını ölçerek düzelt

- [x] D1.2 ve D1.6 — PBR cache tüm parametreleri ayırır. Seçili sabit 4B sıvaları ve zeminleri dünya koordinatında, hareketli kapı yerel koordinatta. `tests/material_probe.gd` ve bağımsız PCK testi geçti. Leke hazırlığı giriş ve çıktı özeti denetler, mipmap açar (ilk 9/9, ikinci 0/9).
- [ ] D1.3–5 — Sahanlık, çalışma, salon ve banyoya ilk renk/ölçek geçişi yapıldı. Yakın duvar örneğinde 15.840 pikselde beyaz kırpılması yok fakat fener sınırı belirgin. Yatak ve çalışma duvarları halen aynı renkte. Forward+ decal ve yansıma karşılaştırması gerekli.

Önce sahanlık kapısı ile çalışma masası. Sehpa üstünde beyaz kâğıt, mat siyah gövde, pirinç kulp ve aşınmış ahşabı aynı kareye al. Dört yüzeyin farklı tepki verdiği bir ana kareyi onaylamadan tüm haritalara ayar yayma.

1. scripts/core/graphics_manager.gd, Apartment4B._setup_environment_and_gi ve kameranın Environment/CameraAttributes atamalarını listele. Tek sahibi seç. Grafik kalitesi her değiştiğinde renk yönü ve hikâye ışıkları sıfırlanmasın. Önce auto exposure, glow, SSIL, SSR, volumetrik sis, şimşek, canlı ayna ve gerilim efektlerini ayrı anahtarlarla kapat. Sabit pozlama ve bir ton eşleyiciyle referans al. Sonra bileşenleri tek tek aç.
2. PBRMaterialLoader.get_pbr_material içinde fallback_albedo ile texture_tint'i ayır. Şu anda doku gelince Color.WHITE ve aynı texture_id + uv_scale + triplanar için aynı materyal dönüyor. Cache anahtarına tint, fallback, roughness, normal etkisi ve UV politikasını ekle. Değişken objede materyali duplicate et. Bir kapının vurgusu tüm kapılarda belirmesin.
3. Diffuse renk olarak, normal OpenGL yönünde, ARM veri olarak okunsun. R=AO, G=roughness, B=metallic. Sıvanın metalik değerini test küresinde kontrol et. Normal şiddetini başlangıçta 0,45–0,7 dene. Her duvar yüzeyinde desenin bir metresini işaretleyip gerçek ölçekte karşılaştır. Tüm duvarlara aynı UV sayısını vermek yerine metre başına tekrar kullan. Köşede farkı kapatmak için çıta, derz ve gerçek malzeme geçişi kullan.
4. Duvarlarda renk planı sahanlıkta kirli kireç, antrede soluk gri yeşil, salonda donuk tütün ve ceviz, çalışmada soluk mavi yeşil, yatakta sıcak kırık beyaz, banyoda soğuk küçük seramik. Kırmızı yalnız mühür, kayıt ışığı ve oyuncunun seçtiği bağlantıda. Tam siyah yüzeyleri ve aynı kir yayılımını temizle.
5. Beyaz dikdörtgenleri ayırmak için MoistureDecals grubunu kapatıp aynı görüntüyü al. Sonra ReflectionProbe, UVRevealSurface, fotoğraf katmanı, mirror ve AtmosphereFX'i ayrı ayrı kapatıp karşılaştır. Etkili düğüm bulununca kimliği kaydet. Örneğin Leaking013A banyoda iki kez kullanılıyor. _Color ile _Opacity dosyasının gerçekten eşleştiğini, alfa histogramını ve decal'ın hangi yüzlere düştüğünü kontrol et. Eksik alfa olduğunda opak beyaz yama üretme. Projeksiyon derinliğini sadece hedef yüzeye indir. Yatakta görünen kareleri de aynı deneyle incele.
6. Renk + opaklık birleştirmesini her açılışta milyonlarca GDScript piksel erişimiyle yapmak yerine yeni çevrimdışı hazırlık adımında bir kez RGBA üret, mipmap ile içe aktar. Kaynaklar aynıysa tekrar üretme. Editör ve export aynı import edilmiş Texture2D yolunu kullansın.

**Kabul** aynı doku ile iki tint farklı kalır. Güç kapalı ve UV kapalıyken boş kare görünmez. Sıva, kumaş, metal ve kâğıt aynı ışıkta malzeme olarak ayırt edilir. Ayna ve saydam cam arkasında ters yüz veya titreşim yok.

### [ ] D2 — Fener, güç ve gölge sürekliliği

- [x] Altı odanın gölgesiz aydınlatması ayrı ışık katmanlarında. Eşik iki odaya, taşıyıcı yüzeyler kesiştikleri odalara ait. DynamicShadowManager gerçek gölge atadığında lamba özgün maskesine döner. tests/spill_probe.gd 1 → 3 → 2 → 1 bütçe değişimini, ayna ve fotoğraf katmanlarını sınar. Mesa Compatibility kontrolünde banyo lambasını tek başına açıp koridordaki sızıntı karşılaştırıldı. Hareketli nesnelerin başka bir odaya taşınması henüz kapsam dışı.

- [x] Çalışma masası ışığı glTF ampulünün ekseninden ve boyutundan hesaplanan 51° koniye taşındı. Elektrik kesilince yalnız bu örneğin ampul malzemesi söner. Mat dosya kapağı tools/print_case_folder.py ile üretilir. tests/desk_light_probe.gd ve docs/4b/dosya.webp içinde dört ışık durumu ve pozlama kontrolü var.

- [x] Üç dünya gölgesi + bir fener, sahne üst limiti grafik profilinden bağımsız. 4B geçerli oda, fiziksel olarak %25 üzerinde açık kapı komşusu, uzaklık sırası. 35 cm avantaj ve 0,5 sn kararlılık eşiği. Altı kamera × 3 dünya gölgesi, fener açık. Profil sonrası duvar parlaklığı 0,622, kırpılma %0.
- [x] Beş sahnenin kalite efektlerini ilk yüklemede GraphicsManager uygular. Forward+ seçenekleri uyumluluk modunda kapalı. fps_cap anahtarı, ortam çarpanı ve tekrar uygulama testi `tests/shadow_probe.gd`.
- [ ] Odalar arası gölgesiz ışık sızıntısı ve tam geçiş rotasını güç açık ve kapalı incele.

- [x] Beyaz ve UV LightProfile, tek enerji yazıcısı, merkez ve dört çapraz ışın medyanı, yakın köşe koruması. `tests/lighting_probe.gd` iki FOV × beş mesafe, ince dikme, köşe. 4B Compatibility 800×450 yakın duvar 15.840 piksel, RGB ≥250 oranı %0, çarpan 0,151, ortalama parlaklık 0,724. Testte çarpışmaları korumak için yalnız işlem döngülerini durdur.
- [x] LightingController tek devre saati ile gecikmeleri ve titremeyi yönetir. Bekleyen tween yok. Sessiz yükleme, 2 saniyede 10 anahtarlama ve sabit lamba ayarı sınandı. Sabit ayarı yalnız lamba ve el fenerini kapsar.
- [ ] Kâğıt okunurluğunu ve köşe ışık kaçağını gerçek Forward+ kareleriyle sınamak gerekiyor.

- Fenerde sabit 2,85 ve UV'de 2,3 enerjisi hem _apply_flashlight_visuals hem kare güncellemesinde yazılıyor. İki yolu birleştir. Tek LightProfile kaynağından base_energy, açı, düşüş, renk ve yakın yüzey çarpanını oku. Şu an kaynak kameranın solunda −0,18 m ve önünde −0,12 m. Köşe testinde kamera ile ışık arasını tarayıp engel varsa kaynağı kameraya yaklaştır. Gölge bias'ını ışık kaçağını saklamak için artırma.
- Yakınlık için merkez + dört dar açılı ışınla fiziksel duvar mesafesini ölç. İnce tek kulpun bütün ışığı kısmaması için medyanı kullan. İlk eğri gain = lerp(0.14, 1.0, smoothstep(0.25, 1.50, distance_m)). Normal modda 0,15–0,25 sn içinde yumuşat. Birden çok yakın örnekte daha hızlı kıs, geri dönüşü daha yavaş yap. Enerjinin son değeri profil × mesafe × açılma × olay olsun. Hassas modda dalgalanma yok. UV keşfi görünürlük hesabını bu görsel katsayıya bağımlı kılma.
- Fenerin sert beyaz diskini yumuşatmak için SpotLight3D açı ve spot_attenuation değerlerini dene. Merkez kontrollü, dış halka düşük kontrastlı. İkinci gölgesiz spotu duvar arkasına ışık taşıyorsa kaldır. Beyaz kâğıt üzerindeki siyah yazı 0,3 / 0,6 / 1 / 2 / 4 m mesafelerde okunmalı. FOV 60 ve 90 ile tekrar et.
- Ekran çıktısında HUD, pencere, doğrudan ampul ve şimşeği dışarıda bırak. Sabit duvar alanında 8 bit RGB kanallarının üçü de ≥250 olan piksellerin oranını ölç. İlk hedef %1 altı. Karanlık yüzeylerde dokunun kaybolmadığını yan yana gör. Yalnız sayıyı tutturmak için bütün oyunu karartma.
- _on_power_changed, WorldAnimator.animate_power_sequence ve Apartment4B._process aynı ışığı değiştirebiliyor. LightingController tek yazıcı olsun. Sıralı açılma için oda başına gecikme, olay için zaman eğrisi, ayar için çarpan tut. Güç kapanınca eski tween'i iptal et. Eski gecikmiş çağrıları generation numarasıyla at. Kaydı yüklerken sigorta sesi çalma. 2 sn içinde on kez aç/kapat ve son durumu doğrula.
- DynamicShadowManager.update_shadows_now uzaklığa göre sert değişiyor. 4B'deki ensure_shadow_manager(...,4) ile yorumdaki üç dünya + bir fener hedefini karşılaştır. Fener aday listesinden hariç olduğu için bütçeyi açıkça üç dünya + bir kişisel olarak ayarla ve sayacı gerçek sahneden oku. Birinci öncelik geçerli oda, ikinci açık komşu, sonra uzaklık. Yeni aday belirgin üstünlüğünü 0,5 sn korumadıkça seçimi değiştirme. Gölgesiz kalan ışığın diğer odaya sızmasını menzil, koni ve oda katmanıyla engelle. Gerekirse katkısını azaltıp değiştir.
- Elektrik kapalıyken sahanlık devresi ayrı kalsın. Penceredeki ay ışığı pencere açıklığını izlesin. Sıcak ampul renkleri ve hafif soğuk gece ışığı ayrışsın. Kırmızı acil ışığı odanın tamamına yayma. Gerilimde ani beyaz tam ekran yerine kontrollü yerel ışık düşüşü ve telsiz boşluğu kullan.
- **Kabul** beş kapıdan yavaşça ileri geri geç. Her 0,1 m için aday ve etkin gölge listesini kaydet. Sabit güç ve sabit pozla bakarken ışık atlaması yok. Kapalı duvar ardında fener konisi yok. Feneri kapatınca yön bulmaya yetecek sahanlık ve pencere silüeti kalır.

### [ ] D3 — Pişirme, yağmur ve yansıma

- [x] Tek fırtına saati, gerilimle değişen yağmur, 4B pencere konileriyle çift şimşek ve gecikmeli gök gürültüsü. Sabit ışık modunda yalnızca ses. tests/weather_probe.gd ve 427 test geçti. docs/4b/firtina.webp Mesa karşılaştırması.

- Önce gerçek oda sahneleri tamamlanmalı. tools/prepare_bake_scenes.gd çıktısındaki READY, UV2 ve kaydedilmiş LightmapGIData bulunduğunun kanıtı değildir. Editörde açılan kalıcı sahnede owner zinciri, UV2 çakışması, texel yoğunluğu ve statik mesh yollarını incele. Çalışma odasında 1 örnek bake al, editörü kapatıp aç, export içinde aynı ışığı görmeden devam etme.
- İlk tercih tek LightmapGI ile değişmeyen kabuk ve sürekli gece katkısı. Açılıp kapanan ampullerin kalıcı doğrudan katkısını pişirme. Fener, kapılar, sürgü ve olay ışıkları dinamik. Hareketlilerde prob geçişini kontrol et. VoxelGI'yi aynı sahnede peşinen açma. Ayrı A/B ile fark ve maliyet ölçülür. Bake yoksa kalite profili kontrollü doğrudan ışıkla oynanabilir olmalı.
- Yüksek maliyetli volumetrik sisi önce kapat, sadece pencere çevresinde hafif hacimle dene. Işık huzmesini göstermek uğruna metin kontrastını kaybetme. Yağmur damlaları cam yerel UV'sinde aşağı aksın, çerçeveden geçmesin. Dışarıya en az üç derinlik katmanı yerleştir. Yakında balkon korkuluğu, ortada karanlık karşı cephe, uzakta düşük kontrastlı ışıklar. Dış ortamın gölgesi oda içinde duvardan sızmasın.
- scripts/world/live_mirror.gd için yalnız görüş içinde ve mesafe uygunsa SubViewport güncelle. Ayna kendi katmanını görmesin. Başlangıç 512 px ve 15 Hz, yakında 30 Hz dene. Çerçeve düzlemi ile yansıma görüntüsü arasındaki kaymayı yanal yürüyüşle sına. Düşük ayarda kirli sabit yansıma + aynı UV ve fotoğraf kanıtı korunur. SSR'yi kapatmak çözümü engellemesin.
- **Kabul** düşük ve yüksek profilde aynı kanıtlar, kapı açıldığında boşlukta pişmiş kanat gölgesi yok, güç kesildiğinde lambanın parlak lekesi kalmıyor. Pencere, ayna ve kanıt kameraları birbirini sonsuz çizmez.

### [ ] D4 — Ses ve hareketle malzemeyi hissettir

- Mevcut default_bus_layout.tres hatları Master, Ambience, Room_Dry, Room_Bath, Occluded ve UI. Ayrı Voice ve Foley düzeyleri ekle. Radyo konuşması başlarken ortamı yaklaşık 4 dB azalt, 0,2 sn giriş ve 0,6 sn dönüş dene. Konuşma atlanınca veya menü kapanınca ses seviyesini geri getir. Kullanıcının kayıtlı ses düzeyini ezme.
- AudioStreamPlayer3D kaynağını kapı kolu, ray, pencere ve radyo hoparlörüne yerleştir. scripts/world/occluded_audio.gd tek tıklamada kuru/boğuk geçiş yapıyorsa iki yol arasında 120–200 ms geçiş kur. Kapı açıklığına göre boğukluğu azalt. Çift ses senkronu zayıfsa tek kaynak ve kademeli volume kullan. Paylaşılan filtreden bir odanın sesi yüzünden diğer odayı boğma.
- Aşağıdakiler yeni ses olay adlarıdır. assets/audio ve data/audio_manifest.json envanterini dinle. Uygun kayıt yoksa ekle. Kısa vuruş WAV, uzun ortam OGG, mekânsal tekil kaynaklar mono. Kesimlerde tık yok, döngü dikişi kulaklıkla kontrol edilir.

| Olay | Tetikleme anı | Çeşit ve kural |
|---|---|---|
| latch_down / latch_seat | Kol dibi / gerçekten kapanış | 3'er kayıt. Aralıkta mandal kapanmaz. |
| hinge_wood | Açısal hız eşiği | Hareket boyunca kısa loop, hızla seviye, durunca fade |
| rail_start / rail_drag / rail_stop | Sürgü hareketi / temas | Sessiz açışta daha düşük seviye, tekrar basınca iki son sesi yok |
| step_parquet / tile / rug | Adım mesafesi tamamlandığında | En az 4 varyant, son ikisini sırayla tekrar etme, çömelme daha yumuşak |
| radio_full / radio_unplugged | Doğru frekans / fiziksel deney | Aynı 9 sn içerik, farklı uzaklık ve oda yankısı |
| rain_glass / building_hum | Pencere mesafesi / elektrik | Yağmur sürekli, uğultu yalnız güçle. Kesilince sessizlik anlam taşısın. |

**Canlılık** WorldAnimator dekorların hepsini sürekli oynatmasın. Sandalye yalnız pencere aralığı ya da tek hikâye anında bir kez sönümlü salınsın. Sallanan mesh pivotu zemindeki kavis üzerinde, avize pivotu tavanda olsun. Saat doğru zamanı göstermeli. 03:14 için yelkovan 84°, akrep 97° saat yönünde. Kadran yerel eksenini doğrula. Rüzgâr olmayan odada perde hareketi yok. Küçük animasyonlar oyuncunun bakışı kaçınca tekrar başa dönmesin.

### [ ] D5 — Kullanılacak kaynaklar ve tedarik

| Kaynak | İş | Uygulama |
|---|---|---|
| [Poly Haven Gothic Commode 01](https://polyhaven.com/a/GothicCommode_01) | Mevcut gerçek çekmeceler | Yeniden indirmeden yerel glTF üzerinde B3'ü uygula. |
| [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) | Daha sakin sıva alternatifi | Sahanlıkta 1K örneği mevcut duvarla aynı ışıkta karşılaştır. Yalnız fayda sağlarsa manifest'e ekle. |
| [Old Wood Floor](https://polyhaven.com/a/old_wood_floor) | Yatak/çalışma zemininde ölçek kontrolü | Yerel old_wood_floor ile başla. Salonda herringbone_parquet, banyoda dirty_tiles seçeneğini dene. |
| [FOSSarts ahşap çekmece açma ve kapama](https://freesound.org/people/FOSSarts/sounds/740297/) | Ray ve kapanış için ses adayı | Kaydı indirip dinlemeden kullanıldı sayma. Açılma ve kapanmayı ayrı kes, kulp sesinden ayır. |
| [BigSoundBank ahşap çekmece](https://bigsoundbank.com/wooden-drawer-opening-s1499.html) | İkinci ses adayı | Birincinin mekân yankısı çoksa karşılaştır. |
| [Godot 4.8 AnimatableBody3D](https://docs.godotengine.org/en/4.8/classes/class_animatablebody3d.html) | Kapı ve sürgü | Fizik senkronu ve hareket yöntemi için motor referansı |
| [Godot 4.8 LightmapGI](https://docs.godotengine.org/en/4.8/tutorials/3d/global_illumination/using_lightmap_gi.html) | Statik aydınlatma | UV2, bake ve dinamik nesne örneklemesi |

Kaynak kontrolü için [Poly Haven lisansı](https://polyhaven.com/license) ve tekil ses sayfalarını aç. CC0 öncelikli. İndirilen her dosya için kaynak URL, üretici, lisans, indirme tarihi, SHA-256, kaynak sürümü, dönüştürme komutu, oyun yolu, kullanım amacı ve boyut ekle. CREDITS.md ve manifest'i birlikte güncelle. Önizleme görselini oyun dokusu olarak alma. Mekanik animasyonda hazır karakter paketi gerekmez. Kapı ve sürgü rayını ölçülen geometriyle sür, yalnız kol, düğme, ibre ve bant için AnimationPlayer kullan.

## 6. E — Oyuncu neden içeride kalacak?

### [ ] E1 — Vakanın dramatik omurgası

- [x] Yeni 4B girişinde 20 saniyelik TR/EN altyazılı merkez çağrısı, parazit, salon saatinden konumsal vuruş, atlama ve duraklatma. Kayıttan dönüşte tekrarlanmaz. Kapı mührü kanatla hareket eder. tests/opening_probe.gd iki dilde Mesa ile denendi. İnsan seslendirmesi henüz yok.
**Temel soru** Mert Kaya 14 Kasım 03:14'te neden kayboldu? **Oyuncu fiilleri** gözle, karşılaştır, dene, kaydet, itiraz et, gerekçelendir. **İmza anı** radyonun gücünü oyuncu bizzat keser. Dokuz saniye sonra yayın bu kez başka bir odadan gelir. Kaynak ile alıcı arasındaki farkı oynayarak keşfeder.

Mevcut vaka isimleri, 9 Kasım fişi, 12 Kasım ihtarı, 1978 Karasu yangını, 104.7 MHz ve üç rapor sorusu korunur. Yeni olayın açıklaması, şamdanın taşıdığı yankının çevredeki alıcıları taklit etmesi. Selin'in kira ihtarı insani bir yanlış iz. Kemal'in gizlediği şey nesnenin kaynağı. Kanıtlar cinayeti ispatlamıyorsa final cinayet isnadı yapmasın. Mert'in akıbetine dair belirsizlik açıkça ayrılsın.

| Hedef zaman | Sahnede olan | Oyuncunun kararı | Sonraki izi nasıl bulur? |
|---|---|---|---|
| 0:00–0:45 | Kısa telsiz çağrısı, yağmur, yıpranmış mühür, 4B | Kapıyı arala veya aç | İçeride bir saat vuruşu, kırık tuz çizgisi |
| 0:45–3:00 | Elektrik kesik, komşuda ışık var | Sigortaya bak veya sesi izle | Şalter etiketi ve radyo kablosu çalışma odasına yöneltir |
| 3:00–7:00 | İlk durmuş saat, ikinci bağımsız zaman kaynağı | Saati kontrol et, dosyayı oku ya da frekans ara | Tanık “damga yoktu” der. İkinci saat ilk gözlemi güçlendirir. |
| 7:00–12:00 | 104.7 yakalanır, aynı 9 saniye yinelenir | Gücü kes, fişi ayır, başka odadan kaydet | Banyo camındaki sayı sesle eşleşir. |
| 12:00–18:00 | Yanık kupür ve fiş farklı tarihlerde aynı kodu taşır | Belgeyi ışığa tut, şamdanı bul, Kemal'e sor | İmza ile alttaki damga karşılaştırılabilir. |
| 18:00–24:00 | Oyuncu yanlış bir açıklamayı eleyebilir | İki kaynağı bağla, üç soruya gerekçe ekle | Çelişkiyi açıkla veya yeni ölçüm için dön. |
| 24:00–30:00 | Rapordan sonra elden çıkarma kararı | Nesneyi mühürle veya sinyali kayda al | Seçime göre son ses ve Karasu bağlantısı değişir. |

Süreler olay tetikleyicisi değildir. Oyuncu ilk önce yatak odasına giderse paket orada. Aynayı önce görürse 104.7 radyoya götürür. Radyo önce bulunursa parazitteki banyo damlası aynaya götürür. Kullanıcı telsiz konuşmasını geçebilir. Hiçbir tek seferlik ses zorunlu bilgi için tek kaynak olamaz.

**Örnek açılış repliği** “4B, ses kontrol. Mert Kaya'nın çağrısı dokuz saniye sürmüş. Şimdi dinle. … Son vuruşu duydun mu? Dosyada o ses yok.” Oyuncunun yürüyüşünü kesme. Son vuruşu gerçekten dünyadaki saatten çal. Altyazı kaynağı “Merkez” ve “Salon” olarak ayırsın. İlk hedef “İçeriden gelen son vuruşu bul.” İlk 20 saniyede talimat listesi gösterme.

### [ ] E2 — Kanıtı görmek ile doğrulamayı ayır

- [x] 4B girişindeki 1310 tuz tanesi tek MultiMesh ile çizilir. UV maskesi aynı dağılımdan üretilir. Kristallerin kapıya sürüklendiği uca eğilerek veya odaklanarak bakıp E ile incele ya da UV tut. Koridordaki ayak izleri artık tuz kanıtı vermez. tests/salt_probe.gd kapı, yanlış uç, doğru uç ve UV rozetini denetler. Görsel docs/4b/tuz.webp.

- [x] 4B ayna doğrulamasında E ve uv_active bayrağı yeterli değil. Işık konisi, menzil ve Jolt engel denetiminden geçen scan_uv veya CLEAR ve silüet içeren fotoğraf gerekiyor. Normal bakışta buğu ipucu var. tests/mirror_probe.gd kapı, yanlış yön, beyaz ışık, eksik ve net fotoğrafı sınar.
- [x] Fotoğrafı galeride bizzat büyütme/onaylama adımı eklendi (`CaseState` `inspect_photo` + `inspected_photos` kalıcı kaydı, `EvidenceBoardUI` fotoğraf yakın görünümünde *Yakın İncelemeyi Onayla* düğmesi; `tests/g3_matrix_probe.gd`, `tests/photo_probe.gd`).

- [x] 4B şamdanı ancak nesne, kaide damgası ve yakın görüş doğrulamalı EMF/UV veya net fotoğraf birlikte kaydedildiğinde panoya girer. Önceden çekilen kare asıl kimliğiyle ilişkilendirilir. tests/inspect_probe.gd tüm yöntemleri iki sırada, arada kayıt yükleyerek sınar. İki Jolt rotası gerçek EMF taramasından geçer.
- [x] 4B v2 kural motoru, kalıcı gözlemler ve iki farklı kadran. Doğrulanmamış kurallı kanıta doğrudan keşif, EMF ve fotoğrafla erişim kapalı. Reddedilen eylem eşli oyun sıra numarasını tüketmez. Tek kadran + çağrı seçeneği bekliyor.

**Mevcut açıklar** Interactable.interact radyo için hemen discover_clue çağırıyor, RadioTunerOverlay tekrar çağırıyor. Normal clue dalı da yöntemi tamamlamadan keşif verebiliyor. FPSController UV, EMF ve fotoğraf yollarının her biri ayrı ilerleme üretebiliyor. JSON method yalnız ekranda yazan açıklama kalmamalı.

1. Yeni scripts/core/evidence_rules.gd saf veriyle çalışsın. UI veya kamera nesnesi almasın. Ham eylemler observe_source, inspect_hotspot, record_measurement, verify_document, finish_tuning. Yalnız geçerli önkoşullar oluşunca bir kez discover_clue sonucu üret. Eski doğrudan yolu uyumluluk ve kontrollü test dışında oyuncu girişinden kapat. GameSession.dispatch, CaseState.apply_action ve CoopSync için aynı kural kullanılsın.
2. Bilgi düzeyleri görülmedi → gözlem → doğrulandı. Gözlem notu nötr ve kısa. Doğrulama kartın ayrıntısını ve rapor desteğini açar. Ek fotoğraf ve rozet zenginlik kazandırır. Aynı kaynağı tekrar taramak yeni kanıt, puan veya gerilim üretmez. Bir gözlem birden fazla soruya destek olabilir, aynı soruda iki kez sayılamaz.
3. Kuralı veride sakla. Örnek aşağıda. all_of ve any_of içindeki değerleri izinli gözlem kayıtlarına karşı doğrula. Tanımsız koşulu başarılı kabul etme. Mevcut dört diğer vakayı çalıştırmak için önce yalnız 4B'ye rules_version=2 ekle. Eski method değerleri için adaptör oluştur.

```json
{
  "id": "clue_receipt",
  "method": "drawer_read",
  "verify": {
    "all_of": ["receipt_seen", "receipt_signature"],
    "any_of": ["receipt_margin_code", "receipt_accessible_transcript"]
  }
}
```

4. Yöntem tanımında durumun olay anında mı yoksa sürekli mi gerektiğini yaz. Örnek, fişi ilk bulurken çekmece açık olmalı. Sonra kapanması okunmuş belgeyi geçersiz kılmaz. Aynanın fotoğrafı alınırken görüş gerekir. Galeride yeniden bakarken kamera şartı aranmaz.

| Mevcut ID | Oyuncuya görünen ilk bilgi | Doğrulama eylemi | Boşluk veya hile testi |
|---|---|---|---|
| clue_police_file | Dosya 4B-1114 | 03:14 ihbar ve 03:42 giriş kaydını işaretle, Kemal'in ifadesini oku | Klasörü açıp hemen kapatınca gizli sonuç açılmaz |
| clue_stopped_clocks | Bir saat durmuş | Salondaki ve yataktaki kadranları ayrı kaydet veya tek kadranla doğrulanmış çağrı saatini karşılaştır | Aynı saati iki kez okutma. Tek saati görmüşken metin ikisini de gördün demesin. |
| clue_salt_line | Eşikte dağılmış kristaller | UV ile kopuş yönünü izle veya yakın incelemede sürüklenme çizgisini göster | Kapı dışından duvarı geçip alamaz |
| clue_radio_tape | Cihazda taşıyıcı var | Frekansı kilitle ve kayıt/erişilebilir döküm seç | Sırf radyoya E basmak yetmez |
| clue_receipt | 9 Kasım tarihli fiş | İmza ve kenar notunu ayrı incele | Kapalı çekmeceden seçim ve açık olmayan doküman kısayolu yok |
| clue_notebook | Mert'in deney günlüğü | 11 ve 13 Kasım notlarını karşılaştır | Günlük doğrudan bütün cevabı vermez |
| clue_eviction_note | 12 Kasım ihtarı | Vade tarihini polis ifadesiyle yan yana getir | Selin hakkında yanlış suçlamayı düzeltmeye yarar, çözümü kilitlemez |
| clue_mirror_uv | Camda pus | UV yazısını ortaya çıkar veya net fotoğrafı incele | Normal bakışta gizli metin ve silüet görünmez |
| clue_burnt_clipping | Islak kupür | Kenarı düzleştirip yıl ve envanter satırını eşle | Siyah alanı rastgele tıklamak yeterli olmaz |
| clue_cursed_candle | Bez pakette pirinç parça | Kaideyi çevirip damgayı gör, UV/EMF/net fotoğraftan birini ilişkilendir | Komşu odada EMF yükselmesi tek başına şamdan kimliği vermez |

**Metin düzenlemesi** data/i18n/tr.json ve en.json içinde clue.notebook.detail şimdiden Kemal'in yalanını, kaynağı ve yeri söylüyor. Parçala. Örnek “11 Kasım. Altında iki harf var. Son iki rakam mumun altında.” ve “13 Kasım. Telsizi ayırdım. Ses bu sefer yatak başından geldi.” Metinler, kaynak görüldükçe açılır. İnceleme başlığında “Lanetli şamdan” yerine önce “Pirinç eşya”. İsimler, başarı bildirimleri ve dosya başlıkları çözümü erken açıklamasın.

### [ ] E3 — Dört fiziksel dedektiflik etkileşimi

**Radyo ve enerji deneyi**

- [x] Bağımsız masa prizi, iki pimli fiş, çekme eğrisi ve hareketi izleyen kablo. Kadran gerçek glTF parçasına bağlı. Enerji yokken saha kopyası, varken modelin hoparlör konumundan oynatma. Doğrulamadan sonra çıkarınca 3 / 4,12 / 5,8 sn ahşap vuruşları ve 9. saniyede uzaktan aynı parazit. Banyo ve yatak odası seçimi, aktif UI/baskın beklemesi, yeniden bağlayarak iptal, kalıcı tek sonuç ve kapanış satırı. tests/supply_probe.gd ile fizik sorgusu, kesilme, iki oda ve eski kayıt denendi.
- [x] Mesa masa çekiminde on kâğıt ve iki defter varyantı masadan taşıyordu. AssetSlot artık A4 yığınını ve kapalı günlüğü tekil alıyor. Damga, konumlar ve etkileşim hacimleri güncellendi.
- [ ] Boş pil bölmesi, sürekli uğultu ve kaide üzerindeki besleme kablosunun prize kadar güzergâhı, gerçek ses miksajı ve VO. Fiziksel fiş hareketi kontrollü animasyon. Kablo bir fizik simülasyonu kullanmıyor.

- [x] 104,7 MHz ayarı, 800 ms kararlılık, geniş tolerans, tekerlek/ok/sürgü ve oynatma veya dökümle doğrulama. tests/tuner_probe.gd TR/EN, kayıt ve eşli oyun denetimi. Fiziksel besleme ve yankı deneyi açık.

- scripts/ui/radio_tuner_overlay.gd frekansını ve scripts/world/interactable.gd radyo dalını bağla. Masada kadran, tuning ibresi, hoparlör, priz ve çıkarılabilir fiş için marker ekle. Teker veya ok tuşu 0,1 MHz, basılı tutmada hızlanma. Fare sürüklemesi ve klavye aynı setter'a gider. Hedef 104,7 çevresinde ±0,10 MHz ve 0,8 sn kararlılık. Geniş tolerans yardımı ±0,3 MHz. Ondalık karşılaştırmayı tam sayı onda birimle yap.
- İlk doğru kilitte kayıt dinlenebilir. Şebeke ve pil yoksa merkez kopyasını saha cihazından oynat. Cihazın “pilsiz deney” konumunda pil yuvasının boş olduğu görülsün. Gücü kapama deneyi için ses kaynağının koşulunu açıkça belirle. Şalter ve fiş bağımsız. Prizi çıkarmak şalter durumunu değiştirmez.
- Kayıt dinlendikten sonra Basit bir “Beslemeyi ayır” notu. Priz çıkarılınca ibre sıfıra iner, yerel uğultu söner. 2 sn odanın doğal sesi, 3–6 sn üç kısa vuruş, 9. saniyede aynı ses banyo yönünden. Oyuncu oradaysa yatak yönünden. Fiziksel cihazın hoparlörü susmuş kalsın. Sayaç yalnız aktif inceleme dışında ilerler. Kayıt sırasında çıkarsa devamda olayı ikinci kez başlatma.
- Zaten fişi ayrılmış gelmişse yeniden bağla/ayır seçeneği ve defterdeki kayıtla karşılaştırma yolu açık. Başarı ödülü yeni yorum ve bir kapanış ayrıntısı. Zamanlama kaçtı diye vaka kilitlenmez.

**Kâğıt ve itiraz**

- [x] 4B’de polis tutanağı (03.14 / 03.42 / ifade), imza ve kenar notu, iki tarihli günlük, ihtar ve kupür ayrı vektör sayfaları. Beş belge ve 11 işaretleme alanı data/interrogations.json içinde. Tekerlek, sürükleme, Tab/Enter, L ile eğik ışık, doğrulanmış belgenin panodan okunması. İhtar ve ifade birlikte doğrulanınca tarih karşılaştırması çıkar.
- [x] Kısmi okuma kayıtta kalır. Açık belge oturumu yüklemede sıfırlanır. Fişi ilk okumak için çekmece hareketinin fiziksel erişim eşiğini geçmesi gerekir. tests/document_probe.gd kapalı çekmece/belge, UV, zoom, tekrar ve kayıt denetimleri. TR/EN için Mesa Compatibility ekran görüntüleri incelendi.
- [x] Kayıtlı itirazlar. Kemal için imzalı fiş veya incelenmiş damga + günlük, kaynağa itiraz için kupür + fiş/damga. Selin için ihtar + ifade tarih teyidi, suçlama üretmez. Kısmi sunum ve tek yanıt CaseState.testimony ile saklanıyor. tests/interview_probe.gd.
- [ ] Belge arka yüzü ve kupür kenarını fiziksel düzeltme, kağıt dokusu. Mevcut sayfalar vektör çizimdir.

- scripts/ui/document_reader_overlay.gd için fiş, kupür ve ihtar ayrı yüksek çözünürlüklü belge yüzleri. Hotspot rect'lerini 0–1 UV olarak kaydet. Görüntünün gerçek çizildiği dikdörtgeni hesapla, letterbox boşluğunu hariç tut. Zoom/pan dönüşümünü ters uygula. İmzada önce ad, kenarda kalem izi. Eğik ışık açıkken not daha iyi okunur. Klavye ile “imza”, “kenar”, “arka yüz” sırayla seçilebilir.
- data/interrogations.json içinde Kemal'in “damga yok” iddiasına fiş veya damga + günlük kombinasyonuyla itiraz yolu. Başka belge seçilirse “Bu tarih satışla uyuşmuyor” gibi gerekçeli yanıt. Aynı iddiaya ikinci itiraz iki itiraf üretmesin. Selin'in sert üslubuyla suç arasındaki farkı oyuncu çıkarabilsin.

**Tek şamdan**

- [x] Karyolanın kapalı ahşap ayaklığı nedeniyle paketi ayak ucuna dayadım. E ile 30 cm sürüklenir, keten iki yandan açılır. İkinci E incelemeyi başlatır. Ayakta da erişilebilir. Jolt engelinde durur, mekanizma ilerlemesi kayda girer, eski keşifler açık başlar. Kapalıyken UV, fotoğraf silüeti ve nesne doğrulaması gizli. Soğuk sisin kare kenarları ve yüklemeden sonra engel önündeki kayma giderildi. tests/parcel_probe.gd ve docs/4b/paket.webp.
- [ ] Sürtünme izini ve gerçek balmumu kalıntılarını ekle.

- [x] Tek brass_candleholder_02 merkezinde döner. Kaide altındaki çift halkalı pirinç disk ve KS-78 sadece doğru açı ve ışıkta okunur. Tek tuşla hizalama, yanlış yüz, kapalı ekran ve karanlık testleri tests/inspect_probe.gd içinde. Gerçek oyma ve mum kalıntısı açık.

- Yerel brass_candleholders bir grup görünümü veriyor. Önce alt mesh'leri listele. Uygun tek parça yoksa Blender'da bir şamdanı ayır, taban açıklığını ve UV'yi düzelt. Kaide altına kazınmış KS-78, kenarda kurumuş mum, üstte koyu oksit. Dönüş merkezini tabana kilitleme, incelemede nesnenin merkezinden çevir.
- Yerdeki paketi E ile yaklaşık 30 cm yerel rayda çek. Engel varsa oyuncu mesafesini ayarla, nesneyi duvardan geçirme. Alt yüz kameraya baktığında ve ışık açısı uygunsa harfler belirsin. inspect_3d_overlay.gd::inspect_forensic_hotspot doğru yüz ve aktif hedefi doğrulasın. Tek tuş yardımı uygun açıya geçsin. İleri yaş veya motor erişimi için sürtme zorunlu olmasın.

**Ayna ve fotoğraf**

- [x] Ana menü galerisinde eski fotoğraflar ve vaka/oturum klasörleri birlikte taranır. Önizlemeler ayrı delil sayılmaz. Temiz profil testi son çekilen PNG yolunu doğrular. 397/397 geçti.

- [x] Tek bekleyen pozlama, fotoğraf kamerası kadrajı, 5 görüş noktasıyla en iyi silüet, gerçek frame_post_draw ve bir boş kare tekrarı. Normal oyunda sentetik kare yok. `tests/photo_probe.gd` hem headless hem Mesa X11 geçti. Deklanşör sonrası dönünce ilk PNG kırmızı, ikinci mavi. UV görüşü de dünya engelini denetler.
- [x] İlk başarılı çekimde oturum kimliğini eylemle taşı. Rastgele kimlik boş CaseState kurulurken oluşturulursa co-op durumları ayrışır. Vaka/oturum klasörü, benzersiz ad, 192×108 önizleme, eksik fotoğraf uyarısı ve yüklemede sayısal katman türü korunuyor. PNG başarısızsa kart yok. 398 test ve iki dilli pano geçti.
- [ ] GPU ile gerçek ayna kadrajını, yazılamayan dizin durumunu ve uzaktaki eşin görsel dosya aktarımını ayrıca doğrula.

- FPSController fotoğraf yolunda UPDATE_ONCE sonrasında görüntü hemen okunuyor. Çekim isteğini sırala, kamera pozu/FOV/layer maskesi ile zamanı sabitle, rendering tamamlanınca RenderingServer.frame_post_draw sonrasında get_image al. Önceki karenin gelmediğini ardışık iki farklı duvarla ölç. Boş karede tekrar dene. Sentetik headless görüntüsünü normal oyunda delil sayma.
- Fotoğrafta ilk bulunan anomaly ile break yerine fotoğraf kamerası üzerinden kadraj kaplama oranı, merkez mesafesi ve çok noktalı görünürlük puanı hesapla. Oda duvarı, kapalı kapı ve yatak görüşü kesebilsin. Silüet yalnız kanıt katmanında. Normal kamera, HUD, pano ve canlı ayna içinde belirmesin.
- user://photos altında photos.size()+1 biçiminde ortak ad farklı vakalarda çakışabilir. Vaka ve oyun oturumu kimliğini dizine kat, kalıcı benzersiz photo_id üret. PNG yazım sonucu OK değilse kart ekleme. Eski dosya eksikse yer tutucu ve tekrar çekme öner. Galeride küçük önizlemeler, yalnız seçilende tam doku. Silinmiş görüntü başka vakadaki aynı adlı fotoğrafla eşleşmesin.

### [ ] E4 — Rapor gerçekten akıl yürütme istesin

- [x] 4B gerekçeli rapor, renkli ilişki türleri, panodaki çifti aktarma, eski serbest çizgiler, kayıt ve gönderim tekrarı kontrolü. Kısmi değerlendirme bulunmamış kanıtı kabul etmez. Ayna yazısında hem çağrı saati hem frekans, günlükte şamdan türü ve satıcının beyanı var.
- [x] H ve J için eksik soru ve kısmi gözlem öncelikli üç aşamalı yardım, ilerlemeyle sıfırlama. Yeterli destek varsa tüm daireyi toplatmadan rapora yönlendirir.
- [x] tests/reason_probe.gd 27 farklı geçerli destek kombinasyonu, her biri için beş olumsuz senaryo, eski çizgi ve TR/EN seçimleri. Bunlar veri ve arayüz denetimleri.
- [x] tests/routes_4b.gd çözüm A (24,8 m, 6 kanıt) ve B (22,4 m, 5 kanıt). Koridordan kapanışa Jolt hareketi, kamera seçimi ve gerçek rapor formuyla geçildi. Yürüyüş ve nişan betikle kontrol ediliyor. 33 cm mimari tarama payı ile oyuncunun 30 cm yarıçapı ayrı tutulur. Varlıksız testte çekmece hareketini engellerse oyuncu geri adım atar. CI ve sürüm iş akışına eklendi.
- [x] Klavye ile ilişki notu düzenleme ve serbest notun bağlantıda gösterimi (`CaseState` `set_link_note`, `EvidenceBoardUI` `N` kısayolu + `Enter` kaydı, bağlantı orta noktası rozeti, kayıt/yükleme uyumlu; `tests/story_regression_probe.gd`).
- [ ] Oyuncu deneyimiyle gerekçelerin zorluğunu ayrıca ölç.

- [x] Zaman çizelgesinde yalnız doğrulanmış kaynağın metni ve tarihi açılır. Dört kaynak olmadan sıralama kabul edilmez. Sıra ve doğrulama kayıtta korunur. Pilot ifadeleri ve çizelgesi diğer vakalardan ayrıldı.

Mevcut data/cases/case_01_4b.json üç soruda üçer destekten ikisini istiyor. scripts/core/deduction_engine.gd içindeki tekrar ayıklama ve keşfedilmiş kanıt kontrolünü koru. İlk oynanabilir sürümde cevap kimliklerini değiştirme.

| Soru | Geçerli cevap | Kabul edilen destek havuzu | Oyuncunun kurduğu cümle |
|---|---|---|---|
| q_what_happened | echo_0314 | stopped_clocks, radio_tape, mirror_uv | İki farklı yerde aynı zaman veya aynı sinyal tekrarlandı. |
| q_cursed_object | cursed_candle | cursed_candle, burnt_clipping, notebook | Tarihi envanter ile bugün ölçülen nesne ilişkili. |
| q_who_hid_truth | antiquarian_kemal | police_file, receipt, notebook | Satış belgesi veya günlük, satıcının beyanıyla çelişiyor. |

Tabloda destekler için clue_ öneki kısaltıldı. Farklı ikili kombinasyonlar kullanılabildiğinden her birinin metinle gerçekten açıklanabildiğini içerik testine ekle. Günlükteki açık cevabı kaldırırken kupür + günlük ikilisinde şamdan türüne dair yeterli ortak ipucu bırak. Aksi halde ilgili koşulu değiştir ve alternatif yolu test et.

- Panoda iki kartı seçince üç ilişki öner. “Aynı saat”, “Aynı işaret”, “İfadeyle çelişiyor”. Oyuncu kendi serbest bağlantısını da kurabilir. İlişki çizgisi rapora delil eklemek için kısa yol sağlar. Fareyle çizim zorunlu olmaz. Veri modelinde from, to, relation ve isteğe bağlı note. v1 çizgileri untyped olur.
- Sadece doğru şık işaretlenince onay verme. İki bağımsız kanıt ve gerekçe aranır. Yetersizse “İkinci bağımsız kaynak eksik”, çelişkide “Bu belge satıştan sonraki bir tarihe ait” gibi neden göster. Doğru soruyu kilitleme tercihe bağlı, kullanıcı geri açabilir. Yanlış gönderim ilerlemeyi silmez. Yeni giriş yoksa aynı uyarıyı tekrarlama.
- Timeline içeriğini pilot sabitlerinden vaka verisine taşı. Yalnız görülmüş tarih kartları. 1978 yangını, 9 Kasım satış, 12 Kasım ihtarı ve 14 Kasım 03:14 çağrısı. Zaman çizelgesi eksikse hayalet satırda cevap okunmaz. Sıralama fare ve yukarı/aşağı düğmesiyle yapılır.
- DispatchHintService ilk eksik clue'yu sırayla döndürmek yerine hangi sorunun dayanağı eksik bulsun. H ilk basış “Bu iki saat aynı anda mı durmuş?”, ikinci “Yatak başını da kontrol et”, üçüncü araç ve yer. İlerleme olunca seviye sıfır. Yeterli kanıt varsa “Raporu tamamlayabilirsin” de. On kanıt zorunluluğu çıkarma.
- **Çözüm A** saat+radyo, şamdan+kupür, dosya+fiş. **Çözüm B** radyo+ayna, şamdan+günlük, fiş+günlük. **Negatif** aynı fotoğrafın iki kopyası, keşfedilmemiş ID, doğru şık+ilgisiz iki kart, kısmi gözlem ve ağda tekrar gelen olay. tests içinde veri düzeyinde tüm ikilileri ve iki gerçek yürüyüşü sınat.

### [ ] E5 — Gerilim sistemini yeniden tasarla

- [x] Tek oturum saati, 90 sn koruma, kaynak başına tek artış, karanlık sınırı, sahanlık, 3 sn uyarı ve 8 sn yanıt. Fiş deneyi sürerken dalga bekler. Koğuşta kül yönü, kulede canlı dönüş de işaret verir. En çok iki dalga, en az 150 sn ara. Tek oyuncuda arayüz saati dondurur, aktif dalgaya dönüşte bir saniye ek süre vardır.
- [x] Fener kapalı iki saniye dinleme veya X ile otomatik iki saniye kayıt. Geç kalan oyuncuya kısa parazit. Devre, RNG, yarım kalan kayıt ve örnekler saklanır. J ile ses ve yazılı karşılığı. Özgün efekt üretimi `tools/render_surge.py`. [Defter görüntüsü](docs/pacing/notebook.webp) Mesa yazılım çizimidir. `tests/pacing_probe.gd` bekleme, okuma, RNG, kesinti ve tekrar dinlemeyi sınar.
- [x] E5 (`PsychDirector`) · Oda hafızası (`serialize`/`deserialize`), ardışık aynı mikro olayı önleme ve çalışma odasında kanıt çekmecesini koruyan `drawer_half_ajar` kalkanı (`scripts/core/psych_director.gd`, `tests/story_regression_probe.gd`).
- [x] E5 (`hold_to_record` seçeneği) · Varsayılan tek basış erişilebilirliğini koruyarak Ayarlar'da isteğe bağlı `[X]` basılı tutarak dalga kaydı (`hold_to_record`) seçeneği eklendi (`scripts/core/tension_director.gd`, `scripts/ui/settings_panel.gd`, `tests/g3_matrix_probe.gd`).
- [ ] İbre animasyonu, fısıltı, ağda kişisel UI ve tüm ekip okuma davranışı açık. WorldEventPlayer şimdilik alıcı seslerini yönetiyor.

1. TensionDirector zamanlama ve bütçeyi, PsychDirector oda hafızası ve aday listesini, yeni WorldEventPlayer yalnız görsel/ses uygulamasını yönetsin. scripts/core/case_state.gd içinde keşif artışını tekrar toplama. scripts/player/fps_controller.gd::_step_tension_director yerine tek oturum saati kullan. Host bir kez ilerletir. Menü ve UI koşulları merkezi.
2. Başlangıç ayarı ilk 90 sn yalnız güvenli sesler, ilk doğrulanmış anomaliden önce büyük olay yok. Aydınlıkta −0,35/sn, sahanlıkta −1,5/sn, sadece karanlıkta bekleme en fazla 35'e çıkar. Araçla anomali doğrulama +8, beslemeyi ayırma +15, tam çelişki +10. Aynı kaynak bir kez. Eşik altı sakin, 35'te mikro olay, 65'te hazırlık, 80 veya açık hikâye işaretinde büyük dalga. Olay yaşanması çözüm şartı olmasın.
3. Aşamalar sakin → işaret → yükseliş → yankı → çözülme → dinlenme. İşarette 3 sn uğultu incelir, ibre düşer, altyazı görünür. İlkinde “Işığı indir ve dinle. İstersen kayda devam et.” 8 sn tepki süresi. Düşük hareket ve fener kapalı ≥2 sn ise fısıltı netleşir. Alternatif kayıt düğmesini 2 sn tutmak ek ses örneği verir. Tek basış erişilebilirliği de olsun.
4. Oyuncu koşarsa veya hiçbir şey yapmazsa en çok 1,2 sn parazit, sonra 4 sn kademeli geri dönüş. Sinyal bozuk kaydolur, defterden tekrar dinlenebilir. Harita, konum, bakış, delil, açık çekmece, pano notu ve kapı yönü korunur. Sürekli üst üste elektrik kesilmez. Olay öncesindeki devre durumunu sakla. Oyuncu bilerek değiştirmişse üzerine yazma.
5. En az 150 sn dinlenme ve ilk sürümde vaka başına en fazla iki büyük dalga. 20–45 sn arası mikro olay bekleme süresi, aynı olayı üst üste verme. Sahanlık ve rapor girişinde başlama. Aktif odada kulaklıkla duyulamayacak uzaklığı seçme. Story flag, cooldown ve RNG durumu kayda girsin. Yüklemede tekrar tetiklenmesin.
6. Tek oyuncuda belge, pano, ayarlar, erişilebilirlik ve duraklama sırasında tehdit saati dursun. Açık formu force_close ile yok etme. Dalga sırasında açılan menüden dönünce kısa ön uyarı ver. Ağda ortak zamanı kişisel UI durdurmaz. Arayüzdeki kişiye lokal kayıp uygulama. Tam ekip okurken yeni olay ertele.
7. Görev doğruluğunu değiştiren dekor değişimlerini yasakla. PsychDirector içindeki clock_0315_twitch yalnız saniye kolunda kısa titreme olmalı. drawer_half_ajar fişi içeren çekmeceye uygulanmamalı. door_ajar_drift yalnız güvenli ve ilgisiz kanatta, aynı hareket denetleyicisinden. Oyuncunun kanıt olarak kullandığı kayıt değişmesin.

| An | Önkoşul | Sunum | Karşılık ve kalıcı iz |
|---|---|---|---|
| Kayıp vuruş | İlk kez 4B içindeyken | Dört vuruşun sonuncusu komşu odadan gelir | Saat incelenince dosyaya zaman karşılaştırması eklenir |
| Nefes | Ayna görülmüş, oyuncu başka odadan döndü | Alt köşeden buğu açılır, parmak izi görünür | UV kullanırsa aynı sayı okunur |
| Boş priz | E3 deneyi | Uğultu kesilir, dokuz saniye sonra konum değişir | Ses kaydında iki farklı oda yankısı |
| Sessiz tanık | Kemal'in sözü çürütüldü | Telsiz kesilir. Saat sarkacı bir kez vurur. | Sorgu dökümündeki duraklama korunur |
| Son seçim | Üç gerekçeli soru kabul edildi | Şamdan mühürlenir veya izole kayıt yapılır | Kapanış mesajında oyuncunun seçimi ve belirsiz kalan nokta |

**Kabul** 30 dakika aynı odada durma, 10 dakika pano okuma, radyoyu 20 kez tıklama, geri geri eşik geçme, güç kesikken kayıt yükleme, dalga başlangıcında ESC, azaltılmış efekt ve free_roam. Zorunlu teleport sıfır. İlerleme olmadan sonsuz ceza yok. Aynı tohum ve aynı komut sırası aynı olay dizisini verir.

### [ ] E6 — Final ve yeniden oynama

- [x] [Kapanış dosyası](docs/pacing/review.webp) · Kabul edilmiş yanıtlardan iki kanıt çifti, açık soru ve tedbir. Fotoğraf seçimi raporda saklanır, ek kimliği dışa aktarılır. Dosya yoksa yazılı döküm kullanılır. Fotoğraf sayısı ve fotoğraf rozetleri dereceyi etkilemez. Mert’in yankı tarafından götürüldüğünü iddia eden yanıt düzeltildi. tests/photo_probe.gd iki çekim, dil ve kayıt değişimi, eksik dosya. tests/report_probe.gd gerçek 4B kamerası, daireye dönüş ve panodan yeniden açma.
- [x] A08 fiziksel teslim · [Masadan şamdanı al](docs/pacing/kit_open.webp), [B4 / 017 mühürle](docs/pacing/kit_sealed.webp) veya [mikrofonu sabitle](docs/pacing/kit_sampled.webp). Son onaya kadar geri dönülebilir. Blender gövde, menteşeli kapak, hareketli ibre ve çevrimdışı şamdan için tools/model_custody.py. tools/render_custody.py dokuz saniyelik özgün kaydı ve ibre zamanlarını birlikte üretir. tests/custody_probe.gd duvar açıklığını, süreyi, dokuz darbeyi, mühür ve geri dönüşü sınar.
- [x] 4B raporunu koruyarak isteğe bağlı delil aramak için daireye dönme ve panodan dosyayı açma.
- [ ] Kutu ve mikrofon için el animasyonları.
- Aynı vaka ikinci kez açıldığında yalnız ses varyantı, küçük olay sırası ve önceden doğrulanmış dekor yuvaları değişsin. Zorunlu nesnelerin mantığı, imza ve doğru cevaplar rastgele yer değiştirmesin. Hız yarışı, puan çarpanı ve yeni para birimi ekleme.

## 7. F — Arayüz, erişilebilirlik ve ortak oyun

- [x] Ana menüde canlı arşiv masası. Blender kaynağı `tools/model_archive_deck.py`, bağımsız makara ve ibre düğümleri, vaka seçimine bağlı nesne, baskı ve ışık. Baskılar oyun içi karelerden. Koğuş ve Kule seçildiğinde başlat düğmesinde yanlış 4B metni düzeltildi. `tests/menu_probe.gd` ile 4B → Koğuş → Kule → 4B, sabit ışık, kamera ve ölçek denetlendi. [Önce](docs/archive/once.webp) · [4B](docs/archive/4b.webp) · [Koğuş](docs/archive/ward.webp) · [Kule](docs/archive/relay.webp). Linux Mesa llvmpipe Compatibility, 1152×648.
- [ ] Arşiv masasını Forward+ üzerinde farklı ekran oranlarında ve düşük ayarlarda doğrula. [Oturum devri](docs/archive/DEVIR.md)

### [ ] F1 — Tek giriş ve ekran yönetimi

- [x] OverlayRouter ekran sırasını, alttaki girişleri, fare engelini ve önceki odağı yönetiyor. Brifing, defter, pano ve alt belgeler hareketi kilitler. Belge büyütmesinden önce tam sayfaya sonra panoya dönülür. Tuş atamasında çakışma reddedilir. Odak kaybında tek kişilik oyun duraklar. Dönüş karesindeki fare hareketi atılır.
- [x] `tests/overlay_probe.gd` 50 fotoğraf → belge → not → dünya döngüsünde ekran sayısını, sinyali, odağı, hareketi, saati ve grafik modunda fare yakalamayı doğrular. [Belge ve pano](docs/pacing/board_document.webp). 5 vakada iki dilde pano sınandı.
- [ ] Fiziksel gamepad, pencere değiştirirken basılı koşma ve çevrimiçi odak kaybı elle sınanmalı. Alt ekranların kendi sürükleme ve tuş işlemleri duruyor. Tüm menülerde serbest tuş atama ve gamepad odağı açık.

| Üst ekran | TAB | ESC | Fare ve klavye |
|---|---|---|---|
| Dünya | Panoyu aç | Duraklat | Fare yakalanmış, hareket açık |
| Pano | Panoyu kapat | Önce bağlantı/taşıma iptal, sonra kapat | Fare serbest, hareket kapalı |
| Belge / fotoğraf | Alttaki ekranı değiştirme | Önce yakın görünümü sonra belgeyi kapat | Önceki karta odak dönsün |
| Metin alanı | Sonraki alana geç | Metin odağını bırak | WASD, H, I ve sayı tuşları dünyaya gitmez |
| Ayar / tuş atama | Odağı ilerlet veya yeni tuşu yakala | Değişikliği iptal et | Aynı tuşu iki eyleme atamadan önce çakışmayı göster |
| Brifing / final | Sekme odağı | Atla veya onaylı çıkış | Hareket ve kamera kilitli |

- TAB ile varsayılan ui_focus_next çakışmasını odak bağlamıyla çöz. Klavye gezinmesinde pano için ayrı kapatma eylemi ve ESC daima erişilebilir. Menüden dönüşte ilk karede birikmiş fare hareketini at. Pencere odağı kaybedildiğinde sürüklemeyi, basılı koşmayı ve devam eden tuş atamasını iptal et. Tek oyuncuda duraklat.
- **Kabul** dünya → pano → fotoğraf → ESC → pano → belge → ESC → not → ESC → TAB → dünya. Her adımda görünür ekran, focus_owner, mouse_mode, player.ui_locked ve gerilim saati beklenen değerlerde. 50 tekrar sonunda fazladan sinyal bağlantısı ve panel yok.

### [ ] F2 — Arayüzün görsel dili ve bilgi akışı

- [x] F2 (pano araç çubuğu & geri alma) · `EvidenceBoardUI` araç çubuğuna görünür arama filtresi (`_search_input`, kart başlığı/özeti/notu eşleştirir ve görünmez kartlara bağlı çizgileri kaydı silmeden gizler), yakınlaştırma (`−`/`+`/`Sığdır`), ip rengi seçici (`_string_color_select`), seçili kart bağlantısı vurgusu ve `clear_links` sonrası 1 adımlık **Geri Al** (`restore_links`) eklendi (`tests/g3_matrix_probe.gd`).
- [x] F2 (yazı ölçeği & Devam özet kartı) · Ayarlar'a `%100 / %125 / %150` arayüz yazı ölçeği (`text_scale` -> `BureauTheme.set_text_scale`) ve Ana Menü *Devam* altına kanıt sayısı + geçen süre özet satırı (`SaveManagerService.get_save_summary()`) eklendi (`tests/g3_matrix_probe.gd`).
- [x] F2 (erişilebilir liste görünümü) & E4 (soru kilitleme) · `EvidenceBoardUI` içinde klavyeyle kart seçip bağlama sağlayan **Liste Görünümü** (`toggle_list_view`) ve Final Raporu sorularında isteğe bağlı **Yanıtı Kilitle / Aç** (`set_question_locked`) anahtarı eklendi (`tests/g3_matrix_probe.gd`).

1. Ana menüde “Devam”, “Yeni vaka”, “Vaka arşivi”, “Birlikte oyna”, “Ayarlar”, “Çıkış”. Devam kartında son oda, son bulgu, süre ve kayıt tarihi. Kayıt yoksa ilk odak 4B. Mevcut kayıt üzerine yazma öncesi slot seçimi. Eğitim ayrı. Başta beş büyük eşit seçenek ve tam ekran açıklama yığını yok.
2. Tema kaynağı scenes/ui altında ortak Theme. Mat koyu petrol arka plan, kırık beyaz ana metin, soluk gri ikincil, kehribar etkileşim. Tehlike için şekil + metin. Liberation Sans ile Türkçe karakterleri dene. Mantıksal 720p'de gövde 16–18, başlık 22–28 px dene. %100/125/150 yazı ölçeği. 4,5:1 metin kontrastını hedefle. Tüm sabit ifadeler I18n.t üzerinden. Türkçe İ/ı, çok uzun soyadı ve geniş sayı formatıyla test.
3. Sahanlıkta şu an aynı anda kat, zaman, ısı, amaç, merkez mesajı, güç, kanıt, tuşlar ve araç listesi görülebiliyor. Gezinirken yalnız küçük nişangâh, geçici oda adı ve hedef istemi kalsın. Amaç değişince 4 sn göster. H ile tekrarla. Sıcaklık yalnız araç açıkken, pil yalnız ilgili durumda. Alt yazıyı alt ortada iki satırla sınırla. Telsiz metnini üst üste bindirme, sırala.
4. Panoda sekmeleri “Kanıtlar / Kişiler / Zaman / Saha notları / Rapor” sırasına al. Sekme indekslerine bağlı testleri sabit isimlerle güncelle. Kartta gerçek kısa başlık, kaynak oda ve küçük doğrulama işareti. Sağda ayrıntı, ölçüm ve “Rapora ekle”. İp çizgileri kartların altında. Kart seçildiğinde ilgili çizgileri vurgula. `set_board_zoom`, `apply_search_filter`, `set_string_color` yordamlarını görünür kontrollere bağla. Filtre görünmez kartlara uzanan çizgileri de gizlesin, kaydı silmesin.
5. Pano için erişilebilir liste görünümü ekle. Klavyeyle kanıt seç, ilişki türü ve hedef kart seç, bağla, kaldır, soruya aktar. Z/X gibi sabit harfler yerine InputMap. Bir adımdan geri alma, bağlantıları temizlemeden önce geri dönüş noktası. Fotoğraf açılınca yükleme başarısızlığı rapor alanını kapatmasın.
6. Ayarlarda görüntü, ses, kontrol, erişilebilirlik ve oynanış bölümleri. Ekran başına ScrollContainer, sol ad sağ değer. Çözünürlük değişiminde 12 sn deneme ve otomatik geri dönüş. VSync, FPS sınırı, render ölçeği, gölge, sis, ayna, FOV, hassasiyet, invert, aç/kapa eğilme, baş sallama, hareket azaltma, ışık çakması kapatma, altyazı boyutu ve yönlü ses açıklamaları. Ayarlar kaydedildikten sonra yeniden başlatmada gerçek etkilerini ölç.
7. **Kabul** 1280×720, 1366×768, 1920×1080, 2560×1440 ve 21:9. TR/EN her sekmede. 150% metin, fare olmadan rapor ve fotoğraf, ses kapalı radyo, renk görme desteği, düşük efektli yankı. Metin “...” ile kesiliyorsa tam açıklama klavye ile açılabilir.

### [ ] F3 — Ortak oturumun sözleşmesi

Önce tek oyunculu testlerden geç. scripts/core/coop_network.gd, coop_sync.gd, game_session.gd ve case_state.gd yollarını birlikte ele al. Mevcut CoopSyncBridge state.apply_action çağırıyor. GameSession.dispatch sinyalleri ayrı üretiyor. İki yoldan aynı eylemi hem uygulatıp hem tekrar yayınlama.

- Tek oyuncu ve host için tek yetkili yürütücü. İstemci request_id, peer, target_id, intent ve son bilinen revision gönderir. Host aktif vaka, gerçek uzaklık, görünürlük, kilit, hedef sürümü ve komutun geçerliliğini kontrol eder. Aynı request_id ikinci kez işlendiğinde aynı sonucu döndürür. Geçersiz istek sıra sayısını ilerletmez.
- Kapı için toggle yerine open/peek/close hedefi gönder. Host hareket başlangıcı, hedef, başlama zamanı ve revision yayınlar. Engelde kesin ilerlemeyi düzeltir. Ağ paketinden gelen görsel olay tekrar ağ isteği üretmez. Kapı kolu sesi aynı hareket kimliği için bir kez. İstemci tween sonucunu otorite kabul etme.
- Ortak durum kapılar, çekmeceler, elektrik, kanıt, doğrulanmış bağlantılar, hikâye olayları ve rapor. Yerel durum kamera, odak, kişisel pano zoom'u, çözünürlük, dosya yolu, HUD, bireysel not taslağı. Oyuncu pozu peer bazlı. Birinin TAB açması diğerinin fenerini kapatmasın. Fotoğraf paylaşımında yol yerine ID ve küçük önizleme taşı. Dosya aktarımı eksikse başlık ve doğrulama görünsün.
- _act_step_tension her istemcide ayrı çalışmasın. Host olay sonuçlarını yayınlasın. Hash için yalnız ortak, kararlı sırada ve nicemlenmiş veri kullan. Yerel kare ilerlemesi veya fotoğraf dosya sistemi yolu girerse aynı vakada gereksiz ayrışma olur. Hareketteki ara pozlar için doğrudan her kare tam JSON hash üretme.
- Geç katılımda export_full_snapshot ve apply_full_snapshot ardından restore_from_state(silent=true). Eksik sıra numarası varsa snapshot iste. Eski paketi tekrar uygulama. Yeniden bağlanmada iki Avatar, iki kamera veya iki radyo sesi kalmasın. action_log boyutunu kontrol noktasından sonra sınırla.
- **Test** iki gerçek Godot süreci ayrı user dizinleriyle localhost. A kapıyı aralar, B açar, A engeller. B çekmeceyi açarken A belgeyi okur. B tekrar bağlanır. 100 ms gecikme ve sıra dışı paket fikstüründe nihai revision aynı. Sonra 4 kişi LAN testi. Host ayrıldığında anlaşılır menü dönüşü. Host devri vaat etme. Tek süreç simülasyon sonucunu gerçek LAN sonucundan ayrı yaz.

## 8. G — Performans, paket ve kalite kontrolü

### [ ] G1 — Geçerli bir performans ölçümü

tools/benchmark_scenes.gd 20 physics_frame arasındaki duvar süresini ölçüyor. Bu ölçüm bekleme ve diğer işleri de içerir. Headless grafiksiz sonucu 1080p GPU performansı olarak sunma. Düğüm sayısı ve yapısal kontroller için sakla.

- Yeni tools/profile_4b.gd ile normal render penceresinde ısınma 30 sn, ölçüm 120 sn, üç tekrar. İlk soğuk açılışı ayrı kaydet. 1920×1080, gerçek render ölçeği, laptop prize bağlı, GPU adı ve güç profili kayıtta. VSync ve FPS sınırını ölçümde bildir. İlk tur sahanlık → hol → salon → yatak → banyo → çalışma → pano → rapor. Aynı kameralar ve olay tohumu.
- İkinci ağır turda canlı ayna, UV, zorlanmış olay, fotoğraf, şimşek, on kart, 12 fotoğraf ve hızlı dönüş. Frame delta dağılımı, CPU physics/process süreleri, GPU profiler, draw calls, görünür üçgen, VRAM, RAM, node, orphan ve resource sayısı. Küçük dosya yazma takılmalarını fotoğraf işaretleriyle eşleştir.
- İlk performans hedefi RTX 4050 6 GB dengeli profilde 1080p medyan ≤16,7 ms, p95 ≤20 ms, p99 ≤33,3 ms. 50 ms üstü kareleri tek tek gerekçelendir. Sahne geçişi ve yüklemeyi ayrı say. VRAM için başlangıç hedefi 4,5 GB altında, gerçek sürücü ölçümünü de not et. Bunlar henüz ölçülmüş sonuçlar değildir.
- GPU sınırlıysa sırayla ayna güncellemesini azalt, SSR/SSIL kapat, sis hacmini daralt, ışık menzilini düşür, gölge atlasını ayarla, sonra çözünürlük ölçeği. CPU sınırlıysa per-frame get_nodes_in_group, tüm kartları yeniden kurma, görüntü piksel döngüsü, senkron glTF oluşturma ve sürekli tam durum serileştirmesini profile et. Her seferinde tek değişken.
- 20 kez 4B → menü → 4B döngüsü. Bir seri aynasız, bir fotoğrafsız, bir pano olmadan, bir tam seri. Sinyal abonelikleri, viewport texture referansları, static cache, ImageTexture, geçici PackedScene ve sahne kapanışını karşılaştır. 7 RID uyarısı yalnız probe kapanışında mı, gerçek menüde de mi ölç. Isınma sonrası monoton artış veya yeni yetim düğüm varsa raporla.

| Ayar | Düşük | Dengeli | Yüksek |
|---|---|---|---|
| Render ölçeği | 0,8–0,9 | 1,0 | 1,0 |
| Dünya gölgesi + kişisel | 1 + 1 | 3 + 1 | Ölçüm geçerse 4 + 1 |
| Ayna | Sabit + delil katmanı | Görünürken 512 / 15 Hz | Yakında 768 / 30 Hz |
| Sis ve yansıma | Yerel basit efekt, SSR kapalı | Sınırlı sis, probe | GPU bütçesi yeterse SSR |
| Doku | Uzakta 512, çoğu 1K | Çoğu 1K, okunur evrak 2K | Sadece yakın odaklarda 2K |

Kalite ayarı zorunlu delil, kapı fizik şekli, saat kadranı, UV metni, etkileşim menzili veya fotoğraf gerçeğini değiştirmez.

### [ ] G2 — Temiz depodan gerçek oyun üretimi

- [x] Temiz Godot 4.8 importunda LiberationSans henüz üretilmeden yükleniyordu. I18n ilk ekran kurulmadan önce kök pencereye varsayılan fontu atar. tests/scene_probe.gd ve tests/packed_visual_probe.gd gerçek Label üzerinden dosya kimliğini ve Türkçe İ ile ğ karakterlerini kontrol eder. Linux PCK denetimi 89/89 model ve 19 efektle geçti.
- [x] G2a · 89 glTF model, 14 PBR seti, 5 HDRI ve 9 decal için tools/fetch_assets.py --all ile 117/117 ilk indirme ve 117/117 önbellek. python3 tools/verify_visual_assets.py ile tools/visual_assets.lock.json içindeki 610 dosyanın boyutu ve SHA-256 değeri doğrulandı. Kaynak değişirse sahibi ve lisansı incelenmeden --write-lock çalıştırma. CC0 ikilileri Git dışında. tests/test_visual_fetch.py üç çevrimdışı senaryoyu kapsıyor.
- [x] G2b · Kaynak ağacından ayrı Linux PCK içinde bash tools/test_packed_visuals.sh ile 0/89 model ve 9 eksik decal → 89/89 model, 14 PBR, 5 HDRI, 9 RGBA decal, vaka ve JSON kontrolleri 0 hata. AssetSlot res:// yolunu doğrudan açar. tools/pack_decals.gd opaklığı import öncesinde hazırlar. Dağıtıma hazırlıkta yerel betikler ve release workflow aynı kaynak kilidini kullanır. Tam görsellerle 398 test, beş harita, pano ve devam testleri geçti.
- [x] G2 ses alt paketi · python3 tools/fetch_audio.py --locked ve FFmpeg/libvorbis ile altı CC0 kaynağından 21 efekt (WuxiaScrub yağmur döngüsü ve gök gürültüsü dahil). SHA-256, boyut, özgün sayfa, yazar ve kesme/filtre ayarları data/audio_manifest.json içinde. Kaynaklar önbellekte, yerel özel sesler korunur. İki adım kaydı sert zeminde kaydedildi, ahşap ve halı sürümleri filtrelenmiş geçici varyantlar. PCK içinde efektlerin yüklenmesi denetleniyor. 12 zorunlu ve iki isteğe bağlı seslendirme eksik.
- [ ] G2c · Gerçek Windows/Linux oyun oturumu, ses edinme ve yayın engeli, çevrimdışı uçtan uca rapor açık. PCK testi Godot 4.8 headless, cihaz testi değil.

1. .gitignore altında assets/models, textures, hdri ve audio dışarıda. .github/workflows/release.yml şu an doğrulama ve export yapıyor, kaynak arşivini getiren adım yok. tools/fetch_audio.py yerel klasörden alıyor. CI makinesinde geliştiricinin Downloads dizini bulunmaz. Önce **tekrarlanabilir varlık paketi** hazırla.
2. Lisansları doğrulanmış dağıtılabilir dosyaları sürümlü arşivle, veri manifest'inde dosya yolu, boyut, sürüm ve hash tut. Tekrarlanabilir kaynak indirme veya özel CI artifact kullan. Güvenli saklanan erişim bilgilerini loga yazma. İndirilemeyen, bozuk veya eksik zorunlu kaynakta yayın dursun. Önbellek anahtarını manifest içeriğinden türet. Büyük ikili dosyaları doğrudan normal Git geçmişine koyma.
3. Kaynak makinede python3 tools/fetch_assets.py --all ve python3 tools/fetch_audio.py --audit-only sonuçlarını denetle. Sadece var mı kontrolü yeterli değil. Model doğru mesh mi, ses gerçekten duyuluyor mu, zorunlu metin var mı, kalibrasyon güncel mi. Yeni hazırlık adımı bitince Godot import çalıştır. Yerel import çıktısını başka işletim sistemine kopyalama.
4. AssetSlot._try_load_model_node res:// yolunu globalize edip fiziksel klasör tarıyor. Paket içindeki içe aktarılmış kaynaklarda bu varsayıma dayanma. Hazırlık aşamasında asset_id → doğrudan res://...gltf veya .tscn içeren indeks üret. ResourceLoader.exists/load kullan. GLTFDocument ham dosya yolu yalnız editör geliştirme geri dönüşü. Decal, ses, HDRI ve tüm JSON yollarını da gerçek PCK içinde test et.
5. export_presets.cfg içindeki data/* ve docs/*.md filtrelerini kontrol et. data/cases, data/i18n, sorgu, manifest ve kalibrasyon dosyalarının her birini paket içinden aç. Gereksiz tasarım belgelerini, çözüm içeren metinleri ve geliştirici araçlarını dağıtma. Dosya isimlerinde Linux büyük/küçük harf duyarlılığına göre kontrol et.
6. .github/workflows/ci.yml import adımındaki || true ile hata gizlemeyi bırak. Testleri hızlı veri, gerçek sahne, GPU, ağ ve export olarak ayır. Hızlı CI eksik büyük varlıklarla çalışabiliyorsa raporun adı açıkça “yapısal”. Release aşamasında CIGuidePlaceholder, boş ses ve sentetik fotoğraf yasak. İki platformu ayrı temiz dizinlerde oyun kaynak ağacı olmadan başlat.
7. **Kabul** paket menü → 4B → çekmece → ilk kanıt → fotoğraf → kaydet → masaüstüne çık → devam → rapor. İnternet kapalı tekrar yap. Ses, şamdan, fener, Türkçe karakterler ve kaydedilmiş görsel gerçekten var. Yayın provası test arşiviyle yapılır. Etiket basma ve mağazaya yükleme ayrı karar.

### [ ] G3 — Somut regresyon matrisi

- [x] EV02 · Radyo adımından sonra çalışacak tests/photo_probe.gd, headless modda hiç gelmeyen frame_post_draw sinyalini bekliyordu. Yalnız PNG okuma ve render bekleme grafik moduna alındı. İki dil, iki çekim, fotoğraf seçimi, kayıt ve kayıp dosya kontrolleri iki modda da çalışıyor. Godot 4.8 headless 0 hata.
- [x] G3 (headless matris kapsamı) · `tests/g3_matrix_probe.gd` CI iş akışına bağlanarak `UI01`–`UI04`, `SV01`–`SV03`, `EV01`, `EV03`, `EV04`, `HR01`–`HR03` ve `AU02` otomatikleştirildi (`PH01`–`PH06` ve `LT01`–`LT03` ilgili sahne probe'larıyla birlikte yeşil; yalnızca çoklu oyuncu `NET01`–`NET02`, uzamsal ses `AU01` ve gerçek cihaz `PKG01` açık).

Yeni testleri tests/run_tests.gd içindeki tek dev listeye yığma. tests/unit, tests/integration, tests/visual altında tut, mevcut çalıştırıcıdan çağır veya CI'a ayrı komut ekle. Aşağıdaki kimlikleri test adında ve hata raporunda kullan.

| ID | Kurulum ve işlem | Beklenen |
|---|---|---|
| UI01 | Gerçek CanvasLayer, 1280×720, on kart, TAB | Kök tam ekran, yüzey ≥400 px, tüm kartlar erişilebilir |
| UI02 | Eğitim ve Röle, şüpheli sekmesi TR/EN | name_key çözülür, dictionary hatası yok |
| UI03 | 150% yazı, fotoğraf, not, dil değişimi | Taslak, odak, kaydırma korunur |
| UI04 | 30 bağlantı, filtrele, zoom yap, ortadan not sil ve yenisini ekle | Yetim çizgi ve ID çakışması yok |
| PH01 | Giriş, salon ve çalışma kapısı arala → aç | İşaret sabit, kanat kapalı pozu kesmez |
| PH02 | Banyo ve yatak kapısını iki taraftan aç | Aynı menteşe, ters yüz değişimi yok |
| PH03 | Kanatta kapsül, kapanışta sandalye, 30 FPS | Son boş pozda durur, tünelleme ve ezilme yok |
| PH04 | Orta sürgü yarı açıkken E, sonra tam açıkken oku | Mesh hareketli, erken fiş yok, doğru gövde engeli |
| PH05 | Duvara bitişik küçük hedef, arkasında ikinci hedef | Görünür hedef seçilir, arka hedef alınmaz |
| PH06 | Sandalye kapıda, sonra düzelt | Denetçi önce başarısız, sonra bütün yollar açık |
| SV01 | v1 kaydı, açık kapı ve çekmece, çalışma odası | Doğru poz, ses tekrarı yok, fiş görülebilir |
| SV02 | v2 aralık kapı, yarım deney, 3 kayıt yuvası | Oturumlar birbirinin fotoğrafını değiştirmez |
| SV03 | Kesintili yazma, bozuk ana dosya, ileri sürüm | Yedek veya açıklayıcı hata, veri ezilmez |
| LT01 | Duvara 0,30–4 m yaklaş, feneri döndür | Okunur doku, kontrollü parlaklık |
| LT02 | 10 kez güç değiştir, iki oda arasında dolaş | Son güç doğru, hayalet ışık ve gölge sıçraması yok |
| LT03 | UV kapalı, ayna açık, tüm odalar, düşük/yüksek | Kare izi ve yanlış kamera silüeti yok |
| EV01 | Radyo aç/kapat, yanlış frekans, sonra doğru | Son adımda tek doğrulama |
| EV02 | İki farklı fotoğraf art arda, kapalı duvar engeli | Doğru kare ve kaynak, uzaktaki kanıt açılmaz |
| EV03 | Tüm delilleri ters sıra ve erken şamdan | Her iki rotada da rapor mümkün |
| EV04 | Yanlış gerekçe, aynı delil iki defa, sonra düzelt | Açıklanabilir red, ilerleme korunur |
| HR01 | Karanlıkta koş, fener açık bekle, kayda devam et | Üç durumda da konum korunur |
| HR02 | İlk 90 sn, uzun pano, sahanlık, free_roam | İstenmeyen büyük olay yok |
| HR03 | Dalgada kayıt, tekrar yükle, aynı tohum | Olay iki defa işlenmez |
| AU01 | Aralık kapıda dinle, banyo kapısını kapat | Kaynak yönü ve perdeleme kesintisiz |
| AU02 | Ses kapalı, azaltılmış hareket ve ışık | Bütün zorunlu bilgiler alternatif yoldan anlaşılır |
| NET01 | Eşzamanlı aç ve geç katıl | Tek hareket, tutarlı kanat ve ses |
| NET02 | Biri notta, diğeri kanıt bulur, bağlantı yenilenir | Taslak korunur, delil bir kez gelir |
| PERF01 | 3 rota, 20 sahne geçişi, sıcak/soğuk açılış | Yüzdelikler, kaynak sayıları ve uyarılar kayıtta |
| PKG01 | Linux ve Windows temiz çevrimdışı açılış | Eksik varlık, ham dizine bağımlılık ve kayıt kaybı yok |

### [ ] G4 — İnsan testi ve sonraki vakalara geçiş

İlk turda projeyi görmemiş beş kişi, en az biri dedektiflik oyunu oynamayan biri olsun. Test öncesinde yalnız “Kaybolan kişinin başına ne geldiğini gerekçeleriyle bul” de. İlk on dakika yönlendirme yapma. Kişisel bilgi toplamadan süre, takıldığı nokta, başvurduğu ipucu, yanlış karşılık veren nesne ve söylediği nedenleri not al. Teknik arızada testi durdurup ayrı kaydet.

| Ölçüm | İlk geçiş hedefi | Kaçırılırsa ilk düzeltme |
|---|---|---|
| İlk anlamlı işlem | 5 kişiden 4'ü 45 sn içinde | İlk kadraj, kapı istemi, bant |
| İlk doğrulanmış kanıt | 4/5 kişi 4 dk içinde | Hedefleme ve ilk oda ışığı |
| “Şu an ne araştırıyorsun?” | 5. dakikada 4/5 açık yanıt | Brifing ve defterde tek soru |
| Pano kullanımı | 4/5 yardım almadan iki kartı rapora ekler | Kart odağı, ilişki ve alternatif liste |
| Teknik engel | 0 ilerleme kilidi, 0 istemsiz teleport | İçerik genişlemesini durdur, en küçük tekrar sahnesini üret |
| Anlaşılır gerilim | 4/5 dalga sonrası sebep ve seçenek söyler | Ön uyarı, ses ve geri bildirim |
| Tamamlama | En az 4/5 geliştirici yardımı olmadan | En çok terk edilen düğümün ikinci ipucunu düzelt |
| Hatırlanan an | Oyuncu kendiliğinden kendi yaptığı bir deneyi anlatır | Otomatik metni azalt, eylemin görünür sonucunu güçlendir |

**Test sonunda sor** “Nerede oyunun hata verdiğini düşündün?”, “Hangi sesin nereden geldiğini anlayamadın?”, “Kemal'in neyi sakladığını hangi iki şeyden çıkardın?”, “Hangi eşyanın çalışmasını bekleyip karşılık alamadın?”, “Tekrar girsen neyi farklı denerdin?” Bir kişinin yorumunu genel sonuç diye yazma. İlk turdaki en yaygın üç problemi düzeltip yeni grupla tekrar et.

## 9. Teslim sırası ve kapsam koruması

| Milat | Gerekli işler | Teslim edilecek kanıt | Bu aşamada yapılmayacak |
|---|---|---|---|
| 1. Kontrol geri geldi | A0–A2 | TAB önce/sonra, işaretli açı logu, konum testi | Harita taşıma |
| 2. Tek oda güvenilir | B1–B4, C1 çalışma odası, C2 | Gerçek fiş, kapı ve devam videosu veya kare dizisi | Dört yeni haritaya yayma |
| 3. Daire yürünebilir | C1 kalan odalar, C3–C5 | Rotanın raporu ve altı sabit kadraj | Son bake |
| 4. Gece görseli | D1–D5 | Aynı açıda ışık durumları ve ses kontrolü | Pahalı efektleri varsayılan yapma |
| 5. Vaka oynanabilir | E1–E6, F1–F2 | A ve B çözüm kayıtları, yanlış rapordan dönüş | Fragman veya puan sistemi |
| 6. Dayanıklılık | F3, G1–G4 | Ağ, profil, temiz paket ve insan testi raporları | Sonuç yokken yayın |

G1 ölçümünü A0'da başlat, her milatta tekrarla. F1'deki giriş kurallarını A1'de bozma. C2 tamamlanmadan nihai oda dizilimi, C5 tamamlanmadan kalıcı bake yapma. Düşük bütçede ilk ertelenecekler yüksek çözünürlüklü canlı ayna, ikinci dekor varyantı, ikincil seslendirmeler ve pahalı yansıma efektleri. Kayıt, hareket, kanıta ulaşım, okunurluk, erişilebilir çözüm ve temiz paket kapsamda kalır.

**Diğer vakalara uyarlama** önce eğitimde yeni kapı, fiş ve pano öğretimini 3 dakikalık serbest alıştırmaya dönüştür. Koğuş'ta oda yankısı ve su iziyle yön bulmayı, Röle'de kaynak ayırmayı, Kompleks'te katlar arası zaman karşılaştırmasını ana deney yap. 4B'deki şifre, ipucu metni, şüpheli, başlangıç pozu ve salon koordinatını kopyalama. Her vaka için kendine özgü iki çözüm ve tek olumsuz kontrol yaz. Ortak bileşenler aynı kalır.

### Bir sonraki uygulayıcının bırakacağı kayıt

```text
İş kimliği ve commit
Başlangıçta hatayı hangi adımlarla gördüm?
Kök neden ve değişen dosyalar
Önce / sonra sayısal sonuç ve ekran kanıtı
Çalıştırılan testler, gerçekten kullanılan renderer ve varlık durumu
Henüz kontrol edilemeyenler
Geri alma yolu ve uyumluluk etkisi
Sıradaki tek küçük iş
```

**Bitti ölçütü** oyuncu ana menüden girip gerçek bir dairede kaybolan kişinin izlerini takip edebiliyor, kapının açılacağı yöne güveniyor, fişi eliyle seçtiği çekmecede görüyor, yanlış varsayımını kanıtla değiştirebiliyor ve vardığı sonucu kendi kelimeleriyle açıklayabiliyor. Teknik testler bu deneyimi korur. İnsan denemesi ise deneyimin gerçekten oluşup oluşmadığını gösterir.

<a id="hikaye"></a>

## 10. H — Ana hikâye ve karakterler

### [ ] H1 — Kayıp kişinin sesini tanımak

**Oyuncuya söylenecek cümle** “Bir adam kayıp. Aynı dokuz saniye boyunca yardım istediğini sanıyoruz. Ona ulaşmak için sesinin hangi kısmının bugün geldiğini bul.”

Büro adına çalışan saha incelemecisisin. İlk işin Mert Kaya'nın canlı bağlantı kurup kuramadığını anlamak. Sonunda kendi kurumunun düzenlediği özete itiraz edeceksin. Merkez görevlisi dürüst, fakat önüne konan döküm eksik. İfadeyi değiştirmesi için ona kanıt sunabilirsin.

Dairede bir odanın çıkardığı sesle kayıt cihazının tekrarını ayırmayı öğren. Koğuşta aynı olayın resmî özetini fiziksel izlerle denetle. Kulede bir insanın daha önce kaydedilmemiş yeni bir soruya yanıt vermesini sağla. Oyuncunun ustalaştığı beceri, kaynağın güvenilirliğini sınamak.

**Mevcut dayanaklar** Üç hikâye vakasının dokuz soru kimliği, 1978 yangını, 1984 ihalesi, Mert'in 03:13 görüşmesi, 03:14 yayını, 03:42 polis girişi, 104.7 MHz, Cemil'in Mert'in amcası olması ve iki ana final kimliği korunur. Erimiş saatin metnindeki 48 yıllık farkla günümüzü 2026 olarak sabitle.

- [x] data/story/canon.json ilk sürüm eklendi. Belgelerin ve seslerin zaman çizelgesine uyarlanması sürüyor.

**Yeni yazar kararları** Mert'in asıl rotası, servis hattı, 02:58 deneyi, kurtarma, ritim testi ve Nermin'in hedefi aşağıdaki tasarımla eklenir. Önce data/story/canon.json oluştur. Olay, tarih, tanık iddiası, gerçek, oyuncuya açıklanma koşulu ve kaynağı ayrı alanlarda tut. Sonra iki dildeki belgeleri, ses dökümlerini ve soruları değiştir. Bu bölüm final dahil sürprizleri açıklar.

| Zaman | Gerçek olay | Oyuncu bunu nerede öğrenir? |
|---|---|---|
| 10–13 Kasım 1978 | Orhan Alkan hidroterapi nişinde ani soğuma ve tekrarlanan ses kaydeder. Cemil dönüş hattını ayırmayı önerir. | Koğuşta farklı el yazılarıyla iki kayıt |
| 14 Kasım 1978, 03:14 | Koğuşla kule arasında geri besleme oluşur. Nişteki ısı hasarını yangın izler. Kule dokuz saniyelik kesitler tekrarlamaya başlar. | Yanık izi ile sağlam kazanı karşılaştır. İlk döngüyü kule bandında gör. |
| 04:10 ve 1979 | B4 mühürlenir. Ertesi yıl kamu vericisi kapatılır. Denetim hattı açık kalır. | Mühür emri, çift devre krokisi |
| 19 Mayıs 1984 | Hakan Demir ihale dışında KS-78 sandığını çıkarır. | İmzalı ek ödeme ve karantina defteri |
| 9 Kasım 2026 | Nermin, Cemil'in açık bıraktığı servis ucunu bulmak için şamdanı eski teknisyen Mert'e yönlendirir. Kemal menşei gizler. | Dairede fiş, kulede 404 emrinin dağıtım eki |
| 11–13 Kasım | Mert, amcasının “Aynı soruyu iki kere sorma” yöntemini dener. | Defterde tamamlanmamış iki vuruş çizimi |
| 14 Kasım 02:58 | Mert evde deneme kaydı bırakır, dışarıdan kapıyı kilitler. Binanın çatı servis odasına geçer. | Bant başında silik zaman, eksik anahtar, bakım fişi |
| 03:13 | Mert çatıdaki servis telefonundan Büro'yu arar. Aktarma fişi kulede basılır. | Telefon fişinde giriş B-17, çıkış R-09. Kulede fiş bulunması Mert'in orada olduğunu kanıtlamaz. |
| 03:14 | Şamdan 02:58 bandının son dokuz saniyesini dairede tekrarlar. Büro bunu çağrı olarak kaydeder. Asıl görüşme gürültü altında kalır. Arızalı servis kapısı açılmaz. | Aynı nefes ve bant sürtünmesi, farklı odadan son vuruş |
| 03:42 | Polis daireyi açar. Çatıdaki su deposunu arar. Eski servis nişine komşu merdivenden girildiğini bilmez. | İlk arama krokisi, Selin'in düzeltmesi ve bakım kaydı |
| Sabah | Ekip doğru uç kodu ve giriş bilgisiyle Mert'e ulaşabilir. | Canlı karşılık, ardından saha ekibinden kimlik teyidi |

**Mantık denetimi** 02:58 kaydında “Şu an 03:14” denemez. radio.line_1…4 ve ana ses dosyasını K4'e göre birlikte değiştir. 1978 tarihli belgeye bugünkü yöneticiyi imzacı yapma. 404 emrini 2026'ya tarihle. Erken çözümde ekip çağrısı hemen açılır. Adres kesinleşmişse oyuncuyu sonraki bölümü bitirmeye zorlama. Eğitim, pano veya erişilebilirlik kullanımı yüzünden bir canın kaybedildiği gizli sayaç olmasın.

### [ ] H2 — Sorgu ve karakter güdüleri

| Kişi | Gerekçe ve sakladığı bilgi | İlk beyan → oyuncunun itirazı → yeni bilgi |
|---|---|---|
| Mert Kaya | Kendi sesinin canlı çağrıyı bastırmasını önlemek ister. Test bandını kendisi bıraktı. | “Fiş elimde.” → cihaz sustuğunda sesi izle → bandın başlangıç zamanı |
| Selin Aksoy | Ertelediği kapı tamiratından sorumlu tutulmaktan çekinir. | “Çatıyı aradılar.” → bakım pusulası → “O anahtar depoya ait. Küçük kapıya öbür merdivenden çıkılıyor.” |
| Kemal Demir | Kayıt dışı iadeleri gizler. Eşyayı kimin çıkardığını sözlerinden ayır. | “Üzerinde tek harf olsa fiyatı değişirdi.” → fiş kenarı ve kaide → “Kodu ben yazdım. Üçüncü iadede vitrinden kaldırmalıydım.” |
| Orhan Alkan | Deneyin sorumluluğunu üstlenmek istemez. Karbon kopyayı saklamıştır. | “Isı kaynağı kazandı.” → ikinci sayfa ve not → “Termometre önce düştü. Sonra camı elimde kaldı.” |
| Hakan Demir | Kaçak sandığı gerçek mobilya ihalesiyle açıklar. | “Lot on iki. Masalar, sandalyeler.” → imzalı ek ödeme → teslim suretinin numarası |
| Cemil Kaya | Acil yardım için bıraktığı hattın sonucuyla yüzleşir. | “Ana hattı kestim.” → tesisat krokisi → “Servis ucunu açık bıraktım. İçeride biri kalırsa diye.” |
| Nermin Arslan | Kayıp insanlara ait sesleri arşivleme gerekçesiyle denetim hattını ve kendi yetkisini korur. | “1979'dan beri halka yayın yapılmıyor.” → 404 ve kart kaydı → “Dinledik. O sesleri silmeye yetkim yoktu.” |
| Merkez görevlisi | Ekibi geri getirmek ister, yalnız 03:14 kaydını görür. | “İlk arama bu.” → 03:13 fişi → ayrı klasördeki görüşmeyi açar |

- [x] H2 (Kemal beyanı & tek kaide itirazı) · Kemal'in kaynağı enkazdan bizzat çıkardığı eski cümle kaldırıldı; `k_s2` ifadesinde tek başına `clue_cursed_candle` sunulduğunda satış anını soran özel `interrog.kemal.pedestal_alone` yanıtı dönüyor (`scripts/core/case_state.gd`, TR/EN, `tests/story_regression_probe.gd`, `tests/interview_probe.gd`).
- [x] H2 (kaynak tarihi & erişilemeyen tanık etiketi) · `data/interrogations.json` içindeki tüm ifadelere `source_date` eklendi ve `InterrogationOverlay` içinde gösterildi; arşivlenmiş/erişilemeyen tanıklar için `interrog.listen_archive` ("İlgili bölümü dinle") desteği eklendi (`tests/story_regression_probe.gd`).

Kemal'in eski itirafında enkazdan bizzat çıkardığını söyleyen cümleyi kaldır. Hakan'la aynı soyadı akrabalık kanıtı olmasın. Tek kaide fotoğrafı gösterilirse Kemal “Bugün var. Ben sattığımda var mıydı?” diye sorar. Satış anını fiş belirler. Selin'in kira tehdidi kapı arızasının arka planını açıklar, kaçırma suçunu kanıtlamaz.

data/interrogations.json içinde her claim_id için kaynak tarihi, açılış koşulu, kanıt kümeleri, kısmi cevap, düzeltme ve tek kullanımlık gözlem tanımla. Erişilemeyen tanıkta “İlgili bölümü dinle” kullan. Arşiv kaydı anlık bir soruya cevap veremez. Sorgu yapmadan tamamlanabilen belge yolunu koru. TR/EN, doküman, altyazı ve kapanış aynı geçmişi anlatsın.

### [ ] H3 — Yankının kuralları

1. Taşıyıcı kuledeki bakır rezonatör, yerel tetikleyici aynı üretim serisindeki pirinç eşya. Radyo çıkışlardan biridir. 104.7 MHz kurgu içindeki yayın frekansıdır.
2. Yankı önceki dokuz saniyenin iç sırasını değiştiremez. Konum, oda etkisi ve şiddet değişebilir. Yeni bir soruya uyum sağlayamaz. Gerilim yönetmeni bu kuralı bozamaz.
3. 03:14 olay saatidir. Oyuncunun şimdiki saatini ayrı tut. 03:15'e ilerleyen saat finaldeki röle kontrol saatidir. Dairedeki fiziksel delil değiştirilmez.
4. EMF, gölge ve ani ısı farkı bir araştırma izidir. Kimlik ve suç kanıtı için ek kaynak gerekir. Defter eski yorumu çizip yanına yeni dayanağı yazar. Mert'in akıbetini açıklamak yankının doğasını bütünüyle açıklamayı gerektirmez.

<a id="gorev"></a>

## 11. I — Görevler ve ilerleme

### [ ] I1 — Akış ve görev verisi

- [x] I1a · data/story/case_01_4b.json içinde A01, A02, A03, A04, A05, A07 için mevcut eylemleri okuyan altı takip kuralı. ObjectiveRules önce çözümü değerlendirir. Sadece üretilen gerçekler okunur, görevden göreve referans kabul edilmez. HUD tek soru, J defteri en fazla iki yan iz. tests/objective_probe.gd boş any, üretici, dil, tekrar, erken fiş, kayıt yükleme, ifade sırası, ayar ve UI sınar. PCK 89 model, 21 efekt ve görev JSON kontrolü geçti.
- [x] I1b (kural verisi) · `data/story/case_01_4b.json` içine `A06` (ihtar/polis kaydı izi) ve `A08` (4B teslim şekli) eklendi; üç hikâye vakasının görev kuralları (`case_01_4b`, `case_02_karasu`, `case_03_relay`) `ObjectiveRules.validate()` ile doğrulandı (`tests/story_regression_probe.gd`, `tests/objective_probe.gd`).
- [x] I1b (`on_first_resolve`) · `CaseState.resolved_insights` + `ObjectiveRules.sync_insights()` ile ilk çözüm tek seferlik günlük içgörüleri (`case_01_4b`, `case_02_karasu`, `case_03_relay`) eklendi, kayıttan yüklemede tekrar tetiklenmeden `FieldNotebookOverlay` içinde gösterildi (`tests/story_regression_probe.gd`).
- [x] I1b (alternatif A03 yolu) · `matched.archive_echo` gerçeği ve `match_archive_echo` eylemiyle güç deneyi yapmadan defter bandı–merkez çentik eşleştirmesi üzerinden `A03` çözümü eklendi (`FieldNotebookOverlay` + `data/story/case_01_4b.json`, `tests/g3_matrix_probe.gd`).

Hikâye sırası Daire → Koğuş → Röle → Son değerlendirme. Vaka arşivinden tek bölüm seçilebilir. Önceki vakaların 20 saniyelik atlanabilir özeti delil vermez. Eğitim 3–5 dk, ayrı Kompleks operasyonu 15–25 dk. Ana hikâyede Daire 20–30, Koğuş 25–35, Röle 25–35, kapanış 4–7 dk. Toplam 74–107 dk bir tasarım hedefidir. Süre doldurmak için bekleme ekleme.

Yeni data/story/<case_id>.json dosyalarını scripts/core/objective_rules.gd okuyacak. CaseState kalıcı gerçekleri saklar. Görevler bunlardan türetilir. Çözülme koşulunu görünürlükten önce değerlendir. Oyuncu bir izi önceden bulursa tekrar toplatmadan tamamla. hidden, available, active, resolved, superseded durumlarını kullan. Günlükte bir ana soru ve en fazla iki yan iz. Görev kelimesi, UI görünürlüğü ve oda koordinatı oyun durumu yerine geçmez.

```json
{
  "id": "A03",
  "title_key": "goal.4b.source",
  "show_if": {"any": ["seen.radio", "seen.mirror", "seen.log"]},
  "resolve_if": {
    "all": ["verified.clue_radio_tape"],
    "any": ["measured.unpowered_echo", "matched.archive_echo"]
  },
  "optional": true,
  "on_first_resolve": ["journal.signal_repeats"],
  "hint_keys": ["hint.4b.compare", "hint.4b.plug", "hint.4b.isolate"]
}
```

all koşullarının tamamı ve varsa any grubundan en az biri gerekir. Boş any, eksik üretici, döngü, tekrarlı ID ve çevirisiz görev derlemede hata. Olayı kaydet → etkilenen görevleri yeniden hesapla → ilk tamamlanma yan etkisini kaydet → UI'ı bir kez güncelle. Geri yüklemede ödül ve ses tetikleme. Oyuncu fişi erken çıkarmışsa sonuç ham gözlem olarak beklesin.

### [ ] I2 — Daire 4B

- [x] A02 · İki ayrı kadrana ek olarak bir kadran ve doğrulanmış polis dosyasını karşılaştırma. Belge okuyucusunda Kadranla karşılaştır → oyuncu doğru satırı seçer. 03.42 reddedilir, 03.14 tek delil verir. İki sıra, iki kadran, yeniden yükleme ve eksik gözlem testi tests/objective_probe.gd içinde. Karşılaştırma notu belgede gösterilir.
- [x] A02 karşılaştırma notu iki yolda da doğrulanmış saat delilinden türetilir ve günlükte korunur.

A01, A07 ve A08 bölüm geçişini belirler. A02–A06 araştırma yolları. Tümünü tamamlamış olma şartı koyma. I5'teki geçerli delil kümelerini kullan.

| ID ve amaç | Oyuncu eylemi | Sonuç ve alternatif |
|---|---|---|
| A01 · Son vuruşu bul | Mühre bak veya kapıyı açıp içeri gir | Merkez susar, salon saati cevap verir. İşitme yardımında yön simgesi. |
| A02 · Çağrı saatini doğrula | İki kadranı veya bir kadranla ihbarı karşılaştır | “Kaydedildiği an mı, duyulduğu an mı?” notu |
| A03 · Sesin yerini sına | J1 güç deneyi veya defter bandı ile merkez kaydını hizalama | Yeni ses kaynağı veya aynı bant çentiği |
| A04 · Numarayı araştır | Aynada frekansı, kupürde envanteri, şamdanda damgayı bul | Pakete en baştan erişilebilir. Şamdanı defter çizimi de tanımlayabilir. |
| A05 · Satış beyanını sına | İmza ve damgayı ifadeyle yan yana getir | Kemal'e itiraz veya iki güvenilir yazılı destek |
| A06 · Aranmayan yer var mı? | İhtarın arkasındaki bakım notunu çatı krokisine bağla | Erken ek arama. Atlanırsa kule krokisi aynı adresi verir. |
| A07 · İlk yorumu düzelt | Üç gerekçeyi kaydet | Yanlış soru açık kalır, diğer kartlar korunur |
| A08 · Teslim şeklini seç | Mühürle veya izole kayıt al | Karar ve B4 sevk fişi kaydedilir. Kupür yoksa bağlantıyı ekspertiz bildirir. |

Eşyayı görmeden raporu çözen oyuncuya “Odayı mühürle / Odadan kayıt al” sun. Elinde hiç bulmadığı bir nesne belirmesin. Ekip bulursa kaynağı “Saha ekibi” göster. Kişisel keşif ödülü verme.

### [ ] I3 — Koğuş 4
- [x] Gözlem ve ofis camlarında yakın tel örgü, kazan dairesi, baca sinyali ve fırtına aydınlatması. Dışarı erişim yok. docs/ward4/kazan.webp ve tests/ward_probe.gd.

- [x] K04 fizik · 4B ve B4 aynı DrawerRails betiğini kullanır. Üç gerçek çekmece parçası bağımsız hareket eder. Üst gözdeki envanter 32,9 cm ilerler. Yeterince açılmadan delil seçilemez. tests/cabinet_probe.gd ile oyuncu ışını, açma, okuma, kapatma ve çevrimdışı alternatif geçti. 429 ana test geçti. docs/ward4/cekmece.webp.

- [x] K01 · Mühürleme emri ve koğuş saatini iki sırada bul. J defterinde 03.14 ile 04.10 arasındaki 56 dakikayı hesapla. Yanlış cevapta ipucu, doğru cevapta kalıcı not. Saatin ibreleri sahnede ve incelemede aynı, yamulmuş gövde yalnız B4 örneğinde. tests/seal_probe.gd, tests/ward_probe.gd, 427 test ve beş vaka erişilebilirlik analizi geçti. docs/ward4/saat.webp.
- [x] K05 · 1978 emri, envanter ve 1984 çıkışını bulunca karşılaştırma açılır. 71 numaralı mobilya satırı reddedilir. 17 numaralı imza veya 017 karbon nüshası ayrı kaydedilir. tests/seal_probe.gd ve docs/ward4/sevk.webp.
- [x] K06 · Vardiya fişi, saat ve karbon veya bant ile 03.13 uyarısı doğrulanır. Düzeltme kayıt, defter, kapanış ve yerel HTML/MD dosyasında korunur. tests/seal_probe.gd, docs/ward4/vardiya.webp.
- [x] K06 düzeltmesi, aynı kampanyanın epiloğunda ve kule dosyasında korunur. Yerel dosya karar alınana dek pending kullanır.
- [x] K07 · K01 karşılaştırması, raporda 1978 ve 1984 tarihleri ve Hakan yanıtında sevk belgesi kontrol edilir. Yanlış taslak korunur. Kapanışta 1,2 sn karbon animasyonu ve kule geçişi açılır. Hat numarası dosyaya ve kule defterine de geçer. docs/ward4/kule.webp, 432 test geçti.
- [x] A08 · Mühür veya izole kayıt seçerek Koğuş’a geç. Mühür 17, K05 sevk belgesi açıldığında görünür. Seçim kule kaydına taşınır.
- [x] A08 izole kayıt R03 merkez şeridinin ilk çentiğini işaretler.
- [x] tests/routes_story.gd ile tek kampanya, mühürlü teslim, 03.13 düzeltmesi ve yayımlama kararı. Godot 4.8 oyuncu gövdesiyle 4B (27,7 m), Koğuş (23,15 m), Kule (38,11 m). Bölüm geçişlerinde kayıt yeniden yükleniyor. Konsol ilk belgeyi örtmüyor. İlk kareden önce alınan kule kaydı artık geçerli girişte başlıyor. Eski varsayılan konum kurtarılırken sahanlık kaydı korunuyor.
- [x] İzole kayıt ve kurtarma rotası · B-17 fişi, yan giriş düğmesi, aynı istek için ekip teyidi, sahanlık rozeti ve dosyayı mühürleme. İndirilen modellerle ve yedek geometriyle üç bölüm tamamlandı. [İki test komutu](docs/relay/README.md).
- [ ] İki rotayı gerçek oyuncularla tempo ve yön bulma açısından sına.

- [x] Gözlem odası · 04 numaralı tekerlekli karyola, serum şişesi, yastık, çizgili örtü ve çarpışmaları. Havada duran çerçeve kaldırıldı. İki B4 penceresine parmaklıklı kanat ve tek fırtına denetleyicisi. tests/ward_probe.gd koridor açıklığını ve yatak çarpışmasını denetler. docs/ward4/gozlem.webp ve pencere.webp Mesa görüntüleri. 427 test geçti.

- [x] K02 çevre alt işi · Hidroterapi nişinde Blender basınç düzeneği, tavlanmış pirinç tabla, 15 cm seramik, izole is sütunu ve duman sınırı. tests/ward_probe.gd ile merkez, etkileşim ışını, soğuk nokta ve gölge sınırı. Önce ve sonra docs/ward4.
- [x] K03 iz alt işi · Sağ ve sol ayakkabı tabanı, adım yönü ve UV görünürlüğü 4B, koğuş ve kuleye ortak. İzlerin uzak delil açması kaldırıldı. Koğuş ve kule izleri kapılardan geçer. Koğuş görüntüsü docs/ward4/iz.webp. 427 tam varlık ve 424 temiz kopya testi geçti.
- [x] K03 ve J5 kül · UV ile kapının iki tarafından inceleme, nişte son taban izi, saha defterinde büyütülmüş kroki ve yön karşılaştırması. Tek dağılım geometri, UV ve krokide kullanılır. Kapalı kapı, ters yön, eksik gözlemli yükleme tests/ward_probe.gd ile sınandı. 429 ana test geçti. docs/ward4/kul.webp.
- [x] K02 · İki sayfalı ön rapor, gözlem camının kopyası, hekimin notları ve ölçekli kroki. Fare veya tuşlarla oda işaretle. Rapor + cam + niş veya not + yayın yolu kalıcı. tests/seal_probe.gd yanlış oda, eksik kaynak, beş seçim alanı ve yüklemeyi sınar. docs/ward4/yangin.webp.
- [ ] K02 çevre · Gözlem camında fiziksel kabartma ve kazan dairesi kesiti. Kazanın sağlam olduğu bilgisi şimdilik hasar cetvelinde.

Temel iş fiziksel izlerle resmî raporu sınamaktır. Girişte temizlenmiş koridor, içeride dumanın kesildiği fayans hattı, çıkışa doğru gün ışığı. K01 girişi ve K07 raporu dışında sıra serbest.

| ID | Dünya işi | Sonuç ve geri dönüş |
|---|---|---|
| K01 · Mühür | intake_corridor emrini erimiş saatle karşılaştır | 56 dakikalık boşluk. Sebep henüz bilinmiyor. |
| K02 · Yangın odağı | archive_storage raporunun ikinci sayfası ve observation_ward kroki camını eşle | Sağlam kazan ve niş hasarı. Alternatif hekim notu + kayıt. |
| K03 · Bariyer | Külü iki yönden incele, hydrotherapy taban izini bul | Yönü doğrula. Eğilemeyen oyuncuya büyütülmüş kroki. |
| K04 · Karbon nüsha | physician_office çekmecesindeki ölçüm sütununu aç | Isı düşüşü. Başka rota saat + bant. |
| K05 · Kayıp sandık | Giriş, karantina ve 1984 çıkış belgelerinin numaralarını karşılaştır | İmza veya teslim sureti ile Hakan'ın rolü |
| K06 · İsimsiz görevli | İsteğe bağlı vardiya formundaki uyarıyı tarihle | Görevlinin ihmal suçlamasına düzeltme ve final eki |
| K07 · İki ayrı olay | Yangın ile sevkiyatı farklı tarihlerde gerekçelendir | Kule izni ve dönüş kablosunun numarası |

Kapanışta dosya kapanır, altta kalan karbon kopyada ters “DÖNÜŞ / 09” görünür. Oyuncu erken çıkarsa operatör ikinci yüzü tarar. Kuleye giden bilgi yalnız animasyona bağlı kalmaz.

### [ ] I4 — Röle 09
- [x] Kuzeyde 13 m ağaç hattı, 54 m kıyı katmanı ve suda ışıklar. Doğu camı ayrı tutuldu. Aynı açı docs/relay/gol.webp.
- [x] R08 kurtarma kontrolü · Geçerli raporun kabulünden önce otomatik kayıt oluştur. Teyit yokken aramaya dön veya bilinçli olarak erken kapat. Üç sonuçtan da kayıt yüklendi. tests/rescue_probe.gd ve docs/relay/teyit.webp.
- [x] R08 üç kanıt savı I5 ortak doğrulayıcıya bağlı.
- [x] R02 ve R07 · Ankesör fişinde giriş ve aktarımı ayır. Kroki üzerinde su deposu ile komşu merdiven ayrımı, raporsuz gönderim, kayıt sonrası aynı istek kimliğiyle devam ve operatörden teyit. Arama sonucu defter, kapanış ve yerel dosyaya geçer. tests/rescue_probe.gd ve docs/relay/arama.webp.
- [x] Ankesör fişi ve kontrol odası krokisi fiziksel. İki yaylı tuş, seçili rota lambası ve operatörü bekleme. Fiş olmadan gönderim yapılamaz. Defter ile pano aynı istek kimliğini paylaşır. tests/dispatch_probe.gd ve docs/relay.
- [ ] Ortak oyunda sevk ve bekleme için host doğrulaması.
- [x] Röle girişi · Blender çelik kanat, çift taraflı hareketli çark, ışıklı tabela, bağımsız acil ışık ve dünya ölçekli kaplamalar. Yan kanatlar açıklığa oturdu. Hazır olduktan sonra katman 3 atanır. Döşeme boşlukları, merdivenin açık kuzey cephesi ve arşivi kilitleyen sandık düzeltildi. tests/relay_probe.gd dört geçişin kapalı, açık ve tekrar kapalı hâlini sınar. docs/relay önce ve sonra.
- [x] Kule gözlem camı · Üç gerçek duvar açıklığı, ıslak saydam cam, anten direği, yürüme platformu ve gölgeli iki pencere ışığı. Doğu camında iki dilli UV el yazısı. Yalnız fotoğraf katmanında görülen 3B figür için görüş ışını yalnız ilgili cam bariyerini atlar. tests/mast_probe.gd, docs/relay. Yazılımsal çizim kontrol edildi, RTX ölçümü açık.
- [x] Röle · İç içe iki bakır sargı, porselen yalıtkanlar, analog göstergeler ve çelik gövdeli KS-78. Arşiv, verici ve ankesör servis tezgâhları, kumanda masası, raf ve tavan düzeltildi. Blender kaynakları tools/model_relay_*.py. tests/relay_probe.gd 11 nesnenin desteğini ve altı görüş hattını sınar. docs/relay dört karşılaştırma.
- [x] Anten merdiveni · 11 basamak, 1,87 m yükselti, iki kollu korkuluk, ışık kafesleri, mühürlü çatı kapısı. Jolt için kesintisiz eğim. Yanık kart sahanlıktaki okuyucuda. İnceleme ekranında gerçek kart ve KS-78 sahne modelleri. tests/stair_probe.gd çıkış ve inişi FPSController ile yürür. docs/relay.
- [x] Koğuş ve kule oda ışıkları · Üç dünya gölgesi, fener için ayrı yuva. Gölgesi kapanan ışık yalnız oda katmanına düşer. Aktif oda ve gerçekten aralanan kapıya göre öncelik. tests/light_zones_probe.gd iki bütçeyi ve zeminleri sınar. Linux Mesa ölçümü docs/relay/isik.webp.
- [ ] Aynı ölçümü Forward+ ve hedef GPU üzerinde, kapı çevresindeki ortak yüzeylerde tekrarla.

| ID | Oyuncu eylemi | Sonuç ve yanlış deneme |
|---|---|---|
| R01 · Hangi hat kapandı? | generator_bay emrindeki kamu ve servis etiketlerini iki devreye yerleştir | Simgeler ve kabartma yazı 1979 beyanının kapsamını gösterir. |
| R02 · Arama ve aktarma | antenna_stairwell fişinde B-17 ile R-09'u ayır | Çıkış seçilirse giriş sütununu öner. Krokinin kopyası kontrol odasında. |
| R03 · Üç kayıt | relay_control bandı, projektör ve daire kaydındaki ortak kesimi bul | Döngü yalıtılır. Tek vaka girişinde merkez kopyası kullanılır. |
| R04 · Kaynak | transmitter_deck bobini ile manifestodaki iki parça satırını karşılaştır | Tek seri iki ayrı nesneyi kapsar. Radyoyu sökmek kaynağı yok etmez. |
| R05 · Talimat | 404, kasa kaydı ve personel kartının tarihlerini denetle | Emri verenle orada bulunanın ayrımını yap. İtiraz açılır. |
| R06 · Yeni yanıt | J7'de iki ayrı soru sor | Canlı bağlantı işaretlenir. Kurtarma gerçekleşmişse operatör arşiv karşılaştırması sunar. |
| R07 · Yardım gönder | B-17 ile krokiyi eşle, komşu merdiveni seç | Yanlış girişte “Bu hat su deposuna gidiyor.” Doğru seçimde ekip yönlenir. |
| R08 · Rapor | Üç savı doğrula, kurtarma durumuna bak ve dosyayı kapat | Bekle, ekibi gönder veya teyitsiz kapat. Son seçimden önce kontrol noktası. |

Doğru kapıya önceden gidildiyse R07 zaten çözülmüştür. Yardım için önce rapor isteme. Doğrudan Röle'ye girişte kurtarma o vakaya yazılır. Üç hikâye raporu olmadan kampanya epilogu açılmaz.

### [ ] I5 — Dokuz savın kanıt koşulları
- [x] Dokuz savda primary_clue ve alternative_fact. DeductionEngine.supported tam ve kısmi rapor, hazır olma ve ipucunda ortaktır. tests/proof_probe.gd 18.432 karşılaştırmayı sınar. tools/analyze_cases.py ek olguları varsayarak alt kümeleri sayar, fiziksel erişimi sınamaz.
- [x] R01 · Arşiv kapısının sağında 3B çift şalter, akım günlüğü ve 404 emri. Kayıtla devre krokisini karşılaştır. Kamu kolunu seçmek diğerini servis olarak işaretler.
- [x] R04 · Kasa ekinde 01 şamdan ve 02 sargı çizimleri, yerinde incelenmiş bobinle karşılaştırma. İki bulmacada da kaynak yoksa hedef açık kalır. Panodan yeniden inceleme, kayıt denetimi ve iki dil. tests/feeder_probe.gd ve docs/relay.
- [x] R05 tarih ayrımı · Kasa eki ile yanık kart varken 9 Kasım 2026 sevki, 14 Kasım girişinden ayrılır. Kartın kimin elinde olduğu ileri sürülmez.
- [x] R05 · Nermin kamu hattı konusunda haklı. Akım günlüğü ve R01 ilk cümleyi doğrular. 404, kasa eki ve kart tarih karşılaştırması hazırsa ikinci ifadeden başla. 404 ve kart iki sırada sunulabilir. Yanıt tutanağa, kapanışa ve dışa aktarılan rapora geçer. tests/arslan_probe.gd, docs/relay/R05.webp.
- [ ] Kayıtlı alternatiflerin saha rotaları ve ortak oyunda sunucu doğrulaması eksik.

E4'teki iki çözümü koru. Yalnız supporting_clues içinde iki kart seçilmesi bazı sonuçlara yetmiyor. 1978 yangın raporu ile envanter, 1984'te sandığı alanın adını ispatlayamaz. Aşağıdaki v2 kuralları yeni raporlarda geçerlidir. Kabul edilmiş eski raporları geri alma.

Kısa adlara sırayla clue_, clue_k2_, clue_k3_ ekle. Artı iki ayrı kaynak, eğik çizgi alternatif anlamında. Ek gözlem aynı delile ikinci oy vermez.

| Sav | Geçerli kaynak kümesi | Yetersiz örnek |
|---|---|---|
| echo_0314 | radio_tape + (stopped_clocks / mirror_uv) veya stopped_clocks + mirror_uv ve zaman karşılaştırması | Saat ve fotoğrafı |
| cursed_candle | cursed_candle + (notebook / burnt_clipping) veya burnt_clipping + notebook ve taban çizimi | Tek EMF taramasının iki görüntüsü |
| antiquarian_kemal | receipt + (police_file / notebook) veya police_file + notebook ve teyitli satış notu | İhtar ve kira borcu |
| resonance_breach | ward_broadcast + (doctor_notes / melted_clock) veya doctor_notes + melted_clock ve ısı izi | Saat ve tahliye emri |
| hydro_alcove | ritual_altar + (quarantine_line / obs_mirror) veya quarantine_line + obs_mirror ve kroki | Aynanın iki görüntüsü |
| broker_hakan | salvage_manifest + (inventory_ledger / fire_report). İmzalı teslim sureti ilk kartın ikinci doğrulama yolu. | İki imzasız eski belge |
| carrier_loop_1978 | relay_tape + (projector_reel / mirror_cctv) | İki benzer gölge |
| copper_resonator_ks78 | copper_coil + (generator_log / safe_manifest) | Kasa kaydı ve genel bakım talebi |
| director_nermin | dispatch_order + (safe_manifest / burned_badge) veya safe_manifest + burned_badge ve tarih doğrulaması | Yalnız soyadı |

Tek bir değerlendirici final, kısmi doğrulama, ipucu ve ağ kararını üretsin. tools/analyze_cases.py ile her bölümdeki on kartın 1.024 alt kümesini ek gözlem açık ve kapalıyken tara. Geçerli en küçük kümeyi ve eksik koşulu kaydet. Veri testi bir odaya gerçekten yürünebildiğini göstermez. C5 rotalarını ayrıca çalıştır.

<a id="bulmaca"></a>

## 12. J — Yedi bulmacanın uygulama kartları

İpucu sırası fikir → mekân → örnek eylem. Oyun gerçek bir değişkeni değiştirdikten sonra anlaşılır sonuç versin. Çözülmüş adımı tekrar yaptırma. Renk, ses, kısa süreli bir yazı veya ince fare hassasiyeti tek zorunlu kaynak olmasın.

### [ ] J1 — Priz ayrılınca kalan ses

- scripts/ui/breaker_panel_overlay.gd içindeki main, hall_bath, living, study_bed bayraklarını CaseState'e taşı. Ana şalter ve dal seçimi ayrı. Radyo beslemesi = (main ve study_bed ve fiş takılı) veya pil var. Saha cihazının pili bağımsız.
- study_bed kapanınca masa lambası söner. hall_bath açıksa koridor aydınlık kalır. Gerçek fişi çek, varsa pili çıkar, analog ibreyi izle. Sesi kısmak izolasyon sayılmaz. Yanlış dalı kapatınca yalnız ilgili oda değişir.
- Yerel güç yokken uzak tekrar duyulur. İlk kayıt henüz yoksa ham gözlemi tut. Sonradan merkez örneğiyle eşleştir. İlk deneme güçsüz başladıysa yeniden takıp çıkarmak gerekmez. Defter bandı ile merkez kopyasını çentik üzerinden eşleştirmek ikinci çözüm.
- “Lamba ve cihaz birlikte mi sönüyor?” → “Çalışma odasını besleyen dalı izle” → “Fişi ve yedek gücü ayır, saha cihazını açık tut.” Dört boolean'ın 16 birleşimini test et. İzole olma ayrı, fişi fiziksel olarak çekme gözlemi ayrı.

### [ ] J2 — İmza mı stok kodu mu?

- [x] J2 (okuyucu & metin) · `doc.hs.ks78.note` iki dilde satış fişi ve satıcı beyanına yönlendirildi; `DocumentReaderOverlay` dil değişiminde (`I18n.locale_changed`) doğrulanmış hotspot işaretlerini korur ve başlık/etiketleri anında yeniler (`tests/story_regression_probe.gd`, `tests/document_probe.gd`).
- [x] J2 ("yalnız 78" ara yanıtı) · `DocumentReaderOverlay.check_partial_code_selection()` ile harfsiz `78` seçiminde `doc.hs.ks78.digits_only` ("Harfler de (KS) aynı mı?") uyarısı TR/EN eklendi (`tests/story_regression_probe.gd`).
- [ ] J2 (fiziksel kâğıt) · Eğik ışık kabartma gölgesi ve arka yüz karbon izi açık.

Fişin önünde satış satırı, kenarında KS-78 ve kaşe, arkasında karbon izi. Eğik ışığı kaydırınca kabartma gölgesi yön değiştirir. İmza ile kodu ayrı işaretle. Kaideyi çevirip yan yana getir veya defter çizimini kullan. Yalnız 78 seçilirse “Harfler de aynı mı?” de. doc.hs.ks78.note cevabını “Kod satış fişinde de var. Satıcı ne demişti?” olarak değiştir. Okuyucu içinde ölçekten bağımsız UV koordinatlarını kullan. Dil değişimi işaretlemeyi silmez. Klavyeyle ön, arka ve kenar arasında gezilebilir.

### [ ] J3 — Camdaki ses

Parmak izi UV altında önce 104, sonra çerçeve altındaki .7 parçasına yöneltir. Görüşü yana kaydırınca aynı kareye girerler. Net fotoğrafla ikinci yol açık. Doku ve shader'da iki defa aynalama yapma. Çerçevenin kapattığı bölümü sayma. Kamera yardımı alt bölgeyi seçince uygun açıya geçebilir. Normal modda yazı görünmez. Gölge geri dönmese de rakam tekrar okunur. Bir sayıyı görmüş olmak radyo bulgusuna otomatik onay vermez.

### [ ] J4 — Karbon kopya

- [x] K04 / J4 · Envanterin ikinci yüzünde 90° adım, satır kaydırma, çift delik ve yırtık, 6 piksel toleranslı hizalama, sütun seçimi. Alternatif saat ve yayın. CarbonSheet durumunu JSON sayılarından geri yükle. tests/seal_probe.gd ara konum ve sonucu denetler. Önceki yükleme regresyonu giderildi. 427 test geçti. docs/ward4/karbon.webp.
- [x] J4 — Aşamalı yardımın 3. düzeyi (`carbon_overlay.gd` 3 kademeli ipucu düğmesi `carbon.hint_1/2/3`, EN/TR ve `tests/story_regression_probe.gd`).
- [ ] Fiziksel dokunmatik cihaz testi açık.

Belge okuyucusunda altta plan, üstte dönebilen çizelge. Üç referans deliği, sol üst çift delik ve sağ alttaki yırtık yön verir. Başlangıç 180° ters ve bir satır kaymış. 90° adım ve satır kaydırma. İki referans 6 mantıksal piksel yakınken oturt. Dokunmatik veya klavye eşdeğeri döndür, satır değiştir, uygula. Oda adını kullanıcı işaretlesin.

Niş sütununda 03:12'de 18°C, 03:13'te 4°C, 03:14'te sensör hasarlı. Kazan sabit. Belgede 14°C fark korunur. Yanlış hizalamada çizgiler ayrık. “Hangi sütun değişiyor?” → “Hekim odasında bir nüsha daha var” → “Çift deliği sol üste getir.” Açıyı, satırı ve doğrulanmayı ayrı sakla. Aynı belgenin iki yüzünü bağımsız kanıt sayma.

### [ ] J5 — Kül ve sevkiyat

İki yönden kül yığılmasını incele, tekerin ittiği ucun koridora baktığını krokiyle eşleştir. Çıkarım nişten ağır bir cismin taşınmasıdır. Faili bu izden seçtirme. Lot 12 mühürlü, el yazısı B4 ek satırı mührün dışında. Oyuncu satırı, imzayı ve sandık etiketini yan yana getirir. Ofis mobilyası seçildiğinde farklı ağırlık kaydı çıkar. Ana kopya okunamazsa doktor klasöründeki numaralı teslim sureti aynı kartı doğrular. Sonuç dolap arkasındaki röle işaretini araştırmaya yöneltir.

### [ ] J6 — İki hat, üç kayıt

- [x] R03 · Panodan veya alıcıdan aç. Makara ve bant ile üç şeritte ±0,1 sn, iki referans, sürükleme ve basılı tutma. Ortak dalga gerçek CC0 kaydının 450 tepe değerinden çizilir. İşaretler 2/6 sn. 03.13 dönüş kanalında ayrı 4,2 sn darbe ve altyazı. tests/console_probe.gd ve docs/relay/kanallar.webp.
- [x] Kule kasası · Kontrol odasının kuzey duvarında bağımsız sürgülü Blender modeli. Kod 1709, yanlış kod ankesör fişine yönlendirir. Erken açmak çıkarım vermez. Kapak yolunun %90’ını almadan manifesto seçilemez ve eylemle alınamaz. drawer_relay hareket kaydı kilit açıldığını saklar. Eski kayıtlar korunur. tests/safe_probe.gd ve docs/relay/{safe,keypad,manifest}.webp (Linux Mesa yazılımsal çizim).
- [x] J6 — Şerit hizalama sıfırlama düğmesi ve koruma denetimi (`relay_test.gd` `reset` eylemi + `relay_console.gd` Sıfırla düğmesi delilleri silmez, izolasyon sonrası kilitli; `tests/story_regression_probe.gd`).
- [ ] Oyuncu seslendirmesi ve bağımsız koğuş/kule ortam katmanları açık.

1. Terminalde merkez, koğuş ve kule şeritleri. Örnek çentikler sırasıyla 2,0 / 3,5 / 1,0 sn. Merkez sabit, koğuş −1,5 sn, kule +1,0 sn kaymalı. İkinci referans her birinde 4 sn sonra. Her iki eşleşme toleransı ±0,1 sn. Gerçek ses geldiğinde işaretleri cue verisinden oku.
2. Adım 0,1 sn, uzun basış 0,5 sn. Düğme ve sürükleme aynı yöntemi kullanır. Çentik, nefes ve vurma ayrı simgeler. Doğru hizalamada “Tekrarlanan kısmı sustur” açılır. Ayrı kaydedilmiş ses katmanlarını kıs. Altta 03:13 hattından “...yan merdiven...” duyulur.
3. B-17 girişini krokiye koy. R-09 için “Bu aktarım ucu. Aramanın başladığı sütuna bak.” Düzeni sıfırlamak delili silmez. Arşivden tek başına girilirse önceki örnekler terminalde bulunur.
4. Kule kasasında “Giriş / aktarma, yalnız numaralar” etiketi. B-17 ve R-09 sonucu 1709. keypad_overlay.gd varsayılan 0314 kullanılmaz. Önceden bilen açabilir. Kaynağı görmeden çıkarım onaylanmaz. Kompleksin tohum kodu korunur.

### [ ] J7 — Bir kayıt yeni soruya cevap veremez

- [x] R06 · Dört uygun iki vuruşlu sorudan iki farklı dizi, iki kanal, tekrar oynatma, kayıttan devam. 6 × 12 sıralı çiftte sabit kanal elendi. Kimlik teyidi yalnız R07.
- [ ] Ortak oyunda istemci paket sırası, gerçek bağlantı kopması ve erişilebilirlik kullanıcı testi açık.

1. Dört zaman yuvasında tam iki vuruş seç. Altı desen var. Cemil'in şeridinde “Dolu yerlere dokunma, boşlukları doldur.” Örnek 1010 sorusuna canlı cevap 0101. Aynı soru ikinci kez kanıt sayılmaz.
2. Deney için sabit yankıdaki tek iki-vuruşlu motifi çıkar. Bu motif ile tersini seçeneklerden çıkar. Böylece dört uygun seçenek kalır. Birden fazla motif eşleşiyorsa başka güvenilir pencere kullan. En az iki farklı soru üretilemeyen düzen kabul edilmez. Canlı hat seçilene göre değişir, kayıt hattı sabit kalır.
3. İki farklı denemeden sonra hangi hattın cevap verdiğini oyuncu işaretler. Yanılırsa “İkinci soruyu değiştirdik. Yanıt da değişti mi?” Tekrar dinle, büyük yuva, klavye, tek basış ve simge görünümü eşdeğer. Zamanında vuruş gerekmez. Adı doğrulanmadan “Mert” altyazısı kullanma.
4. Gönderim kimliği, soru ve yanıt tamamlanınca kaydet. Bağlantı kaybında tekrar komut aynı sonucu getirir. Canlı kişi işareti kimlik kanıtı sayılmaz. Kapıda ekip doğrular. Alternatif yol B-17 ve adresi doğrudan eşleştirip ekip göndermektir. İki rota da teyitli finale ulaşabilir.

**Kabul** altı olası sabit motif ve her birinin dört uygun sorusundan seçilen 12 sıralı çift için test yaz. 72 denemede sabit kayıt hiçbir çiftte iki yanıtı birden geçemez. Oyun kaydı yarıda kalırsa oyuncu yalnız son tamamlanmamış soruya döner.

<a id="hareket"></a>

## 13. K — Animasyon ve sahneleme

### [ ] K1 — Hareketin sahibi ve kesintiler

- B2/B3 fizik denetleyicisi tek başına mekanizma ve collider ilerlemesini yazar. AnimationPlayer yalnız kulp, ibre, düğme, bez ve dekoru sürer. ToolPresenter kameraya bağlı aletin yerel ofsetini değiştirir. WorldEventPlayer yalnız izinli çevre olaylarını ister. Ses sistemi temasları dinler. İki sistem aynı transformu yazmasın.
- scenes/props/<ad>.tscn altında kök, fizik gövdesi, görsel, bağlantı noktaları, ses ve AnimationPlayer. Blender'da metre, uygulanmış ölçek, isimli pivot, hareketli parçaya ayrı mesh. Kablo ve örtüde kısa kemik zinciri. GLB dönüşünden sonra ön yüzü ve ekseni doğrula. Gerekli kısıtları anahtar kareye dönüştür. Kaynağın üstüne sarmalayıcı sahne kur.
- Klipleri ilk denemede 30 fps çiz, süreleri saniyeyle sakla. RESET izi referans pozudur, yüklenen durumu ezmez. Olay anahtarı nesne ID + hareket sayacı + marker. İleri eşik old_p < eşik ≤ new_p, geri yön simetrik. İki kare arasında atlanan temas da bir kez işlenir. Görev sonucu klibin bitiş sinyaline bağımlı olmasın.
- Temastan önce iptal eski duruma, sonrasında onaylı duruma döner. Fizik engelinde kanat kalır, kol serbest, sürtünme durur. Ağ snapshot ve kayıtta sadece poz örnekle. Sahne kapanışında bekleyen tween, sinyal ve sesleri temizle. Eksik klip girdiyi kilitlemez, kritik eksik yayını durdurur.

### [ ] K2 — 24 hareketin zaman çizelgesi

Saniyeler ilk denemedir. Yüzdeler fiziksel ilerlemeyi gösterir. Mekanik engel ve gerçek hız klip süresinden önceliklidir.

| Hareket | Poz ve süre | Temas ve iptal |
|---|---|---|
| door_handle_down | 0,05 boşluk, 0,14 −22°, 0,22 bırak | 0,12 mandal. Kilitli kolda −7° ve tok ses. |
| door_peek / open | 28°/sn ve 100°/sn sınırı, mevcut açıdan | İlk 2° ahşap sesi. Aralıktan tam açarken ikinci mandal sesi yok. |
| door_close | Son 8° fren, son 1° dil oturur | Oyuncu aradaysa kapanış sesi yok |
| drawer_pull | %0–8 kulp, %8–88 ray, son bölüm fren | Hızla sürtünme, fiş birkaç mm oynar. Kapanışta geriye doğru takip. |
| receipt_unfold | 0,12 kenar kalkar, 0,36 düzelir, 0,50 yatar | İki kâğıt sesi. Dünya ve inceleme kopyası üst üste binmez. |
| breaker_flip | 0,08 direnç, 0,11 eşik, 0,18 sabit | Tek devre olayı, ışık 0,04–0,12 sn sonra |
| plug_out | 0,12 kavrama, 0,26 yaklaşık 35 mm çıkış, 0,65 sarkma | Pim ayrılınca elektrik kesilir. Kablo kameraya yapışmaz. |
| plug_in | 0,18 hizala, 0,31 it, 0,40 bırak | Son 4 mm temas, kablo 0,3 sn sönümlenir |
| tuning_knob | Açıyı frekansa bağla, ibre 60–100 ms geriden | Panel kapanınca dünya ibresi aynı değerde |
| cassette_start / stop | 0,09 tuş, 0,16 ivme, 0,32 kararlı, 0,20 fren | Oynatma saati makarayı yönetir. Duraklatmada dönmez. |
| clock_strike | 0,09 tokmak, 0,23 geri, 0,65 dinlenme | Kadran sabit, sarkaç bir kez |
| cloth_reveal | 0,20 kenar, 0,55 katla, 0,80 çöküş | Alttaki etiket ancak görünürken seçilir |
| bundle_slide | 0,65–0,90 sn içinde 30 cm ray | Yatak ayağında dur, güvenli konumu sakla |
| seal_rotate | Serbest dönüş, yardımda 0,35 sn kısa yay | Alt yüz gerçekten görülünce doğrula |
| camera_shutter | 0,04 ayna, 0,08 perde, 0,15 açılma | Kart görüntü hazır olunca gelir. Azaltılmış efektte çakma yok. |
| emf_needle | 0,12 yükselme, 0,35 düşme | Ölçüm gerçek sensörden, yumuşatma yalnız ibrede |
| breath_mark | 0,8 buğu, 1,4 iz, 3,0 çözülme | Maske camda kalır, UV izi kalıcı |
| evidence_overlay | 0,12 aç, 0,10 kapat | İlk karede doğru odak. Düşük harekette anlık. |
| carbon_align | 0,14 hizala, 0,06 esneme | Geçersiz konum cevaba sıçramaz |
| reel_scrub | Tersinir zaman, bırakınca 0,10 fren | Geri sararken replik yeniden tetiklenmez |
| relay_key | 0,03 çök, 0,06 basılı, 0,08 dönüş | Bir vuruş, bir kayıt. OS tuş tekrarını yut. |
| archive_seal | 0,2 kapak, 0,4 kilit, 0,65 mühür, 0,95 dur | Atlamada seçim iki kez uygulanmaz |
| service_unlock | 0,18 mandal, 0,45 sürgü, 0,9 dar ışık | Ekip kamerası veya ses. Oyuncunun konumu değişmez. |
| clock_release | 0,25 röle, 0,7 sonra düzenli vuruş | İfşada kontrol saatine +6° yelkovan, +0,5° akrep |

### [ ] K3 — Birinci şahıs hareketi

- [x] K3 · [Kamera](docs/relay/tool_2.webp) ve [EMF ölçer](docs/relay/tool_3.webp) Blender modelleri tools/model_field_tools.py ile üretilir. Kameranın ToolMount/AimSocket noktası duvar mesafesini ölçer. Offset altındaki görsellerin kendi kırpılmış şeffaf SubViewport alanı var. İlk seçimde yüklenir. Dünyaya ışık eklemez, fotoğraf ve ayna ayrı kalır. 130/180 ms değişim, deklanşör koruması, sönümlü ibre, erişilebilir renkler, 6,7 cm geri çekme. tests/instrument_probe.gd ve tests/mast_probe.gd -- --tools. Görüntüler llvmpipe. Gerçek GPU maliyeti ve el tutuşu açık.

Kamera altına ToolMount, her alete Offset, Visual ve AimSocket. Başlangıçta yalnız kamera kenarı ile EMF ekranı. Görünür tutuş doğal değilse vizör kullan. Var olan SpotLight3D tek kaynak. Alet aynaya, kanıt kamerasına veya duvarın içine sızmasın. İndirme 0,13 sn, görünmezken değişim, kaldırma 0,18 sn. Hızlı 1→2→3 girişinde son talebi tut. Deklanşör beklerken kaynağı silme.

Salınım zemindeki mesafeye bağlı. Başlangıçta kamerada 0,8 cm düşey, 0,3° roll ve alette 1,2 cm tepki. Çömelme 0,20–0,28 sn. Kapsül izin vermeden kamera yükselmez. Duvardan 0,45 m yakında alet 4–8 cm geri çekilir, nişan rayı sabit. Hassas modda istemsiz dönüş, salınım ve FOV sıçraması kapalı.

- [x] 4B radyo kablosunda tek örgü ve 35 kemik. Fiş, masa kılavuzu ve sabit uç arasında eğri uzunluğunu koruyan çözüm yalnız hareket sırasında çalışır. tests/lead_probe.gd ile 201 pozda 213 mm hareketli bölümün en büyük uzunluk sapması 0,061 mm, priz gövdesiyle kesişen örnek sayısı sıfır. tests/supply_probe.gd görsel kontrolü geçti.

Kabloyu Curve3D ile iki uç ve masa kenarı kılavuzuna bağla. Orta noktayı boşluğa göre sarkıt, tabanı sınırla, sakinleşince hesabı durdur. Her kare mesh üretme. Kumaşa dört veya beş kemikli kısa klip, kâğıda iki yüz ve kat ekseni. Görünmeyen dekor tekrar görünürken zamana uygun pozdan sürer. Kritik animasyonları 0,25× hızla önden ve yandan, temasın bir kare öncesi ve sonrasında denetle.

### [ ] K4 — Dört sahne ve dokuz saniyelik kayıt
- [x] CI #85–107 · 21 çalıştırmada alıcı testi eski 03:14 repliğini arıyordu. #100–101 için yağmur testinin gerilim saati f481d6e ile ayrılmıştı. Godot 4.8 temiz kopyada tests/tuner_probe.gd 2 → 0 hata. Artık iki dilde altı altyazının varlığı, sırası ve olay saatinin bantta geçmemesi denetleniyor. tape_probe ve weather_probe sıfır hata. Vaka verisi ve kayıt biçimi değişmedi.
- [x] 02.58 deneyi · Kayıt açılışta 3–12 sn ve alıcıda aynı 9 sn CC0 efekt bandını kullanır. 4,7 ve 7,8 sn darbeleri dosyada, 12,4 sn salon vuruşu ayrı. tools/mix_4b_tape.sh ile yeniden üret. TR ve EN altı zaman işareti, tests/tape_probe.gd, tests/supply_probe.gd, 432 test ve Linux PCK geçti.
- [ ] Gerçek nefes, bant sürtünmesi ve iki dilde oyuncu seslendirmesi eksik. docs/vo_script_tr_en.csv içindeki radio_1047 tek 9 sn ses katmanıdır.

| Sahne | Görsel ve ses sırası | Kaçırılırsa |
|---|---|---|
| Kapı | İlk 3 sn yağmur, 3–12 sn kayıt, 12,4 sn salon saatinden fazladan bir vuruş | Başından itibaren yürünebilir. Vuruşun yönü saha notunda. |
| Priz | İlk 2 sn uğultu söner, 3–6 sn duvarda vuruşlar, 9. saniye uzak tekrar | Belge açıldığında kalan süreyi sakla |
| Koğuş | 1,2 sn kapak, 4. saniyeye kadar ters yazı, merkez “Bunun arkası da var.” | İkinci yüz arşivden okunur |
| Kule | İki kanal 1,5 sn susar. Biri tekrarlar, öbürü boşlukları doldurur. | Seçim öncesi altyazıda kanal numarası. Atlanırsa sonuç defterde. |

**02:58 bandının prodüksiyon metni** 0–0,70 nefes ve sürtünme. 0,70–2,40 Mert “Deneme. Fiş elimde.” 2,40–4,70 “Şimdi bir kez vuracağım.” 4,70–5,70 tek tok vuruş. 5,70–7,80 “Benden önce nasıl…” 7,80–9,00 aynı vuruşun tekrarı ve kesilme. Çentikler 2 ve 6. saniyede. Ayrı dönüş kanalında aynı darbe 4,2. saniyede gelir. Oyuncu kulede ayrı kanalı dinleyince yarım cümleyi anlar. Salondaki ek vuruş ana kayıt dosyasına karışmaz. TR/EN provalarında süre aşılırsa cümleyi kısalt. Erişilebilirlik şeridinde bütün olaylar ayrı işaretlenir.

<a id="final"></a>

## 14. L — Finaller, ortak oyun ve tekrar değeri

### [ ] L1 — Üç kararı birbirinden ayır

- [x] Sıralı kampanya geçmişi StoryRun ve SaveManager.campaigns altında campaign_id ile saklanır. Rütbe ve eski oylar karar vermez. Vaka seçimi → Karasu dosya arşivi, eksik son kararı tamamlama, bitmiş sonuçları açma ve eski kontrol noktasından ayrı sonuç üretme. K06, kurtarma, yayın kararı ve yerel çıktı bağlandı. tests/campaign_probe.gd dört metin sonunu sınar. docs/relay/arsiv.webp.
- [x] Kulede karar güvenle kaydedildikten sonra 9 sn canlı kamera. [Kanal A](docs/relay/end_coil.webp) ve [B-17](docs/relay/end_team.webp) öncesi 1,5 sn sessizlik. Teyit, bekleme ve arama için farklı altyazı, yalnız teyitte üçüncü vuruş. [Yayın](docs/relay/end_go_public.webp) ve [mühür](docs/relay/end_seal_file.webp) anten işaretini farklı etkiler. ESC veya boşluk özet ekranına döner. tests/finale_probe.gd ve tests/campaign_probe.gd. Yağmur testinde sabit 100 değerinin oturum saati tarafından değiştirilmesini önlemek için testin fizik adımı kapalı.
- [x] L1 (eski profil göçü) · `SaveManagerService.migrate_legacy_profile()` ile `campaign_id` içermeyen eski 3-raporluk profiller deterministik kampanyaya taşınır; mevcut `ending_id` korunur, son kararı eksik eski profillerde otomatik ifşa olmadan son değerlendirme açılır (`tests/story_regression_probe.gd`, `tests/campaign_probe.gd`).
- [ ] Bağlantı kesilmesi ve ortak oyun eşzamanlama doğrulaması açık.

**Eşya** A08 için custody = sealed veya sampled. Mühür numarası K05'te sevk satırını kolaylaştırır. Kayıt R03'te ilk çentiği otomatik işaretler. Eksik yardım elle tamamlanır. Yerel mühür uzak kuleyi kapatmaz.

**Kurtarma** rescue = confirmed, team_sent veya unresolved. Ekip B-17 ve doğru kapıyla gönderilir. Canlı yanıt tek başına kimlik teyidi sayılmaz. Operatör döndüğünde confirmed olur. Geçiş yalnız ileri. Ekip yoldaysa beklemeyi öner, erken kapanışta “Ekip yolda” göster. Belirsizlik ölüm ilanı değildir. Son kontrol noktasından devam edilebilir.

**Yayın** scripts/ui/meta_board.gd::evaluate_campaign_ending şu an dolu rank ve çoğunluk üzerinden seçim yapıyor. Eşitlikte eksik oylar otomatik ifşaya dönüşebilir. Yeni oyunda aynı kampanyada üç kabul edilmiş rapor ve açık son karar iste. Önceki kararlar merkezin önerisini etkiler. go_public → true_ending_public ve seal_file → true_ending_sealed kimliklerini koru. Kararı eksik eski profilde son değerlendirmeyi aç. Önceden kesinleşmiş sonu değiştirme.

| Son sahne | Kadraj ve ses | Bedel |
|---|---|---|
| İfşa, teyitli | Kule saati 03:15. “Kapıyı açtılar. Mert az önce saati sordu.” | Tanık isimleri kapatılmış rapor yayımlanır. Nermin hakkında soruşturma açılır. Büro erişimi incelemeye alınır. |
| Mühür, teyitli | Mert “Bu defa ilk ben vurdum.” Mahzen alıcısında bir kıpırtı. | Mert güvende, olayın kamusal kaydı eksik |
| İfşa, teyit yok | Yayın çizelgesinde arama satırı açık | Kamu olayı öğrenir. Canlılık sonucu bekler. |
| Mühür, teyit yok | Dolabın içinden dokuz saniye daha ses | Dosya içeride kalır. Araştırmaya dönme açık. |

Önce kurtarma, sonra raporun akıbeti, son olarak K06 düzeltmesi. Üçten fazla metin kartı yok. Oyun dışına veri gönderme. DossierExporter'a gerçek kararı geçir. SaveManager profilinde campaign_id altında solved_cases, custody, rescue, dispatch_request_id, final_choice, epilogue_seen ve canon_revision sakla. Rütbe ayrı. Farklı yuvalardaki çözümler tek finali açmaz.

### [ ] L2 — Birlikte araştırma
- [x] Ekip raporu · Karasu ve eğitimde iki Godot süreciyle `bash tools/test_coop.sh --report` geçti. Konuk taslağa itiraz edip geri çekebiliyor. Yanıt değişirse onay ve itirazlar sıfırlanıyor. Ayrılan oyuncu beklenmiyor. Oda sahibi ayrı bir düğmeyle son kararı veriyor. Kabul edilen sonuç bağlı konuğa ulaşıyor.

| An | Ekip | Yalnız oyuncu veya ayrılan ekip arkadaşı |
|---|---|---|
| A03 | Teknisyen gücü keser, analist aynı anda kaydeder | Kayıt cihazını masada bırak, dönüşte dinle |
| K02 | Fotoğrafçı izi işaretler, lider plana aktarır | Saklanan fotoğraf plana taşınır |
| R06 | Biri soruyu yollar, öteki dönüşü dinler | İkinci kanal otomatik kaydedilir |
| Son karar | Herkes itiraz bırakır, host açık onay verir | Ayrılan oyuncunun oyu beklenmez, kişisel kayıt ezilmez |

Roller hız ve okunabilirlik kazandırsın. Zorunlu delili tek role kilitleme. Aynı olayda bir oyuncu duvar darbesini, diğeri borudaki cevabı duyabilir. Aynı olay kimliği ve saat kullan. “Tekrar dinlet / işaretle / karşılaştır” sesli sohbetin yerini tutar. Host ayrılan oyuncunun kilidini serbest bırakır. Bir istemcinin geciken animasyonu görevi durdurmaz.

### [ ] L3 — Eğitim ve bağımsız operasyonlar
- [x] Kompleks ve eğitim için ayrı hedefler · data/story/case_complex_karasu.json ve case_00_tutorial.json. Hedef kartı ve defter aynı kayıtlı kanıtları okur. Yeterli kanıt varsa rapor öne gelir. tests/objective_probe.gd iki rotayı, story_regression_probe.gd beş hedef dosyasını denetler. [İki dilde okuyucu ve masa karşılaştırması](docs/portals/README.md#masadan-kanıt-panosuna).
- [x] Karasu Kompleksi · tests/routes_complex.gd gerçek modellerle 156,2 m, yedek geometriyle 164,6 m yürüdü. Dört kapı, UV tuz izi, silüetli ayna fotoğrafı, 12/12 delil ve rapor kabulü sınandı. Yatak odası geçidi açıldı. [Önce ve sonra](docs/portals/README.md) [Kamera çıktısı](docs/portals/route_mirror.webp).
- [x] Ortak oturum paketi · Lobi seçimi, sunucudan görev başlatma, ekip için ayrı hızlı kayıt, Karasu kapıları, delil ve rozet paylaşımı, eğitim ve güç durumu uygulandı. Kabul ölçütleri aşağıda.
  - [x] İki Godot sürecinde konuk ayrılıp geri dönünce kart, UV rozeti, kapı, güç ve yokluğunda bulunan koğuş belgesi gelmeli. Kişisel notlar diğer oyuncuya gönderilmemeli.
  - [x] Oda sahibi ekip kaydını açabilmeli. Tek kişilik kayıt yolu değişmemeli. CX01, TUT01 ve TUT02 doğru oyuncularda çözülmeli.
  - [x] tools/test_coop.sh iki ayrı profille gerçek localhost ENet bağlantısında çalıştı. Kart ve kestirme kilitleri, kayıt yükleme, oda sahibinin ayrılması ve eğitim hedefleri sınandı. CI adımı eklendi.
  - [x] İki 3B oyuncu, yerel ENet · Oda sahibi kart ve koğuş belgesini topladı. Konuk açılan dört kilidi doğruladı, jeneratör ve röle kapılarından yürüdü. İki panoda aynı beş delil kaydedildi. Tekrar için `bash tools/test_coop.sh --world`.
  - [ ] Ayrı bilgisayarlarla gecikme ve ani internet kesintisi, fiziksel erişim kontrolü ve fotoğraf dosyası aktarımı açık.
- [x] Kompleks kayıtları · Blender kaynağı tools/model_ward_register.py. 55 cm masa 78 cm yüksekliğe oturtuldu, mikroskop ile defterin seçim alanları ayrıldı. Oyuncu ışını iki masada da belgeyi seçiyor. Kart kaydı ve 1978 defterinin üçer satırı iki dilde okunabiliyor. Panodan açma, erken erişim yasağı ve kilitler tests/run_tests.gd ile sınandı. Yerel ana paket 474/474.
- [x] Eğitim karanlık odası ve kompleksin üç ana kanadında numaralı çelik girişler. Çerçeve başına bir MultiMesh ve bir Label3D. Dil değişince hedef yazısı güncellenir. Eğitim geçidi 1 × 2,28 m. Kompleks kapılarına çarpışma eklenmedi. tests/run_tests.gd ve [sabit kamera karşılaştırmaları](docs/portals/README.md).
- [x] Kompleksin koğuş ve jeneratör girişleri Türkçe kapalı, İngilizce açık çekildi. Altı kapı ortadan dönerek yolu bölüyordu. Menteşe kenara taşındı. [Önce ve sonra](docs/portals/hinges.webp). tests/run_tests.gd kapalı, 88° ve yeniden kapalı konumları 80 cm genişlikte fizik sorgusuyla sınar.
- [x] Kompleks kapıları hem dünya hem etkileşim katmanında. Kapı testleri oyuncuyu durduran dünya katmanını kullanıyor. Önceki çift katmanlı sorgu tuz izinin seçim alanına takıldı. Depodaki kart kaydı jeneratör ve röle kasasının kilitlerini, taburcu defteri iki kestirmeyi açar. Röle kaydı alınmış eski oyunlar için güvenlik kapıları açılır. Kapalı kapı ipuçları TR ve EN. [Kayıt masası](docs/portals/armory.webp) gerçek modellerle seçildi. İnce altlığın 80 cm kılavuz çarpışması kaldırıldı, 5,35 m raf 2,24 m yüksekliğe oturtuldu.
- [x] Geçici tek oyunculu kayıtta iki belgeyi incele, jeneratör kapısını etkileşimle aç, kaydet ve yeniden yükle. Dört kilit de açıldı, jeneratör açıklığı 1,0 olarak geri geldi. 460 yerel test geçti. İki kilit ipucuyla dil başına 1140 anahtar var. README sayısı craft denetimiyle eşleştirildi.
- [ ] Eski kayıtlardan ve ortak oyunda bütün kilit akışını baştan sona yürüyerek doğrula. Belge üzerindeki baskıyı düşük çözünürlükte okunur hâle getir.

- [x] L3 (eğitim E5 uyumu) · `case_00_tutorial.json` ve TR/EN `q1_tut_protocol` metinleri 4 sn zorunlu karanlık kuralı yerine E5'in "2 sn fener kapalı dinle veya `[X]` ile kaydet" kuralıyla uyumlu (`tests/story_regression_probe.gd`).
- [x] L3 (`ColdCaseEngine` doğrulama & 1.000 tohum) · Kompleksin `complex_orhan_kaya` kaydı hikâyedeki `dr_orhan` anahtarından ayrıldı; `GENERATOR_VERSION = 2`, 20 denemelik tek-çözüm doğrulama/sabit yedek (`FALLBACK_SEED`), doğrulama + eleme yolları, rahat modda (`relaxed_mode`) sayaçsız tamamlama ve 1.000 tohumluk ulaşılabilir oda / tek suçlu / deterministik tekrar testi eklendi (`scripts/core/cold_case_engine.gd`, `data/cases/case_complex_karasu.json`, `tests/story_regression_probe.gd`).
- [x] L3 (2. hikâye turu / NG+) · Tamamlanmış kampanyası bulunan profillerde `StoryRun.second_run_notes()` ile Cemil'in bölüm yorum kanalı (`ngplus.cemil.*`) ve kaçırılmış ifade özeti (`ngplus.missed_testimony`) ilk turu bozmadan `FieldNotebookOverlay` içinde açılır (`tests/g3_matrix_probe.gd`).

Eğitimdeki dört saniye zorunlu karanlık kuralı E5 ile çelişiyor. q1_tut_protocol, yanıtlar ve TR/EN metnini birlikte değiştir. UV ile işaretle, kayıt ve hedefi karşılaştır, örnek dalgada ışığı indir veya kayda devam et. İki kartla deneme raporu gönder. Başarısızlıkta yalnız ilgili istasyon yenilenir.

Kompleks, farklı mekânları tek binada birleştiren bağımsız Büro rekonstrüksiyonu. Rastgele suçlu kampanyayı değiştirmez. Kompleksin Orhan Kaya rolünü hikâyedeki Orhan Alkan ile aynı kayıt anahtarında birleştirme. scripts/core/cold_case_engine.gd için her tohumda bir doğrulama ve bir eleme yolu üret.

| Senaryo | İki iş | Yanlış iz |
|---|---|---|
| insurance_sabotage | Hasar fotoğrafı ile poliçeyi ve kalıntıyı eşle | Bakım sıvısını zaman kaydıyla ayır |
| coverup_1978 | Mühür ve vardiyayı denetle, eksik sayfayı bul | Karbon numarası yeni kopyayı ele verir |
| antique_smuggling | Tartım satırıyla KS-78'i eşle | İzinli mobilyanın ağırlığı farklı |
| illegal_broadcast | Çağrı saati ve sayaç ilişkisini kur | Yayın başka kanattan aktarılmış |
| archive_arson | Kart geçişi ve ilk yanık zamanını kıyasla | Alarmdan sonra giren kişi kurtarıcı olabilir |
| forged_alibi | Parmak izi yüzeyiyle ifade saatini kıyasla | Ortak alette iz tek başına yeterli olmaz |

generate_operation sonrası erişim, olay zamanı, fiziksel iz ve masumların açıklamasını üret. Eleme sonunda tek kişi kalmıyorsa tohumdan deterministik yeni örnek dene. 20 deneme sonrası doğrulanmış sabit örneğe geç. Tohum ve üretici sürümünü sakla. 45 saniyelik muhafazada düzenek kur, kaydet ve çıkış seç. Süre dolunca yalnız muhafaza yenilenir. Rahat modda sayaç kaldırılır. 1.000 tohum için ulaşılabilir oda, tek çözüm ve aynı sürümde tekrar üretim testleri yaz.

İkinci hikâye turunda Cemil'in yorum kanalı, kaçırılmış ifadeler ve ilk teoriyle son kararın kıyası açılır. Değişebilenler dekor yuvası ve olay sırası. Tarihler, ana fail ve fiziksel çözüm sabit.

<a id="teslim"></a>

## 15. M — Uygulama sırası ve kabul

### [ ] M1 — Tek oturumda tek sahne

| Sıra | Önkoşul | Teslim | Doğrulama |
|---|---|---|---|
| 1 | A0–A2 | H1–H3 ve 4B metin düzeltmesi | Tarih kontrolü ve dokuz saniye provası |
| 2 | B1–B4, C1–C2 | Tek odada J1, K1, fiş, ibre, mandal | 16 güç durumu, temas ve kayıt |
| 3 | E2–E4 | I1–I2, I5'in 4B kısmı, J2–J3 ve pilot klipler | İki çözüm, birinde sorgu yok |
| 4 | D, E5–E6, F1–F2 | K3–K4, A08 ve L1 yerel kararı | 4B insan testi ve G kontrolleri |
| 5 | Pilot kabulü | I3, J4–J5 ve Koğuş kanıt kuralları | Arşivden ve hidroterapiden başlayan iki çözüm |
| 6 | Koğuş kabulü | I4–I5, J6–J7 ve L1 | Erken arama ve dört final varyantı |
| 7 | F3 | L2–L3, eğitim ve geçişler | Tek kişi, iki istemci, dört kişi, temiz paket |

İlk iş A0–A1. H–M'yi tek commit içinde kodlama. 4B işlerini bitirene kadar diğer haritaların davranışını koru. Her yeni kural değişikliğinde aynı teslimde veri, kod, çeviri, görsel geri bildirim ve test bulunmalı. Her adımda bir sonraki geliştiriciye kalan tek küçük işi yaz.

#### Örnek teslim 1 — Fiş ve kayıt cihazı

Bu örnek J1'in nasıl bölüneceğini gösterir. İlk denemede dairenin geri kalanını yeniden kurma. Sadece çalışma odasını, ana sigortaya giden bir giriş yolunu ve ilk bant kopyasını çalışır duruma getir.

1. Bir test sahnesine gerçek radyo, priz, masa ve çalışma lambasını yerleştir. Prizin konumunu masa kenarından erişilebilir seç. İki Marker3D ile fişin takılı ve serbest ucunu tanımla. Mevcut aletle ölçülen erişim mesafesini kaydet. Ayakta ve eğilerek fişi seç. Ekranda hangi nesnenin seçildiği kablonun aydınlanan ucundan anlaşılmalı.
2. Kaynak sağlanmadığında oynat düğmesini dene. Mekanik düğme basılır, ibre sıfır kalır. Saha cihazındaki kopya ayrı bir seçenek olarak görünür. Cihazı sessizce dinlemek isteyen oyuncuya “Telsiz bozuk” yazma. Parazit, yerel motor uğultusu ve kopyayı ayrı ses kaynaklarında tut. Yerel motor sesi ile taşınabilir cihazın sesini aynı bus üzerinden topluca susturma.
3. Aşağıdaki durum örneğini yerel testte kur. Bunlar yeni alan önerileridir. Var olan kayıtta bu alanların olmamasını bozulma kabul etme. Kayıt göçü sırasında varsayılan devreler için mevcut power_on bilgisini ve devre sözlüğünü bir kez oku. Sonraki güncellemelerde sahip tek olsun.

```json
{
  "case_id": "case_01_4b",
  "circuits": {"main": true, "hall_bath": true, "study_bed": true, "living": false},
  "radio": {"plugged": true, "battery_present": false, "frequency_tenths_mhz": 1047},
  "experiment": {"phase": "armed", "remaining_ms": 9000, "generation": 3},
  "observations": {"heard.reference": true}
}
```

4. Kablo ayrılmadan hemen önce oyunu kaydet. ESC ile işlemi iptal et. Radyo hâlâ güç almalı. Tekrar çek ve eşik geçildikten sonra belgeyi aç. Motor susmuşken deneyin saniyesi belge açık kaldığı sürece ilerlememeli. Ekranı kapatıp dokuzuncu saniyeye geldiğinde doğrudan hoparlörde ses başlamamalı. Başka odadaki bir konumdan kayıt duyulmalı. Ardından prize takınca yalnız yerel uğultu geri dönmeli.
5. Çözümleyiciye gönderilecek olayda kaynak kimliği, kayıt kimliği, o anki güç durumu, deney kimliği ve oyun saati bulunsun. Aynı kaynak yeniden çalındığında delil sayısı sabit kalmalı. Kullanıcı tükettiği bir ses kaydını istediği kadar dinleyebilir. Oyun kendisini tekrar eden konuşma için yeni puan vermesin.
6. İlk altı saniyede güç yeniden verilirse test “koşul değişti” durumunda sonlansın. Önceki doğrulanmış kanıt geri alınmasın. Bir sonraki deneme yeni generation ile başlasın. Önceki zamanlayıcının geç kalmış çağrısını göz ardı et. Deney güçsüz başladıysa ilk kararlı ölçümde sayacı başlat. Gereksiz fiş çekme döngüsü oluşturma.
7. Teslimde aynı kameradan üç görüntü ver. Birincide fiş takılı, ibre hareketli ve masa lambası açık. İkincide fiş serbest, ibre sıfır ve lamba açık. Üçüncüde çalışma devresi kesik, hall_bath aydınlık, uzak kayıt başlamış. İkinci durum özellikle değerlidir. Oyuncu radyo fişini çektiğinde bütün daireyi yanlışlıkla karartmadığını görür.

**Örnek hata raporu** “İkinci görselde fiş masada fakat ibre hâlâ çalışıyor. Pil yuvası boş. Görsel hareket plug_out temasını geçti. Durum kaydında plugged=true kaldı.” Bu bildirim yeniden üretim için yeterlidir. “Radyo bozuk” diye bırakma.

#### Örnek teslim 2 — Soruşturma rotalarını uçtan uca oyna

**Rota A, fiziksel izlerden ilerleyen oyuncu.** Merkez çağrısını dinle. Salon ve komodin saatlerinin görüntüsünü al. Odadaki radyoda frekansı doğrula ve fişi çek. Cihazın hareketli ibresi durunca banyodan gelen sesi dinle. Yatak altındaki bezden tek şamdan çıkar. Kaidedeki işareti banyo kupürüyle karşılaştır. Satış fişini ve polis ifadesini eşle. Şüpheli ekranına girmeden raporu gönder. Mühürle seçeneğini kullan. Başka hiçbir karta tıklamadan koğuş sevkini alabilmelisin.

Bu rotanın günlük testi soru başına tam iki kaynak göstermelidir. Zaman ve kayıt, şamdan ve kupür, imzalı satış ve ifade. İhtarı okumayan oyuncunun dosyasında ek bakım raporu varmış gibi görünmemeli. Önceki sürümdeki “Her şeyi bul” yönlendirmesi çıkarsa DispatchHintService kontrolünü soru kapsamına indir.

**Rota B, belgelerden ilerleyen oyuncu.** İlk olarak banyoya gir. Ayna üzerinde rakamı bul ve fotoğrafını çek. Günlükteki çizimi incele. Kadranlara bakmadan radyo kaydını doğrula. Güç deneyi yerine merkez kopyasıyla bant çentiğini karşılaştır. Fişin arkasını incele. Defter çizimiyle kupürde aynı kaide görünüyorsa şamdanı ortaya çıkarmadan ikinci soruyu yanıtla. Satış için fiş ve defter kaynağını seç. Arşive kayıt yolunu seçtiğinde yalnız oda kaydı yapılmalı. Bu çözümde erişilemeyen bir nesnenin animasyonu ekran ortasında başlamamalı.

Koğuşta ilk rota arşivden, ikinci rota hidroterapi tarafından başlasın. Kulede birincisi önce 404 emrini, ikincisi önce ankesör fişini bulsun. İki durumda da R05 açılışı oyuncunun daha önce topladığı veriyi tanımalı. Ritim testini birinde kullan, diğerinde adresle yardım gönder. Sonuç metinlerinde “Kendi çağrına karşılık aldın” yalnız gerçekten iki soru tamamlanmışsa yazılsın. Ekibin bulgusunu oyuncu deneyi olarak etiketleme.

#### Örnek teslim 3 — Birinci şahıs animasyonlarını birlikte sınama

Bir hareketi tek başına düzgün oynatmak yeterli değildir. Oyuncu koşarken çekmeceye yaklaşır, dururken fişi görür, kapıyı sessiz aralar, sonra arkasını dönüp kamerayı çıkarır. Aşağıdaki diziyi her ana cihaz değişiminden sonra uygula.

| Giriş dizisi | Beklenen öncelik | Sorun görülürse ilk bakılacak yer |
|---|---|---|
| Koş → sessiz kapı → geri yürü | Hareket serbest, tek kapı komutu, kol sabit menteşeye bağlı | Shift ile E'nin iki ayrı işleyicisi |
| Sürgü aç → anında kapat → tekrar aç | Mevcut konumdan dönüş, tek aktif ray sesi | Geçersiz hareket sayacı ve eski tween |
| Fiş çek → pano → belge → ESC | Dünya temasında tek güncelleme, geri dönüş doğru ekrana | OverlayRouter ve giriş odağı |
| Şamdanı çevir → fotoğraf → cihaz değiştir | Poz sabit, fotoğraf doğru kareyi bekler | Fotoğraf kuyruğu ve cihazın erken silinmesi |
| Ses kaydı → güç kes → sahne değiştir | Yerel kaynak kapanır, eski süre başka vakaya taşınmaz | Olay sahibi ve bağlantı temizliği |
| Canlı ritim → ağdan ayrıl → tekrar katıl | Tamamlanmış yanıtlar tek, seçilen kanal saklı | Host üzerinde request_id ve snapshot sırası |

Karanlık sahnede hareketi okunur yapmak için önce gölge ve yansıma silüetini dene. Çekmece ön yüzü karanlıkta tamamen kayboluyorsa kenar pahına yumuşak bir yansıma ve iç tabana kâğıt kontrastı ver. Fener ışığını artırmadan önce kamera açısını ve ahşabın materyalini kontrol et. Kapı aralığını deneyen kişinin hissedeceği en güçlü işaret, açılan aralıktan zemine düşen ince ışık çizgisiyle boğuk sesin beraber değişmesidir. İki işareti de aynı ilerlemeden türet. Kapının kapalı karesinde sıfırdan başlayan açıklık, aralıkta okunur fakat dar bir çizgiye dönüşür. Karşı oda karanlıksa yapay ışık üretme. Bu durumda ses ve görüş geometrisi yeterli.

**Yayın öncesi gözlem yöntemi** İlk katılımcıya kapının yönünü söyleme. Aralık verdikten sonra “Tam açarsan sence nereye gidecek?” diye sor. İşaret ettiği tarafla gerçek hareketi karşılaştır. İkinci katılımcıdan fişi çekmesini ve ışık davranışını anlatmasını iste. Üçüncü katılımcının sesi kapalı olsun. Sonradan hangi yüzeyle etkileşime geçtiğini ve hangi sesin başka odadan geldiğini açıklayabiliyor mu bak. Sorun çıkarsa giriş kaydı, hedef kimliği, mekanik ilerleme, ses olayı ve ekran görüntüsünü aynı zaman referansıyla kaydet. Böylece tasarım yanılgısı, hatalı input ve fizik uyuşmazlığı birbirinden ayrılır.

### [ ] M2 — Anlatı ve hareket regresyonları

- [x] M2 (otomatik anlatı/bulmaca/hareket regresyonları) · `tests/story_regression_probe.gd` ile `STORY01`–`STORY05`, `PUZ01`–`PUZ03`, `MOT01`, `MOT03`, `END01` (12 kombinasyon) ve `END02` otomatikleştirilip CI iş akışına bağlandı (0 hata).
- [ ] M2 (kalan) · `MOT02` ağdan ayrılma ve insan testi soruları açık.

| ID | Deneme | Beklenti |
|---|---|---|
| STORY01 | Dosyadan önce radyo | Nermin, itiraf ve doğru hat açıklanmaz |
| STORY02 | 02:58, 03:13, 03:14, 03:42 sırası | Kayıt ve yayın ayrılır. İki yerde aynı anda insan gerekmez. |
| STORY03 | İhtarsız, sorgusuz ve kayıt yoluyla çöz | Kulede alternatif adres bulunur |
| STORY04 | Erken yardım, sonra R07 | Bir sevk, bir teyit |
| STORY05 | Eksik karar, iki rapor, farklı yuva | Otomatik ifşa yok |
| PUZ01 | Tek kartı iki araçla tara | Tek kaynak iki delil sayılmaz |
| PUZ02 | J4'te ölçeği değiştir, J6 sessiz | Eşdeğer bilgi ve çözüm |
| PUZ03 | Aynı ritim, ardından farklı iki uygun soru | Yalnız farklı sorular sayılır |
| MOT01 | Temas öncesi ve sonrası ESC | Durum doğru, yinelenen olay yok |
| MOT02 | Kapıda engel, sürgüde ağdan ayrılma | Kilit boşalır, mesh ve collider uzlaşır |
| MOT03 | Güç klibinde sahne değiştir | Eski callback yeni vakaya yazmaz |
| END01 | İki teslim × iki yayın × üç kurtarma | 12 durumda dosya ve diyalog uyumlu |
| END02 | Kompleks sonrası yeni kampanya | Hikâye kayıtları temiz |

**İnsan testi** “Mert'in evde olduğunu ne zaman düşündün? Hangi bulgu fikrini değiştirdi?”, “Yangın ile sandığın çıkarılması aynı olay mı?”, “Kulede ikinci sorunun ne faydası oldu?”, “Son kararında neyi kaybettin?” İlk üçüne beş oyuncudan dördü sahadan örnekle yanıt veremiyorsa önce görsel ve işitsel ipucunu gözden geçir. Son soruda aynı kararı vermeleri gerekmez.

---

## Canlı Oynanış Geri Bildirimi & Öncelikli Paket (29 Aralık 2026 — RTX 4050 Linux/Wayland)

Bu bölüm, gerçek donanımda (RTX 4050 Laptop, Godot 4.8-stable, Wayland) yapılan iki canlı oynanış kaydından (`Ekran Yayını_20261229_163804.webm`, `Ekran Yayını_20261229_164611.webm`) ve kullanıcı geri bildirimlerinden çıkarılan ayrı öncelikli iş paketidir. Tüm oda düzenlemelerinde [GEMINI.md](GEMINI.md) kuralları ve mevcut GPT 6.3 Astra oda tasarım çıtası geçerlidir.

### Tamamlanan Acil Düzeltmeler
- [x] **P0a — Duvar/köşe Z-fighting ve montaj temizliği:** `apartment_4b.gd` (31 -> 0 çakışma) ve `karasu_ward4.gd` (23 -> 0 çakışma) içindeki tüm üst üste binen duvarlar (`Wall_Living_S` × `Wall_Landing_NE`, `Wall_Bath_N` × `Wall_Study_SW`, `Wall_Hydro_N` × `Wall_Office_SW`) ve X/Z köşe T-birleşimleri temizlendi; banyo/sahanlıktaki ham çok parçalı `modular_pipes` kiti kaldırıldı; holdeki `BreakerBox` duvar yüzüne sıfır, metal gövdeli olarak yeniden oturtuldu.
- [x] **P0b — Tam ekrandan atma & Wayland açılır menü duraklatma hatası:** `GraphicsManager.apply_to_tree` açık pencere modu değişikliği yoksa mevcut tam ekran durumunu korur; `SettingsPanel` Görüntü sekmesine Pencere Modu (`Pencere` / `Çerçevesiz Tam Ekran` / `Tam Ekran`) eklendi; `project.godot` için `window/subwindows/embed_subwindows=true` açıldı ve `case_4b_main.gd` içinde başka modal (Kanıt Panosu / Final Raporu) açıkken odak kaybının `PauseMenu` açması engellendi.
- [x] **P0c — `Ctrl` eğilme, tam tuş atama ve Türkçe Ayarlar:** `InputRemapper` varsayılan çoklu tuşları (`crouch`: `C` + `Ctrl`) kaydetme/yükleme ve sıfırlama boyunca korur; `SettingsPanel` tüm 13 hareket/araç/eylem tuşunu listeler, anlık kaydeder ve %100 EN/TR yerelleştirildi (`tests/craft_probe.gd`).

### Öncelikli Açık İşler (Bulut Oturumu İçin Sıralı Liste)
- [x] **P1 — Havada duran sahne nesnelerini gerçek yüzeylere oturt:**
  - Salon sehpasında (`scenes/world/4b/living_room.tscn`, `CoffeeTable_01` üstü) `wine_bottles_01` tek şişeye (`wine_bottles_01_bordeaux`) indirgenip merkeze ve gerçek üst yüzeye oturtuldu; büyüteç, yan sehpa, kanepe yastığı, TV ve kitaplık rafları gerçek AABB yüzeylerine oturtuldu.
  - Yatak odası dolabı (`scenes/world/4b/bedroom.tscn`, `GothicCabinet_01` üstü) üzerindeki `brass_vase_01` gerçekçi 28 cm ölçeğe çekilip dolap üst tablasına sıfır oturtuldu; başucu lambası ve komodin/yan sehpa öğeleri düzeltildi.
  - `tools/audit_room_layout.gd` ve `tests/craft_probe.gd` tüm 4B çocuk `AssetSlot` yüzey temaslarını ve XZ taşmalarını doğruluyor (28 -> 0 hata, ekran görüntüleriyle doğrulandı).
- [x] **P2 — Atmosfer, sis, speküler ve pencere görsel düzeltmeleri:**
  - Yatak odası ayak ucundaki soğuk nokta sisi (`scripts/world/atmosphere_fx.gd`, `apartment_4b.gd`) 16 parçacıklı, düşük opaklıklı, zemine yakın yumuşak buhar hâline getirildi; bez paket ve şamdan net okunuyor.
  - Çalışma odası masasında elektrik kapalıyken oluşan aşırı beyaz speküler parlama (`MoonSpot_Study_N` `light_specular=0.22` + `study.desk` mat ahşap materyal ayarı) tamamen giderildi.
  - `shaders/rain_window.gdshader` içindeki kare blok şehir ışıkları yumuşak odak dışı dairesel bokeh ve sisli silüetlerle değiştirildi (`craft_probe`, `weather_probe`, `desk_light_probe` 0 hata, 3/3 ekran görüntüsüyle doğrulandı).
- [x] **P3 — Ayarlar paneli görsel tasarımı (Atmosfere uygun yeniden tasarım):**
  - [bureau_theme.gd](scripts/ui/bureau_theme.gd) ve [settings_panel.gd](scripts/ui/settings_panel.gd) 3B arşiv masası ve 1978 Büro belgesi estetiğine uygun koyu eskitilmiş kömür-sepya, pirinç çizgili ve sıcak amber klasör sekmeli tasarıma geçirildi.
  - [main_menu.gd](scripts/ui/main_menu.gd) ve [pause_menu.gd](scripts/ui/pause_menu.gd) içindeki Kontroller ekranına doğrudan Ayarlar -> Kontroller sekmesini (`SettingsPanel.open_tab(2)`) açan buton eklendi (`craft_probe`, `menu_probe`, `overlay_probe` 0 hata, ekran görüntüleriyle doğrulandı).
- [x] **P4 — Görev HUD konumu & Final Raporu görünürlüğü:**
  - Görev metni [hud.gd](scripts/ui/hud.gd) içinde 16px yüksek kontrastlı sıcak krem metin ve pirinç çerçeveli kart olarak ekranın **sağ üst** bölgesine taşındı (`ObjectiveTrackerCard`).
  - Soruşturma ilerledikçe ve rapor hazır olduğunda hem HUD görev kartında (`★ FİNAL RAPORU HAZIR — [TAB] -> Final Raporu`) hem [evidence_board.gd](scripts/ui/evidence_board.gd) üst başlık butonunda ve sekmesinde belirgin altın vurguyla kapanış hedefi öne çıkarıldı.
  - Boş panoda (`+ Yapışkan Not`) boş metinle özdeş varsayılan sarı yapışkan not üretimi engellendi ve 0 kanıt durumunda 3 adımlı okunaklı rehber eklendi (`craft_probe`, `objective_probe`, `scene_probe`, `overlay_probe` 0 hata, 4 ekran görüntüsüyle doğrulandı).
- [x] **P5 — Hikâye çekimi, ekran ortası anlatı anları ve sürükleyici tempo:**
  - Yeni [story_beats.gd](scripts/game/story_beats.gd) ve [hud.gd](scripts/ui/hud.gd) içindeki bloklamayan ekran ortası `NarrativeBeatPanel` ile sahneye girişte, 4B'deki kritik odalara ilk adımda (`hallway`, `living_room`, `study`, `bedroom`, `bathroom`), şalter/radyo/yankı ve şamdan/fiş kırılımlarında ve Final Raporu hazır olduğunda tek seferlik vurucu anlatı/iç ses metinleri eklendi (`beat.*`, 17 EN/TR anahtar).
  - Kayıttan devamda tamamlanan eşikler önceden işaretlenerek eski metinlerin tekrarlanması engellendi (`craft_probe`, `opening_probe` 0 hata, ekran görüntüsüyle doğrulandı).
- [x] **P6 — Görev dışı mobilya etkileşimi (Keşif hissi — izole ve dikkatli adım):**
  - 4B'deki 7 görev dışı dolap, çekmece, raf ve kutu (`bedroom.gothiccabinet_01`, `bedroom.nightstand`, `living_room.vintage_cabinet_01`, `hallway.console`, `hallway.cardboard_box_01`, `living_room.side_table_01`, `study.bookshelf`) yalnızca Katman 2 etkileşim tetikleyicileriyle (`kind = "search_prop"`) aranabilir hâle getirildi (`scripts/world/interactable.gd`, `apartment_4b.gd`, `fps_controller.gd`).
  - Görev delillerinden odak çalmaz, `CaseState.mechanisms`/kanıt durumunu değiştirmez, tam EN/TR yerelleştirildi ve `audit_room_layout.gd --strict` (`Layout: []`), `routes_4b.gd`, `contact_probe.gd` ve `craft_probe.gd` 0 hata ile geçti.
- [x] **P7 — Kalan küçük temizlikler:**
  - `data/audio_manifest.json` içinde `sfx_wood_knock` için Kenney Impact (`impactWood_medium_000.ogg`) ve anahtar kelime (`knock`) eşlemeleri + `GameSession.load_audio_stream_safe()` yedek zinciri eklendi; isteğe bağlı insan seslendirmesi (`vo/en/radio_1047.ogg`, `vo/tr/radio_1047.ogg`) `tools/verify_project.py` çıktısında zorunlu CC0 seslerden ayrıştırıldı (`ExperimentTape` yedekli çalışıyor).
  - Çıkış bellek/nesne sızıntılarına karşı `PBRMaterialLoader.clear_cache()`, `UVRevealSurface.clear_cache()`, `GameSession._exit_tree()` toplu önbellek temizliği, `OpeningCall._exit_tree()` sahipsiz düğüm/sinyal temizliği ve `Case4BMain._exit_tree()` eklendi (`0 ObjectDB leak`, `0 orphan node`).
  - [README.md](README.md) içindeki eski `554/554` yerelleştirme sayısı güncel `1097/1097` olarak güncellendi (`craft_probe` 0 hata).


### İlk yönlendirme ve rapor erişimi

- [x] [Eğitim](docs/firstlook/training.webp) başlangıcında bakış ve temas ışını el kitabında. Masa üzerindeki nesneler ayrıldı. Kayıt yüklenirken oyuncunun bakışı korunuyor.
- [x] [4B](docs/firstlook/case_01_4b.webp), [Koğuş](docs/firstlook/case_02_karasu.webp), [Röle](docs/firstlook/case_03_relay.webp) ve [Kompleks](docs/firstlook/case_complex_karasu.webp) açılışlarında hedef ve anlatı kontrol edildi. Diğer dosyalardaki 4B başlığı, yanlış kapanış metni ve hedefin üstüne taşan telsiz bildirimi kaldırıldı.
- [x] [Erken rapor](docs/firstlook/early.webp) görevler açıkken saha hedefini gösteriyor. [Yeterli kanıt](docs/firstlook/ready.webp) sonrası pano tuşu doğrudan [Final Raporunu](docs/firstlook/file.webp) açıyor. Sekmeler kullanılabilir, gönderim oyuncuya ait. Eğitimde iki kanıt test için oyun durumuna eklendi.
- [x] Godot 4.8 ile objective_probe, scene_probe, craft_probe, overlay_probe, campaign_probe, 474 ana kontrol ve iki oyunculu rapor testi geçti. TR ve EN için beşer pano örneği ve değiştirilmiş pano tuşu denendi. Görüntüler Compatibility ve llvmpipe ile alındı.
- [ ] İlk kez oynayanların yardımsız ilk kanıtı bulma, sıradaki hedefi anlama ve raporu gönderme adımlarını izle. Forward+ donanımında okunurluğu ve karanlık sahneleri tekrar değerlendir. Koğuş, Röle ve Kompleks için oda içi anlatı yoğunluğunu 4B ile karşılaştır.

### Saha arşivi ve 8 mm projektör

- [x] [Kayıtların kaynakları ve oyun içi görüntüler](docs/film/README.md) eklendi. Beş vakada yedi delil görüntü açıyor. 4B ilk çağrıya dış çekim, eğitim ve komplekse referans fotoğrafı, yangın dosyalarına kaydırmalı karşılaştırma bağlandı.
- [x] Röle 09'da fiziksel projektörün inceleme ekranından oynatma, iki ses işareti, güvenlik kamerası, duraklatma ve tekrar oynatma tamamlandı. Kanıt olmadan ilgili görüntü açılmıyor. Pano ve saha arasında kontrol geri veriliyor.
- [x] Godot 4.8 yerel 3B sahnede projektör, ses ve tekrar oynatma denendi. Film arşivi testinde yedi bağlantı, dil değişimi, karşılaştırma sınırları ve geri tuşu denetlendi. Türkçe ve İngilizce pano testi on örnekte geçti. Yeni kontroller CI iş akışına eklendi.
- [ ] Gerçek oyuncuların kaydırıcıyı ve filmdeki iki vuruşu yardımsız fark edip etmediğini ölç. Kalan üç Seedance, bir Kling ve 35,25 kredi bu sürümde harcanmadı.

### Vaka dosyaları ve sahada karşılaştırma
- [x] Beş mekân, sekiz kimlik, iki ek fotoğraf, beş son karesi ve dört film oyuna bağlandı. [Kaynak kayıtları](docs/film/wave2.md). Önceki aşamadan kalan 35,25 kredi ve dört ücretsiz video kullanıldı.
- [x] 4B ve Koğuş 4 filmlerinde iki delil de eldeyse duraklatıp fotoğrafla karşılaştırma açılıyor. On üç arşiv bağlantısı, hareketle kesilen açılış, sorgu yüzleri, kayıt değişimi ve üç kurtarma sonucu test edildi.

### Harita ölçeği ve farklı saha görevleri

- [x] Aynı açı ve aynı ışıkla solda önceki, sağda yeni görünüm. [Karasu arşivi](docs/field/case_02_karasu0.webp), [eğitim](docs/field/case_00_tutorial0.webp), [röle](docs/field/case_03_relay0.webp), [izolasyon](docs/field/case_complex_karasu0.webp), [dağıtım koridoru](docs/field/case_complex_karasu1.webp). Karasu arşivinde 5,35 m çıkan raf artık 1,70 m. Raf içeriği modelin ölçülen tabla yüksekliklerine oturuyor. Bina ayak izleri aynı kaldı.
- [x] Kapı ve çekmece anlık. Yeni kanıtı 0,52 saniye, kayıt cihazını 0,75 saniye basılı tut. Nişanı kaydırmak, tuşu bırakmak veya menü açmak işlemi kesiyor. İlk incelemeden sonra yeniden bakmak anlık. Fan ve makara animasyonları elektriğe bağlı.
- [x] 4B’de frekansı bul. Koğuşta [filmi incele](docs/field/fire.webp), kulede kanalları ayır ve kurtarmayı yönlendir. Komplekste [kamera ile açılış saatini eşleştir](docs/field/entry.webp). Eğitimde cihazları kullan. Odalara ve kaydedilen delillere göre yönlendirme eklendi.
- [x] Godot 4.8. 476 ana kontrol, gerçek modellerle raf sınırları, basılı tutma ve kesme, kamera temasları, üç vaka boyunca yürüyüş, Kompleksin 12 delili ve iki oyuncuyla ekip kaydı sınandı.
- [ ] Windows donanımında Forward+ performansını ve ilk kez oynayanların rota bulma süresini ölç. Tüm mobilyaların her açıdan elle kontrolü sürüyor.

### Saha genişletmesi · geçiş ve vaka ipuçları

- [x] Büro eğitim alanından Baskı Atölyesi’ne, Gözlem 4’ten Gece Nöbeti’ne, Röle arşivinden Hat Bakımı’na, kompleks ana koridorundan Sevk Deposu’na kapı açıldı. Yeni alanların brüt ölçüleri sırasıyla 4,5 × 4,6 / 5,1 × 6,2 / 4,4 × 7,4 / 6,3 × 6,5 metre. Ana rota korundu.
- [x] UV mühür deneyi, mühürleme emri ile 56 dakikalık boşluğu eşleştirme, B-17 servis hattı kontrolü ve kasa kapağından beş dakikalık geçiş izini sürme. Her biri kanıt panosuna tek bir yardımcı not ekler. Raporu otomatik doldurmaz. Gece nöbetinin tanığı, oyuncu arkasına bakana kadar kapıda bekler.
- [x] tests/annex_probe.gd dört geçidi FPS kapsülüyle gidiş dönüş tarar. Zemini geçit başına 101 noktada ölçer. Odak, yanlış seçim, not tekrarı, JSON kayıt turu ve tanığın çekilmesini dener. CI listesine eklendi.
- [x] Gerçek varlıklarla ana hikâye ve kompleks rotaları denendi. Kompleks 156,2 m, 12 kanıt ve kabul edilen rapor. Geçiş ve aydınlatma testleri geçti.
- [ ] Yeni alanlarda ilk kez oynayan kişiyle yardım almadan keşif, gerçek Windows ekran kartında Forward+ performansı, iki ayrı bilgisayarda eşli saha turu. Otomatik testler bu gözlemlerin yerini tutmuyor.

### Ana rota · yön bulma, aletle doğrulama ve fiziksel arama

- [x] Karasu ve Kompleks artık 4B varsayılan krokisini kullanmıyor. M ekranı gerçek alanları, dört yeni yan odayı, kilitli geçişleri, oyuncuyu ve arama bölgesini gösteriyor. H yönlendirmesi 4B dışındaki konum hedeflerinde aynı geçit sırasını veriyor. Yeterli kanıt varsa haritadan doğrudan Final Raporu açılıyor.
- [x] İlk açılışta ekran dışına taşan harita metni düzeltildi. Beş vakanın TR/EN açılışları, haritadan rapora geçiş ve eğitim raporu teslimi tests/wayfinding_probe.gd içinde sınandı. 1280 × 720 Compatibility görüntülerinde bina planları kontrol edildi.
- [x] Kompleks izolasyon girişindeki bölme duvarı, raf ve tabela yeniden yerleştirildi. FPS kapsülüyle geçiş kontrolü eklendi. Hastane emri, kart kaydı ve ankesör fişi inceleme sırasında hareket ediyor. Yarım bırakıldığında kanıt eklenmeden geri dönüyor.
- [x] Büro ve Kompleks’te altı hedef, ilk incelemede UV ışığı, ayna fotoğrafı veya EMF ölçümü gerektiriyor. Doğru tuşlar oyuncunun ayarlarından okunuyor. EMF seçildiği anda ilk örneği alıyor. tests/handling_probe.gd hem hatalı hem doğru alet kullanımını deniyor.
- [x] Yerel 476 test, fizik tabanlı ana hikâye, 12 kanıtlı kompleks rotası ve yeni testler geçti. Cihaz ve ilk oyuncu gözlemleri önceki bölümdeki açık maddede izleniyor.
- [ ] Haritadaki geçitler oda düzeyinde. Mobilyaların arasından otomatik yürüyüş rotası hesaplanmıyor. Harici oyuncuyla yön bulma süresini ölç.

### Oynanabilirlik turu · İzolasyon ve gece nöbeti

- [x] Kompleks, Büro, Koğuş ve Röle için duvar kaplamalarını, zemin ölçeğini, lambaları ve geçişleri yeniledim. 4B bölümünün kendi mimarisini korudum. Blender kaynakları tools/model_infirmary.py içinde. Koğuşun iki ayrı 04 yatağı, aradaki boş karyola, pencere, radyatör ve perdeler sahnede.
- [x] Hasta kayıt arşivindeki kırmızı çekmece açıldığında 04 anahtarı görünür. E bırakılırsa alma veya çevirme iptal olur. İç sürgü kestirmeden geleni içeride bırakmaz. Sağ perdeyi çekmek panoya ek bir tanık notu kazandırır. Bu araştırma isteğe bağlı. Eski kayıtlar ve ana rapor rotası korunuyor.
- [x] Beş metal masada toplam 30 gerçek çekmeceyi raylara bağladım. Beş ayrı fotoğrafın arka notu var. Karanlık oda ve yangın arşivinde pozları kaldırmak mümkün. Masa testi yerel model paketiyle çalışır. CI ortamında bu modeller bulunmadığı için yeni bağımsız fizik kontrolü özgün nöbetçi dolabını kullanır.
- [x] Başlangıçta eğitim, röle ve kompleks için ayrı arşiv notları ve hedef metinleri var. Kompleks özetinin okunmamasına yol açan eksik summary_key eklendi. İzolasyon haritada kilitli başlıyor. Anahtar ve sürgü ayrı adımlarda harita hedefini değiştiriyor.
- [x] Godot 4.8 yerel testlerinde ana paket 476/476, iki 4B rotası, üç bölümlü yayın rotası ve 12 kanıtlı Kompleks raporu geçti. İlk testte çekmece ön yüzü anahtarı seçmeyi engelliyordu. Anahtarın konumu ve ışın önceliği düzeltildi. Kapının önceden açık olduğunu varsayan iki kontrol güncellendi. Kapalı ve açık fizik geçişleri, iç sürgü, yarım bırakma, geri yüklenen kayıt verisi ve beş haritada rapor düğmesi denendi.
- [x] Godot Compatibility kamera karşılaştırmaları docs/field/isolation-pair.webp ve docs/field/night-shift.webp içinde. Geçiş öncesi ve sonrası aynı kamera ve fener ayarları kullanıldı. Mevcut Higgsfield görselleri yeniden kullanıldı.
- [ ] Ekip oturumunda yeni yan görev eşyalarının eşzamanlı kullanımı, hedef dizüstünde 1080p Forward+ performansı, yeni oyuncuyla bağımsız yön bulma testi ve gerçekçi el/karakter animasyonları açık. Ses manifestinde 12 eksik efekt var.

### Beş harita · Yerleşim ve çevresel anlatım

- [x] 38 alanın dış sınırlarını ve kayıt kimliklerini korudum. Kompleks’te 84 m² banyo üç kullanım alanına ayrıldı. Aynanın solunda duşlar, sağında soyunma bölümü var. Yatak odasında ceviz paravan, çalışma odasında okuma köşesi, ana koridorda çift gişe ve bekleme bankları, tedavi ve enerji kanatlarında pompa ve panolar var. Geçidi örten rafı Koğuş koridorunun yan duvarına taşıdım.
- [x] 4B’de Mert’in zarfı sahanlıktaki posta kutusundan çekilir. Büro karanlık odasında, Koğuş gece nöbetinde, Röle hat bakımında ve Kompleks jeneratör girişinde kırmızı çarkı basılı tutmak görüntüyü ve defter notunu açar. İlerleme bırakınca geri döner. İsteğe bağlı notlar aynı kanıtı ikinci kez saydırmaz.
- [x] Dokuz özgün GLB için kaynak tools/model_wings.py. Daha önceki görseller tekrar kullanıldı. docs/field/rooms.csv 38 alanda merkez konumuna göre 464’ten 603’e çıkan AssetSlot sayısını ve 39 yeni sabit donanım grubunu ayrı gösterir. Dışarıdaki sokak lambası iki sütunda da hariç. Bunlar benzersiz model sayısı veya kalite puanı değil.
- [x] Godot 4.8 Compatibility ile aynı açı ve ışık ayarlarında karşılaştırma solda önce, sağda sonra olacak şekilde docs/field/complex-wings.webp ve docs/field/case-fittings.webp içinde. tools/room_portraits.gd 38 ana açı ile altı ek açıyı yeniden üretir.
- [x] Yerel testlerde 476 kontrol geçti. İki 4B rotası, öykü rotası, 12 kanıtlı Kompleks raporu, dört ek bölüm, yön bulma, çekmeceler, anahtar ve perde kontrol edildi. tests/occupied_probe.gd çark ve zarf erişimini, bırakmayı ve kayıt verisini sınar. Gerçek modeller yüklendiğinde yeni yerleşimlerin fizik gövdelerinde kesişme de arar. İlk taramada bulunan çakışmalar düzeltildi.
- [ ] Yeni donanımların eşli oyunda aynı anda kullanımını, bağımsız bir oyuncunun ipuçlarını bulma süresini ve RTX 4050 üzerinde 1080p Forward+ kare sürelerini ayrıca ölç.

### Gece sahneleri · 4B dışındaki dört harita

- [x] Büro, Koğuş, Röle ve Kompleks’te birbirinden farklı 32 noktada dokuz kemerli pencere, dokuz kablolu röle panosu ve 14 aydınlatmalı kayıt panosu yerleştirildi. Yeni modellerin Blender kaynağı tools/model_night.py. Yağmur katmanı, bakış açısına göre kayan dış görünüş, hareketli sinyal ekranları ve mobilya altındaki yumuşak gölgeler eklendi. Sabit zemin gölgeleri harita başına bir MultiMesh kullanıyor.
- [x] Kompleks dairesine baskılı duvar deseni ve yatağa kumaş simülasyonundan gelen örtü eklendi. Banyo aynası ile hasta arşivinin aydınlatması yenilendi. Pencere konumunda kalan beş eski aksesuar kaldırıldı. rooms.csv önceki a2112e7 ölçümüdür. Pencereler dekoratif, duvar geçişleri ve vaka kanıtları korunuyor.
- [x] Mevcut Higgsfield görselleri cam ve belge dokularında tekrar kullanıldı. Yeni ücret veya kredi tüketimi yok. Kompleks raporu, hikâye rotası, ışık bölgeleri ve yerleşim testleri geçti. Ses iş parçacığının kapanmasına süre verilerek yerleşim testi çıkışındaki kaynak uyarısı giderildi.
- [ ] Forward+ altında hedef ekran kartında gece ışıklarının maliyetini ve 1080p görüntüyü doğrula.

### Vardiya donanımı ve oda kontrolü

- [x] Blender kaynaklarına yedi özgün model eklendi. İlaç rafı, keten takımı, evrak sepeti, kablolu santral, opal aplik, borulu çelik kafes ve çift taraflı levha. Modellerin kaynağı `tools/model_shift.py`.
- [x] Büroda baskı atölyesi ve karanlık oda, Koğuşta gözlem, arşiv ve hidroterapi, Rölede kumanda ve verici, Komplekste gişe, konut, yıkanma ve güç bölümleri ayrı ayrı düzenlendi. Merkezde yön şeritleri, teknik bölümlerde aşınmış kaymaz sac kullanıldı.
- [x] Karasu banyosunda iki bankın geçişi, etkileşim mesafeleri ve ışık bölgeleri denetlendi. Oyun kamerasında tavan ile floresan, aplik ile dolap ve gözlem penceresi ile raf çakışmaları için konumlar değiştirildi. Mevcut 4B referans olarak korundu.
- [ ] Hedef donanımda Forward+ ışık maliyeti, özellikle açık kapılardan görünen komşu odalar ve 1080p hareketli görüntü ayrıca ölçülecek.

### Oda geçişleri ve saha yönlendirmesi

- [x] Beş vakada H ile 24 saniyelik yönlendirme ve haritada Geçişi göster düğmesi. İlk ulaşılabilir kapı, oda değişince bir sonraki geçiş ve tanımlı inceleme noktaları gösteriliyor. Haritasız modda işaretçi kapalı.
- [x] İzolasyon kapısında kırmızı çekmece, görünür anahtar, kapı ve perde sırası. Geçici arama odağı kayda yazılmıyor. Görev kartı ile harita aynı kuralı izliyor. Rapor hazır olduğunda kart ve harita raporu öne alıyor.
- [x] Koğuş ve Kompleks içindeki dört ahşap rafta tahta yüksekliklerine göre çamaşır, dosya ve kutu yerleşimi. 4B referans dairesinin mobilyaları korundu.
- [x] Türkçe ve İngilizce ilk yönlendirmeler, kilitli geçiş, anahtarı alma, haritasız mod, süre sonu ve beş vakadan rapor sekmesine erişim gerçek Godot sahnelerinde sınandı.
- [ ] İlk kez oynayan biriyle yönlendirme sürelerini ve 1080p Forward+ donanım performansını ölç.

## Vakalara özgü soruşturma yolları

- [x] 4B’deki frekans arayışını diğer vakalara taşımadan Koğuşta hastanın son yürüyüşünü ses ve ayak izleriyle canlandır. Saat ve tahliye emri önkoşul. Defterden karşılaştırma da açık.
- [x] Röle 09’da doğru girişe gönderilen ekibe Hat Bakımı’ndan güç sağla. Yarım dönüş kurtarma sayılmıyor. Operatör yolu korunuyor.
- [x] Kompleks’te dakika sürgüsünü kaldır. Kartın geçtiği kapıları zaman sırasına koy, çatıya sapan izi ele. Kart sahibinin kimliği bu kanıtla kesinleşmiyor.
- [x] İzlerin üzerinde oyuncu çarpışmasını, yanlış sırayı, yarım müdahaleyi ve kayıt dönüşünü denetle. Kompleks rotasında yanlış kolu geri alıp final raporuna ulaş. 476 temel test geçti.
- [ ] İlk kez oynayan birinin yönlendirmesiz hangi yolu seçtiğini ve nerede tekrara düştüğünü gözlemle.

## Keşif, belgeler ve merkez konuşmaları

- [x] Eğitim dışında görev başlığını koru. Adım adım yönlendirmeyi varsayılan olarak kapat. Harita, defter ve raporda sıradaki çözümü gizle. H ile isteğe bağlı yardım ve hazır olduğunda final raporu kalsın.
- [x] Radyo kadranından hedefi ve hızlı ayarı çıkar. İbreyi sürükleme, tekerlek, oklar, değişken parazit ve görsel dalga ile arama sağla.
- [x] İhtar, polis dosyası, kupür ve günlüğü okunur metne çevir. Belge açılınca dosyalansın. Makbuzdaki silik iz ile gerçek karşılaştırmalar oyuncuya kalsın.
- [x] TAB panosunda kart numarası, çizgili kişisel not, Enter ile iğneleme ve açılır araç çubuğu kullan.
- [x] 4B, Koğuş, Röle ve Kompleks için beş kısa İngilizce merkez repliği hazırla. Sound ile üretilen erkek sesi isteğe bağlı ve başlangıçta kapalı. Konuşma altyazısı arayüz dilini izler. Ortam ses açıklamaları bağımsızdır.
- [ ] Oyuncuyla ses tonunu değerlendir. Henüz tam dublaj yok.

### Oyun ekranından saha denemesi · Büro, 4B ve Koğuş

- [x] Godot 4.8'de 800 × 450 Compatibility ile aralıklı kareleri incele. Yürüme ve bakış betikle yönetildi. Çarpışmalar, etkileşim süresi, kapılar ve oyun içi kayıtlar etkin. Yazılımsal çizimin bekleme süreleri ölçüme dahil. Ses ve gerçek ekran kartındaki akıcılık değerlendirilmedi.
- [x] Büroda masadan ayrılmadan raporun açıldığını gözle. Artık iki kayıttan en az biri UV, kamera veya EMF ile sahadan gelmeli. Eğitimde tekrarlanan mesajı kaldır, şamdanı yükselt ve ölçüm alanlarını hizala.
- [x] 4B'de ihtar, salon saati, polis dosyası, TAB ve rapor ekranını dene. Rehber kapalıyken saat, kristal, ayna ve şamdanın gözlenen durumunu anlat. Çözüm ipucunu rehberli moda ayır. Kısa hedefi içerik boyuna getir, ilk karede gerçek oda adını göster, anlatıyı görüş hattından aşağı al. Kaset yazısında büyük altyazı ayarını uygula.
- [x] Koğuşta 8 bulgu, UV, fotoğraf, çekmece, yangın filmi, saha defteri ve harita denendi. 20 cm aralıklı rotada gözlem yatağı ile ilaç kutusu ve sandalye arasından arşive ulaşılamadı. Sandalye ve kutuyu duvara yaklaştır. Aynı rota görüntüsüz tekrarda iki arşiv belgesine de ulaştı. ward_probe üç farklı hizada oyuncu kapsülünün geçişini denetliyor.
- [x] Yerel ana pakette 476 kontrol geçti. ward, occupied, handling, objective ve tape kontrolleri geçti.
- [ ] Düzeltmeler sonrasında serbest oynayan ilk oyuncuyla yön bulmayı ve normal donanımda ses, altyazı zamanlaması ile akıcılığı değerlendir.
- [x] Röle kontrolünde imzalı sevk emri, üç kanallı kayıt, kasa ve verici incelendi. Rota araması verici eşiğinde durdu. İleri tuşuyla geçilip bakır rezonatör alındı. Bu tek denemeye dayanarak kapı çarpışması değiştirilmedi.
- [x] Altı yeni gözlem metniyle dil başına 1355 anahtara çıkıldı. README güncellendi, craft_probe yeniden geçti.
- [x] Kompleks girişinde dosya kendiliğinden sayaca ekleniyor, KS-78 manifestosu boş bir kâğıt gösteriyordu. Nöbet devri ile sevk nüshasını doğrudan okunabilen ve panodan yeniden açılabilen belgeye çevir. TR ve EN için ayrı ayrı 1280 × 720 Godot ekranında kontrol edildi. Sayaç 1359 dil anahtarına ulaştı. Belgeyi keşiften önce açmama ve keşiften sonra panodan erişim kontrolleri eklendi.

## Saha turu — deliller, sesin kaynağı ve kayıt

- [x] 4B holü ve çalışma odası. Dolabın, saksıların ve konsolun gerçek model sınırları ölçüldü. İki kapı arasındaki dolaba beş eşya grubu yerleştirildi. İlk denemedeki taşmalar düzeltildi. craft_probe yüzey ve sınır kontrolü geçti.
- [x] Tek kişilik oyunda kanıt, kapı, defter ve rapor değişiklikleri ile hareket sonrası otomatik kayıt. Son notla birlikte çıkış, devam etme ve ayrı elle kayıt yuvası resume_probe ile sınandı. Serbest dolaşım ve ekip kayıtları ayrı tutuluyor.
- [x] Tek sayfalık belgeler, ayrı inceleme ve karşılaştırma araçları, analog radyo, sönen ekipman göstergeleri, vaka soruları, sayfalı rapor, fotoğraf albümü ve 4B'de üç baskıyla açılan dokuz saniyelik karşılık. TR/EN 1390 anahtar.
- [x] Büro TUT00–03. Eğitim belgesi, UV, fotoğraf ve haritadan rapor. handling_probe ve wayfinding_probe.
- [x] 4B A01–08. İki fizik rotası, arşivde yanlış ve doğru ses kaynağı, gazete, ayna, ifade, saatler, dosya, sayfalar ve devir. routes_4b, interview_probe, custody_probe ve routes_story. A08 bölüm aktarımında iki seçimle ve kayıt yüklemeyle kontrol edildi.
- [x] Koğuş K01–07. Saat farkı, yangın yeri, kül, karbon, sevk, nöbet ve rapor. ward_probe, seal_probe ve routes_story.
- [x] Röle R01–08. Devre, çağrı, ayırma, seri, itiraz, canlı hat, ekip dönüşü ve rapor. feeder_probe, arslan_probe, console_probe, rescue_probe ve routes_story. İki final de geçti.
- [x] Kompleks CX00–07, CX_DUTY_KEY ve CX_ISOLATION. Anahtar ve karşılaştırma ayrıca isolation_probe ile denendi. routes_complex 155,8 metre, 12 kanıt ve teslim.
- [x] Görev kapsamı otomatik Godot rotaları ile odaklı mekanik testlerinin birleşimidir. Bazı testler hazır kanıtlarla başlıyor. Geçici izleyici 36 hedefte çözümü gördü. A08 seçimle sonraki bölüme geçiyor. Ana test 484/484 ve kanıt kombinasyonları 18.432/18.432.
- [ ] Son sürümde beş vakayı baştan sona insan oyuncuyla, gerçek sesle ve hedef Windows donanımında dene. Görüntülü 4B oturumu salonda bellek sınırına ulaştı. Diğer testler ayrı süreçlerde tamamlandı. Yeni seslendirme veya Higgsfield harcaması yok.
- [x] Son hol görüntüsü kapı kapalı, açık ve çalışma odasının içinden tekrar alındı. İlk CI çalışmasında eksik isteğe bağlı ses dosyası derlemeyi durdurdu. Vuruşu güvenli ses yükleyicisine taşıdım, altyazıyı sesten ayırdım ve GDScript taramasına bu hata için denetim ekledim.

## Gece kayıtları — oyun akışı ve fiziksel etkileşim

- [x] Beş vaka için ciltli saha defteri ve vakadaki bulgularla değişen sorular. Kanıt inceleme ekranı yenilendi. Boş kâğıt yerine çevrilebilen fotoğraf ve arka yüz eklendi.
- [x] İngilizce dört saha kaydı üretildi ve dinlendi. 4B bandı, görevlinin aklanması, canlı hat sınaması ve mükerrer yatak bulgusu kayıtları açıyor. Defterden tekrar dinlenebiliyor. İngilizce ses tercihi ve konuşma altyazıları ayrı kalıyor.
- [x] Tutma ve uzanma animasyonları için beş parmaklı eldiven, parmak eklemleri ve bilek hareketi eklendi. Eğitim turunda 5 bulgu, koğuş turunda 9 bulgu görüldü. Sanal ekran ve otomatik kontrol kullanıldı.
- [ ] Vakalara özgü yeni olayları ve seçimleri sahada sınayıp kapanışa bağla. Cihazı kavrama ve elin yüzeye teması için ayrı kontrol yap. Görsel karşılaştırma ve temiz derlemeyi tekrar doğrula.

## Gece vardiyası · 4B’den Röle’ye devamlılık

- [x] Tek kişilik soruşturmalarda isteğe bağlı beş sahne. Eğitimde UV negatifi, 4B’de dokuz saniye geciken kendi yürüyüşün, koğuşta açık veya kapalı bırakılan gözlem kapısı, Röle’de parazitsiz kurtarma çağrısı ve kampüste içeriden kapatılan izolasyon. Raporu bu ek koşullara bağlamadım. İşbirliği modunun ağ protokolü aynı kaldı.
- [x] Soruşturma defterine bağlama göre bir soru, kapanışa sahne sonucu eklendi. 4B’nin ikinci görüntüsü koğuşa, kapı seçimi Röle’ye ve arşivdeki sona taşınıyor. Eski kayıtlar bu ek alanlar olmadan açılıyor. Bir sahne sürerken yükleme yapılırsa sayaç baştan başlar. Sonuca ulaşıldığında not korunur.
- [x] Girişte geçici yer, gerekçe ve defter bilgisi. Normal oyunda kalıcı görev kutusu kalktı. Eğitim, rehberli oyun ve rapor erişimi korunuyor. Dört İngilizce saha kaydı için ayrı ses seçeneği, iki dilde altyazı ve defterden tekrar oynatma var.
- [x] Karanlıkta ve ışıkta farklı görünen eldivenin parmak eklemlerini saha cihazlarına bağladım. İlk denemede parmaklar ölçüm ibresini örtüyordu. Tutuşu indirip iki cihazı aynı açıdan yeniden kontrol ettim.
- [x] Yeni karşılaşma testi beş kayıt dönüşünü, görüş ve ışık şartlarını, duraklamayı ve kurtarma onayını kapsıyor. Kampanya testi iki farklı kapı sonucunu ve 4B fotoğrafının yeni kampanyaya sızmamasını sınar.
- [ ] Tüm alternatif sonları elle oynamak, bağımsız ilk oyuncu denemesi, hedef bilgisayarda 1080p yüksek ayar ölçümü. Saha sesleri dört kısa kayıtla sınırlı. Tam İngilizce dublaj ve tam vücut animasyonu açık.
- [x] Dosya sekmeleri, rapor düğmesi ve kanıt kaynağı aynı vaka durumunda 1280×720 çözünürlükte karşılaştırıldı. Ses, belge ve görüntü kartlarının simgeleri farklı. Rozet alanı boşsa eşyanın bulunduğu oda yazılı. Soru ve kanıt seçimi oyuncuda.
- [x] Godot sanal ekranında otomatik girişlerle eğitim 305 saniye, koğuş 306 saniye, Röle 306 saniye, kampüs 346 saniye. Sırasıyla 5, 9, 6 ve 12 keşif. Bu turlar geliştirme sırasında alındı. Röle’de otomatik rota bakır bobine ulaşamadı. Son görevler ayrı CI senaryolarıyla sınanıyor.
- [x] Röle’de kasa kodunu girmeden ilerleyen otomatik tur kapalı verici odasında kaldı. 63a3a1a CI rotası kasayı açarak bobine ulaştı ve iki kampanyayı tamamladı. Varsayılan panel, belge ve çağrı mesajlarında 13 doğrudan tarif yerine eksik parça, hat durumu ve operatör konuşmaları var. İsteğe bağlı rehber metinleri iki dilde ayrıca sınandı.
- [x] 4B turu 7 dakikayı geçti. Kapı, şalter, dosyalar, radyo kaydı, fiş, çekmece, ayna, gazete ve yatak odasını denedim. Banyoda kırmızı bant çözümü söylüyordu. Aynı 8 saniye kalmış durumda eski ve yeni HUD’u Godot’ta karşılaştırdım. Normal modda artık yalnızca parazit, kayıt tuşu ve süre beliriyor. Fenerin etkisi durum yazısından anlaşılabiliyor. Tam tarif rehber modunda kaldı.

## Yeni tek oyunculu dosyalar · sahada doğrulama

- [x] Ana menüden açılan yeni vakalarda ve bu kampanyaların devamında defterin ilk sorusu ve raporun kabul şartı ortak. Eski kayıt, eğitim, serbest dolaşım ve ekip sürümü önceki kuralları koruyor.
- [x] 4B’de fişi çekilmiş alıcı ile açılmış paketteki pirinç gövde arasındaki EMF farkı. Ölçüm sırasında teması kaybetmek o örneği iptal ediyor. İki örnek ile dokuz saniyelik dönüş ayrı kaydediliyor. Fizik rotası 27,7 metre ve kabul edilen raporla tamamlandı.
- [x] Koğuşta yangın kökeni, zaman aralığı ve görevlinin izini kül veya uyarı saatinden kanıtlama. Röle’de kaydı ayırma, iki farklı soruya yanıt alma ve ekip sevki. Kampüste çift bileklik, röle kaydı ve aynadaki kişiyi fotoğraflama. Sayaç doldurarak vaka süresi uzatılmadı.
- [x] Koğuşta ve Röle’de hareketli silüetler, ayrı ses ve ışık. Ayarlarda dört sekme yenilendi. Metin uzunluğuna göre bildirim süresi ve konuşma sırasında bildirim erteleme eklendi.
- [ ] İlk kez oynayan kişilerle doğal bölüm sürelerini ölçmek. Otomatik yürüyüş ve kurgu testlerinin süresi oyuncunun çözüm süresi sayılmıyor.
- [x] 4B’de üç rafta aynı açıdan önce ve sonra karşılaştırması yapıldı. Ansiklopedi dizisi içe aktarılan modelin gerçek merkezine göre oturuyor. Salonda saat yeniden görünüyor. Koğuş ve kampüste raf yükseklikleri ve kampüsteki masa üstü dizisi düzeltildi.
- [x] Fotoğrafta basılı tutarak üç kat büyütme, kontrast, negatif ve mor ışık ayrımı aynı görselde denendi. Rehbersiz oyunda albüm cevabı etiketlemiyor. Silüetlerin saydamlığı uyumluluk modunda da malzeme üzerinden değişiyor.
- [ ] Her odadaki her eşyanın temasını farklı görüş açılarından tek tek kontrol etmek. Otomatik yerleşim testleri tüm görsel kusurları yakalamıyor.

## Saha defteri · kaynaklı notlar

- [x] Dört vakada 17 araştırma aşaması için doğal soru, istenirse bağlam ve ikinci istekte yöntem. Rehbersiz rapor ilk eksik saha sorusunu gösteriyor. Yardım defterden veya telsiz yardım tuşundan çağrılabiliyor.
- [x] Keşfedilen iki belgenin metnini yan yana açma, kaynaklı not yazma ve defterdeki kaynak satırından ikiliyi geri çağırma. Okumak kanıt üretmiyor. Eksik veya aynı iki kaynağı içeren işlem reddediliyor. Eski notların biçimi korunuyor.
- [x] İzolasyon sorusu sahnedeki yatak sayısıyla tutarlı. Söküm belgesi sahte olduğunu başlığında ilan etmiyor. Koğuşta süre doğrulama ile kaynak karşılaştırma ayrıldı.
- [x] Dört vakada TR/EN defter, yardım, not, JSON kaydı ve iki kaynağı yeniden açma testi. 1280 × 720 Godot görüntüleri tüm kanıtlar test verisi olarak yüklenerek karşılaştırıldı.
- [ ] Yardım istemeden çözüm süresini yeni oyuncularla ölçmek ve not ekranını küçük monitörlerde uzun kullanıcı metinleriyle sınamak.
- [x] 960 × 540 İngilizce koğuş ekranında uzun not iğnelendiğinde altta kalan kaynak satırı artık otomatik görünür. Deneme iki dilde ve dört vakada 1170 karakter, disk kaydı, dil değişikliği ve bağlantıdan yeniden açmayı içeriyor.
