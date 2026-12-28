"""B4 archive jackets for the fire survey and municipal sale, Pillow + bundled OFL fonts."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

assets = Path(__file__).resolve().parents[1]/"assets"
ink,red="#343429","#77281e"


def label(x,y,text,pt,color=ink):
    font=ImageFont.truetype(str(assets/"fonts/LiberationMono-Bold.ttf"),pt)
    draw.text((x,y),text,fill=color,font=font,anchor="lt")


for key,cover,agency,title,reference,date,detail in [
    ("fire","#803a2b","KARASU İTFAİYESİ","YANGIN","B4  /  78","14 XI 1978","ÖN RAPOR   +   KROKİ"),
    ("sale","#395653","KARASU BELEDİYESİ","TASFİYE","B4  /  84","V  1984","TESLİM TUTANAĞI")
]:
    page=Image.new("RGB",(768,1024),cover)
    draw=ImageDraw.Draw(page)
    for x in (33,45,57):
        draw.line((x,0,x,1024),fill=ink,width=3)
    draw.rectangle((97,68,700,871),fill="#c2b493",outline=ink,width=5)
    draw.rectangle((111,82,686,857),outline=ink,width=2)
    label(138,127,agency,45)
    label(142,193,"SANATORYUM     /     ARŞİV",29)
    for y in (261,269,474,593,722):
        draw.line((111,y,686,y),fill=ink,width=3)
    label(138,318,title,119,red)
    label(143,509,reference,58)
    label(142,631,date,49)
    label(143,772,detail,37)
    for y in (309,639):
        draw.ellipse((68,y,81,y+14),fill="#b39456",outline=ink,width=2)
    draw.rectangle((552,914,711,976),outline="#b2a381",width=4)
    label(574,928,"B 4",44,"#c5b998")
    page.save(assets/"original"/("ward_"+key+".png"))
