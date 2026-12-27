"""Typeset the in-world 1978 newspaper using the bundled OFL fonts and Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1] / "assets"
page = Image.new("L", (1024, 984), 255)
ink = ImageDraw.Draw(page)


def font(size, bold=False):
    path = root / "fonts" / ("LiberationSans-%s.ttf" % ("Bold" if bold else "Regular"))
    return ImageFont.truetype(str(path), size)


def line(y, words, size):
    ink.text((512, y), words, font=font(size, True), anchor="mt", fill=0)


line(53, "KARASU POSTASI", 99)
line(154, "14 KASIM 1978    •    SALI                         MAHALLÎ GAZETE                         SAYI  291", 24)
for y, w in [(38, 5), (138, 3), (184, 8), (385, 4), (395, 2)]:
    ink.line((40, y, 984, y), fill=0, width=w)
line(212, "SANATORYUMDA YANGIN", 74)
line(302, "4. KOĞUŞ 03.14’TE KÜL OLDU", 62)
columns = [
    """Karasu Sanatoryumu’nun dördüncü koğuşunda dün gece saat 03.14’te yangın çıktı. Alevleri ilk gören gece bekçisi, bahçe kapısına koşarak yardım istedi. İhbar üzerine yola çıkan itfaiye ekipleri sabaha karşı yangını söndürdü. Koğuşun dış duvarları ayakta kalırken ahşap döşeme çöktü. Çevredeki evlerin pencereleri saatlerce açık kaldı.""",
    """Muhabirimizin görüştüğü mahalle sakinleri, yangından az evvel üst katın pencerelerinde bir ışık fark ettiklerini anlattılar. Geceyi bahçede geçiren görevliler, hastanenin arka kanadından hâlâ duman yükseldiğini söylediler. Sabah yapılan incelemede bodrum kapısındaki mührün sağlam olduğu görüldü. Kapı yetkililer huzurunda açıldı.""",
    """Bodrumda yapılan sayımda, demirbaş defterine KS-78 koduyla kayıtlı antika pirinç şamdanın yerinde olmadığı anlaşıldı. Şamdanın en son ne zaman görüldüğü henüz bilinmiyor. Hastane idaresi kayıtları incelemek üzere teslim etti. Yangının çıkış sebebi hakkında kesin bir açıklama yapılmadı. Tahkikat sürüyor."""
]
body = font(23)
for idx, column in enumerate(columns):
    x = 42 + idx * 318
    if idx:
        ink.line((x-10, 408, x-10, 922), fill=0, width=2)
    y, row = 410, ""
    for word in column.split() + [""]:
        if not word or body.getlength(row + " " + word) > 300:
            ink.text((x, y), row, font=body, fill=0)
            y += 26
            row = ""
        row = (row+" "+word).strip()
page.save(root / "original" / "karasu_news.png")
