"""Render a nine-second induction pickup including the nine contact pulses."""
from pathlib import Path
from array import array
from math import exp, sin, tau
from random import Random
from subprocess import run
import json

rate = 44100
marks = [1.2,1.68,2.16,3.55,4.03,4.51,6.19,6.67,7.15]
rng = Random(1978)
out = array('h')
low = 0
for index in range(9*rate):
    t = index/rate
    n = rng.uniform(-1,1)
    low += .11*(n-low)
    s = .04*low + .034*sin(tau*50*t) + .013*sin(tau*150*t)
    for moment in marks:
        x = t - moment
        if 0 <= x < .46:
            s += (.44*sin(tau*130*x)+.15*sin(tau*461*x))*exp(-18*x)
            s += .46*n*exp(-95*x) + .085*sin(tau*1504*x)*exp(-9*x)
        if .048 <= x < .36:
            s += .09*sin(tau*130*(x-.048))*exp(-14*(x-.048))
    out.append(round(27000*s*min(1.,t/.12,(9.-t)/.21)))
run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(rate),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5','assets/story/contact_09.ogg'],input=out.tobytes(),check=True)
Path('data/story/contact_marks.json').write_text(json.dumps(marks)+'\n')
