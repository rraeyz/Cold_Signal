"""Build tileable soot, chipped glaze and runoff channels with Pillow."""
from pathlib import Path
from random import Random
from PIL import Image

rng = Random(1978)


def layer(x, y, gain):
    grid = Image.new("F",(x,y))
    grid.putdata([rng.gauss(0, gain*56) for _ in range(x*y)])
    tiled = Image.new("F",(3*x,3*y))
    for i in range(3):
        for j in range(3):
            tiled.paste(grid,(x*i,y*j))
    return tiled.resize((1536,1536),Image.Resampling.BICUBIC).crop((512,512,1024,1024))


def channel(*layers):
    output = Image.new("L",(512,512))
    output.putdata([128+sum(v) for v in zip(*((img.get_flattened_data() if hasattr(img,"get_flattened_data") else img.getdata()) for img in layers))])
    return output


soot = channel(*(layer(i,i,i**-.37) for i in (4,8,16,32,64,128,256,512)))
chips = channel(layer(256,256,.55),layer(512,512,.65))
runs = channel(layer(128,5,.7),layer(512,20,.45))
Image.merge("RGB",(soot,chips,runs)).save(
    Path(__file__).resolve().parents[1]/'assets/original/hydro_noise.png')
