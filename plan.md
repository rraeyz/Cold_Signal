# Cold Signal | Daire 4B • 03:14

**Uygulama planı · 23 Aralık 2026 · incelenen main: f048725 · Godot 4.6.2 / Forward+ / Jolt**

> Oyuncu kendi yaptığı bir deneyi hatırlasın. “Şalteri ben indirdim. Radyonun fişini de çıkardım. O hâlde az önce kaydettiğim dokuz saniye nereden geldi?”

Bu dosya geliştirme sırasını belirler. Eski PLAN arşivde, YAPILACAKLAR.md görsel hata geçmişi, MASTER_PLAN_M12_M25.md uzun vadeli fikir havuzudur. Çelişki varsa bu planı izle. Buradaki kutular yapılacak işlerdir. Başlangıç ölçümleri düzeltilmiş sonuç sayılmaz. Süreler ve görsel eşikler ilk deneme değerleridir. Gerçek ölçüme göre değiştirirsen nedenini kaydet.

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

Depo kökünde çalış. Bu komutlar Linux içindir. Editördeki kullanıcı kayıtlarını test verisiyle değiştirme.

```bash
git status --short --branch
GODOT="$(command -v godot || printf '%s' "$HOME/.local/bin/Godot_v4.6.2-stable_linux.x86_64")"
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

Yeni tools/audit_room_layout.gd ile hem JSON raporu hem editörde açılıp kapanan çizim katmanı yap. Oyuncu sürümünde debug şekilleri yok.

1. Sahne hazır olduktan sonra iki fizik karesi bekle. Benzersiz nesne kimliği, eksik destek, görünür mesh bulunmayan hedef, model boyutu, kapı yayı ve çift collider denetimi yap. Geniş aşamada AABB, yakın adaylarda yönlü kutu veya PhysicsDirectSpaceState3D kullan. Sadece AABB çakıştı diye raf içindeki kitabı hata sayma.
2. Her kanadı 0°, aralık ve tam açık dahil en fazla 2° aralıklarla tara. Her çekmece için 0–100% arası 2 cm adım. Statik ve dinamik engelleri ayır. Çakışmada iki placement_id, oda, açı, poz ve tahmini kesişme derinliğini yaz. Kapı önündeki hareketli nesneyi de ayrı test et.
3. 10 cm XZ ızgarasında 30 cm yarıçap + 3 cm paylı kapsül ve zemin kontrolüyle yürünebilir hücreleri çıkar. Komşular arasında da süpürme yap, çapraz köşeden geçme. Sahanlıktan tüm odalara ve çıkışa BFS. Bütün kapılar açık, tek tek açılış sırası ve çekmece açık durumlarını ayrı sına. Kapalı odanın koluna ulaşmak ve açınca geçmek iki ayrı koşul.
4. Her zorunlu hedefe en az bir erişilebilir hücreden kamera yüksekliği ve menzil içinde engelsiz bakış ara. Eğilme gerektiren hedeflerde iki boyu dene. Görülebilir fakat seçilemez hedef, duvar arkasından seçilebilir hedef ve hedefe bağlı görünür mesh yok durumlarını ayrı raporla.
5. **Olumsuz kontrol** testi gerçekten sınamak için geçici fikstürde koltuğu kapıya, kitabı havaya, fişi kapalı bölmeye yerleştir. Denetçi üçünü yakalamıyorsa kabul etme. Sonra fikstürü sahneden çıkar. Son rapor sıfır zorunlu rota hatası, sıfır görünmez etkileşim, gerekçesiz havada nesne yok.

## 5. D — Görsel hedef, ışık ve ses

### [ ] D1 — Bir sahnenin ışığını ölçerek düzelt

Önce sahanlık kapısı ile çalışma masası. Sehpa üstünde beyaz kâğıt, mat siyah gövde, pirinç kulp ve aşınmış ahşabı aynı kareye al. Dört yüzeyin farklı tepki verdiği bir ana kareyi onaylamadan tüm haritalara ayar yayma.

1. scripts/core/graphics_manager.gd, Apartment4B._setup_environment_and_gi ve kameranın Environment/CameraAttributes atamalarını listele. Tek sahibi seç. Grafik kalitesi her değiştiğinde renk yönü ve hikâye ışıkları sıfırlanmasın. Önce auto exposure, glow, SSIL, SSR, volumetrik sis, şimşek, canlı ayna ve gerilim efektlerini ayrı anahtarlarla kapat. Sabit pozlama ve bir ton eşleyiciyle referans al. Sonra bileşenleri tek tek aç.
2. PBRMaterialLoader.get_pbr_material içinde fallback_albedo ile texture_tint'i ayır. Şu anda doku gelince Color.WHITE ve aynı texture_id + uv_scale + triplanar için aynı materyal dönüyor. Cache anahtarına tint, fallback, roughness, normal etkisi ve UV politikasını ekle. Değişken objede materyali duplicate et. Bir kapının vurgusu tüm kapılarda belirmesin.
3. Diffuse renk olarak, normal OpenGL yönünde, ARM veri olarak okunsun. R=AO, G=roughness, B=metallic. Sıvanın metalik değerini test küresinde kontrol et. Normal şiddetini başlangıçta 0,45–0,7 dene. Her duvar yüzeyinde desenin bir metresini işaretleyip gerçek ölçekte karşılaştır. Tüm duvarlara aynı UV sayısını vermek yerine metre başına tekrar kullan. Köşede farkı kapatmak için çıta, derz ve gerçek malzeme geçişi kullan.
4. Duvarlarda renk planı sahanlıkta kirli kireç, antrede soluk gri yeşil, salonda donuk tütün ve ceviz, çalışmada soluk mavi yeşil, yatakta sıcak kırık beyaz, banyoda soğuk küçük seramik. Kırmızı yalnız mühür, kayıt ışığı ve oyuncunun seçtiği bağlantıda. Tam siyah yüzeyleri ve aynı kir yayılımını temizle.
5. Beyaz dikdörtgenleri ayırmak için MoistureDecals grubunu kapatıp aynı görüntüyü al. Sonra ReflectionProbe, UVRevealSurface, fotoğraf katmanı, mirror ve AtmosphereFX'i ayrı ayrı kapatıp karşılaştır. Etkili düğüm bulununca kimliği kaydet. Örneğin Leaking013A banyoda iki kez kullanılıyor. _Color ile _Opacity dosyasının gerçekten eşleştiğini, alfa histogramını ve decal'ın hangi yüzlere düştüğünü kontrol et. Eksik alfa olduğunda opak beyaz yama üretme. Projeksiyon derinliğini sadece hedef yüzeye indir. Yatakta görünen kareleri de aynı deneyle incele.
6. Renk + opaklık birleştirmesini her açılışta milyonlarca GDScript piksel erişimiyle yapmak yerine yeni çevrimdışı hazırlık adımında bir kez RGBA üret, mipmap ile içe aktar. Kaynaklar aynıysa tekrar üretme. Editör ve export aynı import edilmiş Texture2D yolunu kullansın.

**Kabul** aynı doku ile iki tint farklı kalır. Güç kapalı ve UV kapalıyken boş kare görünmez. Sıva, kumaş, metal ve kâğıt aynı ışıkta malzeme olarak ayırt edilir. Ayna ve saydam cam arkasında ters yüz veya titreşim yok.

### [ ] D2 — Fener, güç ve gölge sürekliliği

- Fenerde sabit 2,85 ve UV'de 2,3 enerjisi hem _apply_flashlight_visuals hem kare güncellemesinde yazılıyor. İki yolu birleştir. Tek LightProfile kaynağından base_energy, açı, düşüş, renk ve yakın yüzey çarpanını oku. Şu an kaynak kameranın solunda −0,18 m ve önünde −0,12 m. Köşe testinde kamera ile ışık arasını tarayıp engel varsa kaynağı kameraya yaklaştır. Gölge bias'ını ışık kaçağını saklamak için artırma.
- Yakınlık için merkez + dört dar açılı ışınla fiziksel duvar mesafesini ölç. İnce tek kulpun bütün ışığı kısmaması için medyanı kullan. İlk eğri gain = lerp(0.14, 1.0, smoothstep(0.25, 1.50, distance_m)). Normal modda 0,15–0,25 sn içinde yumuşat. Birden çok yakın örnekte daha hızlı kıs, geri dönüşü daha yavaş yap. Enerjinin son değeri profil × mesafe × açılma × olay olsun. Hassas modda dalgalanma yok. UV keşfi görünürlük hesabını bu görsel katsayıya bağımlı kılma.
- Fenerin sert beyaz diskini yumuşatmak için SpotLight3D açı ve spot_attenuation değerlerini dene. Merkez kontrollü, dış halka düşük kontrastlı. İkinci gölgesiz spotu duvar arkasına ışık taşıyorsa kaldır. Beyaz kâğıt üzerindeki siyah yazı 0,3 / 0,6 / 1 / 2 / 4 m mesafelerde okunmalı. FOV 60 ve 90 ile tekrar et.
- Ekran çıktısında HUD, pencere, doğrudan ampul ve şimşeği dışarıda bırak. Sabit duvar alanında 8 bit RGB kanallarının üçü de ≥250 olan piksellerin oranını ölç. İlk hedef %1 altı. Karanlık yüzeylerde dokunun kaybolmadığını yan yana gör. Yalnız sayıyı tutturmak için bütün oyunu karartma.
- _on_power_changed, WorldAnimator.animate_power_sequence ve Apartment4B._process aynı ışığı değiştirebiliyor. LightingController tek yazıcı olsun. Sıralı açılma için oda başına gecikme, olay için zaman eğrisi, ayar için çarpan tut. Güç kapanınca eski tween'i iptal et. Eski gecikmiş çağrıları generation numarasıyla at. Kaydı yüklerken sigorta sesi çalma. 2 sn içinde on kez aç/kapat ve son durumu doğrula.
- DynamicShadowManager.update_shadows_now uzaklığa göre sert değişiyor. 4B'deki ensure_shadow_manager(...,4) ile yorumdaki üç dünya + bir fener hedefini karşılaştır. Fener aday listesinden hariç olduğu için bütçeyi açıkça üç dünya + bir kişisel olarak ayarla ve sayacı gerçek sahneden oku. Birinci öncelik geçerli oda, ikinci açık komşu, sonra uzaklık. Yeni aday belirgin üstünlüğünü 0,5 sn korumadıkça seçimi değiştirme. Gölgesiz kalan ışığın diğer odaya sızmasını menzil, koni ve oda katmanıyla engelle. Gerekirse katkısını azaltıp değiştir.
- Elektrik kapalıyken sahanlık devresi ayrı kalsın. Penceredeki ay ışığı pencere açıklığını izlesin. Sıcak ampul renkleri ve hafif soğuk gece ışığı ayrışsın. Kırmızı acil ışığı odanın tamamına yayma. Gerilimde ani beyaz tam ekran yerine kontrollü yerel ışık düşüşü ve telsiz boşluğu kullan.
- **Kabul** beş kapıdan yavaşça ileri geri geç. Her 0,1 m için aday ve etkin gölge listesini kaydet. Sabit güç ve sabit pozla bakarken ışık atlaması yok. Kapalı duvar ardında fener konisi yok. Feneri kapatınca yön bulmaya yetecek sahanlık ve pencere silüeti kalır.

### [ ] D3 — Pişirme, yağmur ve yansıma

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
| [Godot 4.6 AnimatableBody3D](https://docs.godotengine.org/en/4.6/classes/class_animatablebody3d.html) | Kapı ve sürgü | Fizik senkronu ve hareket yöntemi için motor referansı |
| [Godot 4.6 LightmapGI](https://docs.godotengine.org/en/4.6/tutorials/3d/global_illumination/using_lightmap_gi.html) | Statik aydınlatma | UV2, bake ve dinamik nesne örneklemesi |

Kaynak kontrolü için [Poly Haven lisansı](https://polyhaven.com/license) ve tekil ses sayfalarını aç. CC0 öncelikli. İndirilen her dosya için kaynak URL, üretici, lisans, indirme tarihi, SHA-256, kaynak sürümü, dönüştürme komutu, oyun yolu, kullanım amacı ve boyut ekle. CREDITS.md ve manifest'i birlikte güncelle. Önizleme görselini oyun dokusu olarak alma. Mekanik animasyonda hazır karakter paketi gerekmez. Kapı ve sürgü rayını ölçülen geometriyle sür, yalnız kol, düğme, ibre ve bant için AnimationPlayer kullan.

## 6. E — Oyuncu neden içeride kalacak?

### [ ] E1 — Vakanın dramatik omurgası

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

**Örnek açılış repliği** “4B, ses kontrol. Mert Kaya'nın çağrısı dokuz saniye sürmüş. Şimdi dinle. … Son vuruşu duydun mu? Dosyada o ses yok.” Oyuncunun yürüyüşünü kesme. Son vuruşu gerçekten dünyadaki saatten çal. Altyazı kaynağı “Merkez” ve “Salon” olarak ayırsın. İlk hedef “Çağrının hangi odadan geldiğini bul.” İlk 20 saniyede talimat listesi gösterme.

### [ ] E2 — Kanıtı görmek ile doğrulamayı ayır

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

- scripts/ui/radio_tuner_overlay.gd frekansını ve scripts/world/interactable.gd radyo dalını bağla. Masada kadran, tuning ibresi, hoparlör, priz ve çıkarılabilir fiş için marker ekle. Teker veya ok tuşu 0,1 MHz, basılı tutmada hızlanma. Fare sürüklemesi ve klavye aynı setter'a gider. Hedef 104,7 çevresinde ±0,10 MHz ve 0,8 sn kararlılık. Geniş tolerans yardımı ±0,3 MHz. Ondalık karşılaştırmayı tam sayı onda birimle yap.
- İlk doğru kilitte kayıt dinlenebilir. Şebeke yoksa yedek pil göstergesiyle kaydı oynat. Cihazın “pilsiz deney” konumunda pil yuvasının boş olduğu görülsün. Gücü kapama deneyi için ses kaynağının koşulunu açıkça belirle. Şalter ve fiş bağımsız. Prizi çıkarmak şalter durumunu değiştirmez.
- Kayıt dinlendikten sonra Basit bir “Beslemeyi ayır” notu. Priz çıkarılınca ibre sıfıra iner, yerel uğultu söner. 2 sn odanın doğal sesi, 3–6 sn üç kısa vuruş, 9. saniyede aynı ses banyo yönünden. Oyuncu oradaysa yatak yönünden. Fiziksel cihazın hoparlörü susmuş kalsın. Sayaç yalnız aktif inceleme dışında ilerler. Kayıt sırasında çıkarsa devamda olayı ikinci kez başlatma.
- Zaten fişi ayrılmış gelmişse yeniden bağla/ayır seçeneği ve defterdeki kayıtla karşılaştırma yolu açık. Başarı ödülü yeni yorum ve bir kapanış ayrıntısı. Zamanlama kaçtı diye vaka kilitlenmez.

**Kâğıt ve itiraz**

- scripts/ui/document_reader_overlay.gd için fiş, kupür ve ihtar ayrı yüksek çözünürlüklü belge yüzleri. Hotspot rect'lerini 0–1 UV olarak kaydet. Görüntünün gerçek çizildiği dikdörtgeni hesapla, letterbox boşluğunu hariç tut. Zoom/pan dönüşümünü ters uygula. İmzada önce ad, kenarda kalem izi. Eğik ışık açıkken not daha iyi okunur. Klavye ile “imza”, “kenar”, “arka yüz” sırayla seçilebilir.
- data/interrogations.json içinde Kemal'in “damga yok” iddiasına fiş veya damga + günlük kombinasyonuyla itiraz yolu. Başka belge seçilirse “Bu tarih satışla uyuşmuyor” gibi gerekçeli yanıt. Aynı iddiaya ikinci itiraz iki itiraf üretmesin. Selin'in sert üslubuyla suç arasındaki farkı oyuncu çıkarabilsin.

**Tek şamdan**

- Yerel brass_candleholders bir grup görünümü veriyor. Önce alt mesh'leri listele. Uygun tek parça yoksa Blender'da bir şamdanı ayır, taban açıklığını ve UV'yi düzelt. Kaide altına kazınmış KS-78, kenarda kurumuş mum, üstte koyu oksit. Dönüş merkezini tabana kilitleme, incelemede nesnenin merkezinden çevir.
- Yerdeki paketi E ile yaklaşık 30 cm yerel rayda çek. Engel varsa oyuncu mesafesini ayarla, nesneyi duvardan geçirme. Alt yüz kameraya baktığında ve ışık açısı uygunsa harfler belirsin. inspect_3d_overlay.gd::inspect_forensic_hotspot doğru yüz ve aktif hedefi doğrulasın. Tek tuş yardımı uygun açıya geçsin. İleri yaş veya motor erişimi için sürtme zorunlu olmasın.

**Ayna ve fotoğraf**

- FPSController fotoğraf yolunda UPDATE_ONCE sonrasında görüntü hemen okunuyor. Çekim isteğini sırala, kamera pozu/FOV/layer maskesi ile zamanı sabitle, rendering tamamlanınca RenderingServer.frame_post_draw sonrasında get_image al. Önceki karenin gelmediğini ardışık iki farklı duvarla ölç. Boş karede tekrar dene. Sentetik headless görüntüsünü normal oyunda delil sayma.
- Fotoğrafta ilk bulunan anomaly ile break yerine fotoğraf kamerası üzerinden kadraj kaplama oranı, merkez mesafesi ve çok noktalı görünürlük puanı hesapla. Oda duvarı, kapalı kapı ve yatak görüşü kesebilsin. Silüet yalnız kanıt katmanında. Normal kamera, HUD, pano ve canlı ayna içinde belirmesin.
- user://photos altında photos.size()+1 biçiminde ortak ad farklı vakalarda çakışabilir. Vaka ve oyun oturumu kimliğini dizine kat, kalıcı benzersiz photo_id üret. PNG yazım sonucu OK değilse kart ekleme. Eski dosya eksikse yer tutucu ve tekrar çekme öner. Galeride küçük önizlemeler, yalnız seçilende tam doku. Silinmiş görüntü başka vakadaki aynı adlı fotoğrafla eşleşmesin.

### [ ] E4 — Rapor gerçekten akıl yürütme istesin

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

Mevcut TensionDirector'da aydınlıkta bile +0,45/sn, karanlıkta +1,35/sn, keşifte +6,5. 6 saniye içinde 4 saniye hareketsiz ve karanlık kalmak isteniyor. Feneri açık tutup sabit kalmak koşulu karşılamıyor. Oyuncuya deneyi öğretecek vakit tanınmadan tekrar tekrar cezaya dönüşebiliyor. Ana değişim, olayların kaynağını oyuncu kararlarına bağlamak.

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

- scripts/ui/case_closure.gd üç bölüm sunsun. Doğrulananlar, açıklanamayanlar, oyuncunun aldığı tedbir. Oyuncunun seçtiği gerçek fotoğraf ve iki ilişkiyi özetle. Eksik fotoğrafta yazılı kaynak kullan. Fotoğraf çekmeyeni düşük rütbeyle cezalandırma.
- Mühürlemede oyuncu şamdanı kutuya yerleştirir, kapalı kapağın ardından ibre sıfıra iner. Kayıt seçeneğinde mikrofonu sabitler, dokuz saniye içinde başka bir çağrı kodu duyar. İki sonuçta da büro raporu kayıtlı kalır. Oyuncu odaya dönüp isteğe bağlı eksik delili araştırabilir.
- Aynı vaka ikinci kez açıldığında yalnız ses varyantı, küçük olay sırası ve önceden doğrulanmış dekor yuvaları değişsin. Zorunlu nesnelerin mantığı, imza ve doğru cevaplar rastgele yer değiştirmesin. Hız yarışı, puan çarpanı ve yeni para birimi ekleme.

## 7. F — Arayüz, erişilebilirlik ve ortak oyun

### [ ] F1 — Tek giriş ve ekran yönetimi

- scripts/game/case_4b_main.gd::_sync_input_lock uzun bir görünürlük listesi kullanıyor. briefing_overlay oluşturuluyor ama son any_ui listesinde yok. Bir pencere kapandığında arkasındaki açık belgeye rağmen oyuncu kontrolü geri gelebilir. Yeni scripts/ui/overlay_router.gd içinde yığın tut. Her kayıt id, control, previous_focus, blocks_motion, captures_mouse, pauses_threat ve close_policy içerir.
- Tabloyu uygula. Her eylemi tek yerde tüket. get_viewport().set_input_as_handled ile ikinci dinleyiciye geçmesini önle. Oyuncu _unhandled_input ile yalnız serbest dünyada çalışır. Açılışı tetikleyen E, aynı karede pencere içindeki varsayılan düğmeyi tetiklemez. event.echo yok. Fare yakalama politikasını paneller kendi başına değiştirmesin.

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

1. .gitignore altında assets/models, textures, hdri ve audio dışarıda. .github/workflows/release.yml şu an doğrulama ve export yapıyor, kaynak arşivini getiren adım yok. tools/fetch_audio.py yerel klasörden alıyor. CI makinesinde geliştiricinin Downloads dizini bulunmaz. Önce **tekrarlanabilir varlık paketi** hazırla.
2. Lisansları doğrulanmış dağıtılabilir dosyaları sürümlü arşivle, veri manifest'inde dosya yolu, boyut, sürüm ve hash tut. Tekrarlanabilir kaynak indirme veya özel CI artifact kullan. Güvenli saklanan erişim bilgilerini loga yazma. İndirilemeyen, bozuk veya eksik zorunlu kaynakta yayın dursun. Önbellek anahtarını manifest içeriğinden türet. Büyük ikili dosyaları doğrudan normal Git geçmişine koyma.
3. Kaynak makinede python3 tools/fetch_assets.py --all ve python3 tools/fetch_audio.py --audit-only sonuçlarını denetle. Sadece var mı kontrolü yeterli değil. Model doğru mesh mi, ses gerçekten duyuluyor mu, zorunlu metin var mı, kalibrasyon güncel mi. Yeni hazırlık adımı bitince Godot import çalıştır. Yerel import çıktısını başka işletim sistemine kopyalama.
4. AssetSlot._try_load_model_node res:// yolunu globalize edip fiziksel klasör tarıyor. Paket içindeki içe aktarılmış kaynaklarda bu varsayıma dayanma. Hazırlık aşamasında asset_id → doğrudan res://...gltf veya .tscn içeren indeks üret. ResourceLoader.exists/load kullan. GLTFDocument ham dosya yolu yalnız editör geliştirme geri dönüşü. Decal, ses, HDRI ve tüm JSON yollarını da gerçek PCK içinde test et.
5. export_presets.cfg içindeki data/* ve docs/*.md filtrelerini kontrol et. data/cases, data/i18n, sorgu, manifest ve kalibrasyon dosyalarının her birini paket içinden aç. Gereksiz tasarım belgelerini, çözüm içeren metinleri ve geliştirici araçlarını dağıtma. Yeni docs/archive yolunu da hariç tut. Dosya isimlerinde Linux büyük/küçük harf duyarlılığına göre kontrol et.
6. .github/workflows/ci.yml import adımındaki || true ile hata gizlemeyi bırak. Testleri hızlı veri, gerçek sahne, GPU, ağ ve export olarak ayır. Hızlı CI eksik büyük varlıklarla çalışabiliyorsa raporun adı açıkça “yapısal”. Release aşamasında CIGuidePlaceholder, boş ses ve sentetik fotoğraf yasak. İki platformu ayrı temiz dizinlerde oyun kaynak ağacı olmadan başlat.
7. **Kabul** paket menü → 4B → çekmece → ilk kanıt → fotoğraf → kaydet → masaüstüne çık → devam → rapor. İnternet kapalı tekrar yap. Ses, şamdan, fener, Türkçe karakterler ve kaydedilmiş görsel gerçekten var. Yayın provası test arşiviyle yapılır. Etiket basma ve mağazaya yükleme ayrı karar.

### [ ] G3 — Somut regresyon matrisi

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
