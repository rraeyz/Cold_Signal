# Karasu • 4. Koğuş

Aynı kamera, aynı fener. Üstte eski niş, altta yangın odağı.

![Hidroterapi nişi](nis.webp)

![KS-78 kaidesi](kaide.webp)

Godot 4.8, Compatibility, Mesa llvmpipe, 800 × 450. Ekran görüntüleri için görsel varlıklar kurulu ortamda `godot --script tests/ward_probe.gd` çalıştır. Çıktılar `user://ward_*.png` altında. Ham model ve doku depoda. Yeniden üretmek için Blender 4.3 ile `blender -b -P tools/model_karasu_hydro.py`, Pillow ile `python3 tools/hydro_noise.py`.

![Karantina çizgisine yönelen UV izleri](iz.webp)

## Gözlem odası

![Aynı açıdan önceki oda ve 04 numaralı yatak](gozlem.webp)

![Fener açık, yalnız ay ışığı ve şimşek](pencere.webp)

Blender 4.3 kaynakları `tools/model_karasu_cot.py` ve `tools/model_karasu_sash.py`. Kumaş geometrisi sabittir. Kir ve aşınma renkleri modelde saklanır. Parmaklıkların gölgesini mevcut ay ışığı konisi oluşturur.

## Mühürleme emri

![Koğuş saati ve saha defterinde zaman karşılaştırması](saat.webp)

`tests/seal_probe.gd` iki belge sırasını, yanlış cevabı, kayıt yüklemeyi ve inceleme modelinin gerçek ibre açılarını sınar.

## Arşivdeki iki tarih

![Dosya kapakları, rapor ve kroki](yangin.webp)

Kırmızı dosya 1978 yangınını, yeşil dosya 1984 çıkışını konu alıyor. Kroki, sahnedeki beş odayı ve iç kapıları metre cinsinden gösterir. Çözüm rota bilgisiyle birlikte kaydedilir. Kapakları üretmek için `python3 tools/print_ward_archive.py` çalıştır.

## 1984 teslimi

![İmzalı satır ve teslim suretiyle aynı sandığa ulaşan iki inceleme](sevk.webp)

## Isı kaydı

![Ters ve hizalanmış karbon nüsha](karbon.webp)

![Fiziksel rayda hareket eden envanter](cekmece.webp)

## Karantina bariyeri

![Karşılıklı UV taramaları ve aynı tanelerden üretilen kroki](kul.webp)

## Vardiya düzeltmesi

![Uyarının tarihlenmesi ve vaka dosyası](vardiya.webp)

## İki olay ve dönüş hattı

![Rapor taslağı ve karbon kopya arayüz testi](kule.webp)

## Kazan dairesi avlusu

![Gözlem odası, eski ve yeni dış görünüm](kazan.webp)

Üstte 32acaac, altta kazan dairesi. 720 × 405, Compatibility, görüş 70°, fener kapalı. Oyuncu (4.65, 0, 0.14) konumundan (5.96, 1.8, 0) noktasına bakıyor. Tel örgü ve bacalı yapı yağmurlu cam üzerinde farklı uzaklıklara yansıtılıyor. Gece görüntüsünde örgü çok silik.
