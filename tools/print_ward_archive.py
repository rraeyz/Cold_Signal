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

page=Image.new("RGB",(960,700),"#c2b99a")
draw=ImageDraw.Draw(page)
label(130,65,"KARASU    /    B4",48)
label(133,145,"ENVANTER    ·    14 XI 1978",32,red)
for i in range(7):
    draw.line((78,223+i*63,884,223+i*63),fill="#365976",width=4)
for x in (78,262,683,884):
    draw.line((x,223,x,601),fill="#365976",width=4)
for y in (125,563):
    draw.ellipse((29,y,64,y+35),fill="#231f1b")
label(101,243,"16      TEKSTİL         12",36)
label(101,303,"17      KS-78           01",36,red)
draw.polygon([(250,385),(888,370),(904,638),(280,662)],fill="#3c5671")
label(329,446,"KARBON    /    03",42,"#e6e1ce")
page.save(assets/"original"/"ward_carbon.png")
