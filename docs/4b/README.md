# 4B • Oyun içi karşılaştırma

Her çiftte üst kare d5d71be sürümünden, alt kare ilk mekân yenilemesinden. Aynı kamera, aynı fener, 75° görüş, 960 × 540, yüksek ayarlar. Godot 4.8, Mesa llvmpipe, OpenGL Compatibility. Kareler oyun içinden alınarak WebP biçiminde alt alta kaydedildi. Görüntüleri yeniden almak için gerçek varlıkları kurup grafik oturumunda `bash tools/capture_4b.sh --rendering-method gl_compatibility --resolution 960x540` çalıştırın.

## Sahanlık
![Sahanlık, önce ve sonra](landing.webp)

## Salon
![Salon, önce ve sonra](living.webp)

## Çalışma odası
![Çalışma odası, önce ve sonra](study.webp)

## Yatak odası
![Yatak odası, önce ve sonra](bedroom.webp)

## Banyo
![Banyo, önce ve sonra](bath.webp)

## İkinci geçiş • Saatlerin durduğu gece

Aşağıdaki kareler sonraki salon düzenini ve iki kadranı gösteriyor. 800 × 450, Mesa Compatibility. Yakın çekimler tests/dial_probe.gd ile alınan denetim kameralarıdır.

![Salon ve iki saat](saatsalonu.webp)

## Salon mutfağı

İlk karede sigorta kapalı ve el feneri açık. İkinci karede sigorta açık ve el feneri kapalı. 800 × 450, Mesa Compatibility, tests/kitchen_probe.gd.

![Tezgâh aydınlatması](mutfak.webp)

## TV paraziti

Aynı konumdan kapalı ekran ve olay sırasında kavisli cam. Mesa Compatibility, 800 × 450.

![TV](crt.webp)

## Yatağın ayak ucu

Üstte kapalı paket, ortada 30 cm çekildikten sonra açılmış kumaş, altta yakından pirinç şamdan. tests/parcel_probe.gd, Mesa Compatibility, 800 × 450.

![Keten paket](paket.webp)

## Yatak odasının yeni düzeni

Üstte önceki oda, ortada yeni giriş görüşü, altta doğu duvarına çevrilen yatak ve simüle edilmiş yün örtü. İlk görüntü 960 × 540'tan küçültüldü. Diğerleri tests/parcel_probe.gd ile Mesa Compatibility üzerinde 800 × 450.

![Yatak odası](yatak.webp)

## Banyo

Üstte eski raf, ortada aynı konumdan yeni duş ve altta lavabo ile 1978 tarihli kupürün yakından görünümü. tests/shower_probe.gd, Mesa Compatibility, 800 × 450. Kabin sabit dekor.

![Banyo](dus.webp)

## Buharlı aynanın kemeri

Üstte çerçeveyi kesen eski dikdörtgen yansıma, altında aynı konumdan yeni cam, Türkçe ve İngilizce UV yazısı. tests/mirror_probe.gd, Mesa Compatibility, 800 × 450. Yazı el hareketini taklit eden çizgilerle hazırlanıyor.

![Aynadaki UV izi](ayna.webp)

## Girişteki kırık çizgi

Tuz tanelerinin kapıya doğru sürüklendiği yer ayakta, eğilerek ve UV altında. tests/salt_probe.gd, Mesa Compatibility, 800 × 450.

![Tuz çizgisi](tuz.webp)

## Mert’in radyo atölyesi

Önceki çalışma odası, yeni tezgâhın elektriksiz ve elektrikli hâlleri, altta 104.7 MHz’e kilitlenen osiloskop. İlk kare 960 × 540'tan küçültüldü. Son üçü tests/bench_probe.gd ile Mesa Compatibility, 800 × 450.

![Radyo atölyesi](atolye.webp)

## Masa lambası ve olay dosyası

Üstten aşağı iki ışık açıkken eski ve yeni masa, ardından yalnız masa lambası ve yalnız el feneri. Odanın diğer ışıkları açık kalıyor. 800 × 450 Mesa Compatibility, tests/desk_light_probe.gd. Dosya kapağında x=355…404 ve y=258…306 aralığında üç kanalı da en az 240 olan piksel oranı %82,5’ten %0’a indi.

![Dosya ve masa ışığı](dosya.webp)

## 4B kapısından çalışma masasına

Üstte 5b52bc0, altta c559fae. Aradaki diğer çalışmalardan gelen masa düzeni, malzeme ve ışık değişiklikleri de görünüyor. Godot 4.8, yüksek ayarlar, 960 × 540, 75° görüş, göz yüksekliği 1,66 m, sabit tohum 3141978. Linux üzerinde Mesa llvmpipe ve OpenGL Compatibility kullanıldı. İki çekimde de tüm model yuvaları dolu (93/93 ve 91/91). Son çekimde her konumda üç dünya ışığı gölge üretiyor. Bu kareler RTX performansını ölçmez.

1. [Kapalı kapı ve mühür](arrival_threshold.webp)
2. [Açık kapıdan ilk bakış](arrival_entry.webp)
3. [Hol ve çalışma odası kapısı](arrival_hall.webp)
4. [Açılan geçit](arrival_passage.webp)
5. [Fenerle çalışma masası](arrival_workbench.webp)
6. [Elektrik geldikten sonra aynı masa, fener kapalı](arrival_powered.webp)
7. [Salon camlarından avlu](arrival_courtyard.webp)

Gerçek varlıklar kurulu bir grafik oturumunda çekimi yinelemek için aşağıdaki komutu çalıştırın. Kapılar sabit açılara getirilir. Yürüme ve etkileşimler ayrıca `tests/routes_4b.gd` ile sınanır.

```bash
bash tools/capture_4b.sh --arrival --resolution 960x540 --rendering-method gl_compatibility
```

### Sabit kamera performans ölçümü

```bash
bash tools/capture_4b.sh --arrival --profile-views --resolution 1920x1080 --rendering-method forward_plus
```

Konsolda yazılan çekim klasöründeki `report.json` dosyasında GPU, çizim yöntemi, çözünürlük, kalite, 3B ölçek ve VSync modunu kontrol edin. Araç FPS sınırını kaldırır ve sürücüden VSync kapatmasını ister. Her konumda 30 hazırlık karesinden sonra 180 kare aralığını ölçer. PNG kaydı ölçümün dışındadır.

`profile.views` içinde ortalama FPS, kare sürelerinin 95. ve 99. yüzdelikleri (ms) ile 1/60 saniyeyi aşan kare sayısı (`over_60hz`) bulunur. Örneğin yüksek ortalamaya rağmen p95 değeri 16,67 ms üstündeyse o açıdaki yavaş kareleri araştırın. Bu süreler ardışık çizimlerin arasındaki gerçek zamanı gösterir. GPU süresi ayrı ölçülmez. Oyun mantığı ve oyuncu hareketi dondurulduğundan sonuçları canlı oynanışla doğrulayın.
