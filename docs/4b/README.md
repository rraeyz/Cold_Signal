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
