# Eğitim bürosu ve Karasu Kompleksi

Her çiftte üst karede yeni giriş parçaları gizli, altta görünür. Godot 4.8 Compatibility, Mesa llvmpipe, 720 × 405, 70° görüş ve açık fener. Oyuncu sabit, kareler arasında ışık ve yağmur zamanı ilerleyebilir.

## Eğitim bürosu

![Karanlık oda girişi](bureau.webp)

Oyuncu (0, 0, 0.45) konumunda (0, 1.65, -2.5) noktasına bakıyor. Eski duvar aralığına 2,28 m yükseklikte lento eklendi. Kırmızı çerçeve UV izinin solunda kalıyor.

## Karasu Kompleksi

![Komuta odasından daire kanadına bakış](complex.webp)

Oyuncu (-11, 0, 8.4) konumunda (-12, 1.65, 5) noktasına bakıyor. Üç kanat, oda kodu ve hedef adıyla işaretlendi. Dairede kahverengi, koğuşta yeşil ve jeneratörde kırmızı çerçeve var.

## Kanat açıklığı

![Ortadan dönen eski kapı ve düzeltilmiş menteşe](hinges.webp)

Üstte 413fbb7, altta kenar menteşeleri. Solda koğuş, sağda jeneratör. Her iki oyuncu kamerası da kapının merkezinden 25 cm sağda, 3 m geride. 600 × 338, 70° görüş. Pozlar doğrudan uygulandı. Bu görsel test anahtar ve kilit akışını sınamaz.

![Türkçe kapalı ve İngilizce açık girişler](wings.webp)

## Depo kart kaydı

![Oyuncunun feneriyle depoda kart kaydı](armory.webp)

Depo masası (−3.5, 0, 11.2) konumunda. Kayıt, oyuncu (−3.5, 0, 10.05) konumundan dosyaya bakarken doğrudan seçilebildi. Fizik sorgusu 0,862 m yükseklikte belgeyle kesişti. 640 × 360 çekimde küçük metni okumak zor. İnceleme metni iki dilde mevcut.

## Masadan kanıt panosuna

Godot 4.8, Linux, Mesa llvmpipe, Compatibility, 960 × 540, 70° görüş. İlk iki bağlantıda üstte 69223ba, altta 93b941d. Her çiftte konum ve bakış noktası sabit. Depoda (−3.5, 0, 10.05), koğuşta (2.63, 0, −1.32) kullanıldı.

- [Depo kart kaydı ve lamba](keycard_log.webp)
- [Mikroskop ve açık defter](ward_chart.webp)

Belge açıkken ikinci satırı seçip dili Türkçeden İngilizceye değiştirin. Sayfa, açıklama ve düğmeler aynı anda çevrilir. Bulduğunuz belgeyi kanıt panosundan tekrar açabilirsiniz. Satır işaretleri o okuma oturumuna aittir. Kilitler belgenin keşfedilmesiyle açılır.

- [Kart okuyucu çıktısı, Türkçe ve İngilizce](reader_keycard_log.webp)
- [Taburcu defteri, Türkçe ve İngilizce](reader_ward_chart.webp)

Defteri yeniden üretmek için depo kökünde `blender -b -P tools/model_ward_register.py` çalıştırın. Ardından Godot ile kaynakları yeniden içe aktarın.

## Karasu Kompleksi yürüyüş testi

Godot 4.8 ile kaynakları içe aktardıktan sonra depo kökünde çalıştırın.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/routes_complex.gd
```

Test başlangıç noktasından itibaren 20 cm adımlarla zemini ve oyuncu kapsülünü denetler. Her hedefi oyuncu kamerasından seçer ve dört kapının açılmasını bekler. Tuzda UV rozeti, aynada silüetli fotoğraf, toplam 12 delil ve panoda kabul edilen rapor gerekir. Test cevapları vaka verisinden okur. Çözümün zorluğunu ölçmez. İndirilen modellerin yerine yedek geometriler kullanıldığında yol uzunluğu değişebilir.

Aynı kameralardan önceki sürüm (1498859, üstte) ve yeni düzen (altta). Godot 4.8, Compatibility, Mesa llvmpipe, 800 × 450, 70° görüş açısı ve açık el feneri.

- [Komuta masası](route_brief.webp)
- [KS-78 sevk belgesi](route_manifest.webp)
- [Yanık izi](route_hydro.webp)
- [Telsiz masası](route_radio.webp)
- [Anten bağlantısı](route_roof.webp)

Anten modelini yeniden üretmek için `blender -b -P tools/model_antenna_bridge.py` çalıştırın.

[Ayna fotoğrafı](route_mirror.webp) oyuncunun iki ayrı 640 × 360 kamera kaydıdır. Üstte cam silüeti örtüyor. Altta aynı noktadan çekilen karede silüet görünüyor. Bu karşılaştırmada iki kayıt da silüet bilgisi içerir. Headless test fotoğraf dosyasındaki pikselleri doğrulamaz.
