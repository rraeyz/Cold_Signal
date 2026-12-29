---
description: Cold Signal tasarım, oda kalitesi, hikâye temposu ve UX kırmızı çizgileri
---

# Cold Signal — Geliştirme ve Tasarım Kuralları

## 1. Hikâye Çekimi ve Oynanış Temposu
- **Özgür keşif + zorlayıcı hikâye çekimi:** Oyuncunun mekânı özgürce gezmesine ve tanımasına izin ver, ancak boş gezinmeye bırakma. Çevresel olaylar, sesler ve sahne içi ipuçlarıyla oyuncuyu aktif olarak hikâyenin içine çek.
- **Ekran ortası anlatı anları:** Kritik hikâye kırılımlarında ve keşiflerde ekran ortasındaki vurucu anlatı/iç ses metinlerini kullan. Sol üstteki kısa görev satırını tek başına hikâye anlatımı sayma; oyuncu ne olduğunu, neden orada olduğunu ve neyi kanıtlaması gerektiğini oynarken net hissetmeli.
- **Derinlik ve süre:** Vakaları 10 dakikalık yüzeysel akışa indirme; çok adımlı fiziksel deneyler, belge/kanıt çapraz doğrulaması ve artan gerilim ritmiyle tatmin edici, sürükleyici bir soruşturma süresi koru.

## 2. Oda Tasarımı Çıtası (GPT 6.3 Astra Referansı) ve Geometri Temizliği
- **Referans kalite:** Yeni veya yenilenen tüm odalarda mimari oran, ışık-gölge atmosferi, yüzey yaşlanması ve yaşanmışlık konusunda mevcut 4B / Koğuş 4 / Röle 09 (GPT 6.3 Astra) oda tasarımlarını referans al; kaliteyi bunun altına düşürme.
- **Sıfır duvar/köşe Z-fighting:** Hiçbir oda veya bölmede aynı düzlemde çakışan (coplanar/overlapping) duvar kutusu bırakma. X/Z duvar köşe ve T-birleşimlerini duvar kalınlığı (`WALL_T`) dikkate alınarak temiz bitir.
- **Kit varlık ve duvar montajı kontrolü:** Çok parçalı katalog/kit modelleri (ör. `modular_pipes`) tek parça seçmeden ham hâliyle sahneye koyma; duvar üstü cihazların (`power_box_01`, tablolar, aplikler) duvar geometrisine gömülmediğini doğrula.

## 3. Pencere, Girdi ve Yerelleştirme Kırmızı Çizgileri
- **Tam ekranı bozma:** Ayar kaydetme, sahne geçişi veya `GraphicsManager.apply_to_tree` çağrıları, kullanıcı pencere modunu açıkça değiştirmediği sürece mevcut tam ekran durumunu asla pencere moduna döndürmemeli. Ayarlar -> Görüntü sekmesinde Pencere Modu seçeneği sunulmalı.
- **Çoklu tuş ve tuş atama bütünlüğü:** `InputRemapper` varsayılan çoklu tuşları (özellikle `crouch` için `C` + `Ctrl`) kaydetme/yükleme sırasında silmemeli; Ayarlar -> Kontroller sekmesinden tüm temel eylemler sorunsuz ve kalıcı biçimde yeniden atanabilmeli.
- **Tam EN/TR yerelleştirme:** Ayarlar sekmeleri, etiketler, seçenekler ve butonlar dâhil hiçbir arayüz metnini hardcoded İngilizce bırakma; tüm metinleri `I18n` (`en.json` / `tr.json`) üzerinden bağla.
