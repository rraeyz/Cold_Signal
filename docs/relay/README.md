# Röle 09 · Jeneratör odası

Her çiftte üstte önceki sürüm, altta yeni sürüm var. Kamera ve görüş açısı aynı. Görüntüler Godot 4.8 Compatibility ve Mesa llvmpipe ile 800 × 450 çözünürlükte alındı.

## Şebeke kapalı

![Akü ışığı ve yönlendirme](giris0.webp)

## Şebeke açık

![Kapı kanatları, eşikler ve arşiv duvarı](giris1.webp)

`godot --script tests/relay_probe.gd` dört açı ve ışık birleşimini kaydeder. Fizik kontrolleri `--headless` ile de çalışır. Blender kaynak dosyası `tools/model_relay_leaf.py` içindedir.

## Arama ve kurtarma

![Aktarma hatası, ekip gönderimi ve kimlik teyidi](arama.webp)

## Kapanış kontrolü

![Gönderilen ekibi bekle veya dosyayı kapat](teyit.webp)

## Kampanya arşivi · Final ayrıntıları içerir

![4B teslimi, karar ve arşiv](arsiv.webp)

## Ses masası

![Kayıt hizalama ve iki sorulu dönüş testi](kanallar.webp)

## Oda karşılaştırmaları

Üst kare önceki düzeni, alt kare yeni düzeni gösterir. Görüntüler aynı konum ve bakış açısında alındı.

### Verici

![KS-78 bakır rezonatör ve servis tezgâhı](transmitter.webp)

### Kumanda

![Kumanda masası ve raf yüksekliği](control.webp)

### Projektör arşivi

![Projektör, tezgâh, taşıma arabası ve yatak](archive.webp)

### Anten bağlantısı

![Ankesör ve evrak tezgâhı](phone.webp)

### Kontrol odası kasası

Oyuncu kamerasından Linux Mesa görüntüleri. Ankesör fişindeki iki sütun kasa üzerindeki sırayla okunur.

![Kapalı sürgü](safe.webp)
![Hatalı girişte ipucu](keypad.webp)
![Sürgü altında sevk belgesi](manifest.webp)

### 404 emri ve parça kaydı

![Jeneratör odasında açık ve köprülü kontaklar](feeder.webp)
![Akım günlüğünden devre ayrımı](R01.webp)
![Kasa kaydından sargı karşılaştırması](R04.webp)

### 404 itirazı

![Nermin’in ifadesi ve sunulan iki kayıt](R05.webp)

### Verici odası ve anten

Aynı açıdan normal görüş, UV ve 640×360 delil kamerası. Şimşek ve pencere ışıkları tek fırtına saatine bağlı. Linux Mesa yazılımsal çizim.

![Gözlem penceresi](mast.webp)
![UV uyarısı](glass.webp)
![Delil kamerası](negative.webp)
![Verici odası](north.webp)
![Şimşek anı](lightning.webp)

### Arama fişi ve sevk krokisi

![Ankesörün yanındaki fiş](printer.webp)
![Kumanda odasından B-17’ye sevk](routes.webp)

### Anten merdiveni

![Mühürlü çatı girişi](flight.webp)
![Sahanlıktan ankesöre](descent.webp)
![Kart okuyucu](pass.webp)
![Yanık kart](pass_detail.webp)
![KS-78 sargısı](resonator.webp)

### Kapalı duvar deneyi

Üst sıra jeneratör odası, alt sıra koğuş koridoru. Solda tüm ışıklar kapalı. Ortada komşu odadaki gölgesiz lamba tüm yüzeyleri aydınlatıyor. Sağda yalnız kendi odasını aydınlatıyor. Kamera ve pozlama sabit. Linux Mesa, 800 × 450, Compatibility.

![Karşılaştırmalı zemin örnekleri](isik.webp)

`tests/light_zones_probe.gd` her karede merkezdeki 400 pikselin ortalama parlaklığını karşılaştırır. Kabul sınırı karanlık kareden 0,02 sapma ve maskesiz durumda en az 0,04 fark. Bu test iki sabit bakış açısını kapsar.

## Kuzey kıyısı

![Verici katı, aynı konumda eski ve yeni cam](gol.webp)

Üstte 32acaac camı, altta göl. Aynı sahnede cam malzemesi değiştirildi. 720 × 405, Compatibility, 70°, fener kapalı. Oyuncu (4.96, 0, -5.38) konumundan (4.55, 1.76, -6.66) noktasına bakıyor. Kıyı ve ağaçlar kuzey camlarında ortak izdüşüm kullanıyor. Doğudaki anten ve fotoğraf sahnesi saydam camın arkasında kalıyor.

## Tek kayıtta iki final rotası

Her komut ayrı bir geçici profil oluşturur. İki rotada da 4B ve Koğuş raporlarından sonra oyun kaydedilir ve sıradaki bölüm diskten yüklenir. Test kampanya kimliğini, teslim seçimini ve görevlinin 03.13 uyarısını denetler.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/routes_story.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/routes_story.gd -- --rescue
```

İlk rota mühürlü teslimle başlayıp kurtarma teyidi olmadan kapanış uyarısını kabul eder ve dosyayı yayımlar. İkinci rota izole kaydı taşır. Ankesör fişindeki B-17'yi seçer, kontrol odasındaki yan giriş düğmesinden ekip yollar ve aynı düğmeyle yanıtı dinler. İstek numarası eşleşince merdiveni çıkıp rozeti alır ve dosyayı mühürler.

Yürüyüş ve kamera betikle yönetilir. Koğuş tarihleri ve son karar oyun komutlarıyla verilir. Raporlar kanıt panosundan gönderilir. Testler oyuncuların ipuçlarını kendi başlarına bulma süresini ölçmez.
