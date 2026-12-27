"""Original Karasu police filing jacket. Rebuild with Pillow and the bundled OFL fonts."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

assets = Path(__file__).resolve().parents[1] / 'assets'
page = Image.new('RGB', (768, 1024), '#946737')
draw = ImageDraw.Draw(page)
ink, crimson = '#302716', '#691f12'


def write(x,y,string,pt,shade=ink,bold=False):
    font = 'LiberationMono-' + ('Bold' if bold else 'Regular') + '.ttf'
    draw.text((x,y),string,fill=shade,font=ImageFont.truetype(str(assets/'fonts'/font),pt),anchor='lt')


for x in (36,47,58):
    draw.line((x,0,x,1024),fill='#694321',width=3)
    draw.line((x+3,0,x+3,1024),fill='#aa804f',width=2)
draw.rectangle((110,88,683,790),fill='#bba377',outline='#543b25',width=4)
draw.rectangle((126,104,667,774),outline=ink,width=2)
write(158,139,'KARASU KARAKOLU',44,bold=True)
write(161,203,'NÖBETÇİ BİRİM  /  OLAY KAYDI',24)
for y in [267,274,445,544,652]:
    draw.line((127,y,666,y),fill=ink,width=3)
write(151,310,'4B-1114',102,crimson,True)
write(149,467,'KAYIP ŞAHIS',19)
write(149,499,'MERT KAYA',29,bold=True)
for x,tag,time in [(149,'İHBAR','03:14'),(423,'GİRİŞ','03:42')]:
    write(x,562,tag,19)
    write(x,594,time,36,bold=True)
draw.line((398,545,398,652),fill=ink,width=2)
write(155,692,'EKLER  /  İFADELER',25)
write(155,728,'01   -   02',17)
for radius in (116,107,75):
    draw.ellipse((561-radius,798-radius,561+radius,798+radius),outline=crimson,width=5)
write(496,773,'KAYIT',42,crimson,True)
write(529,827,'K - 4',21,crimson)
write(105,950,'K / 17     ADLİ EVRAK',20)
page.save(assets/'original'/'karasu_file.png')
