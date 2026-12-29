"""Render original receiver interference and solenoid impacts. Run from repo root."""
from array import array
from math import sin, exp, tau
from random import Random
from subprocess import run

RATE = 44100


def render(name, seconds):
    rng = Random(1047)
    out = array("h")
    low = mid = phase = 0.
    for i in range(round(seconds * RATE)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        low += .05 * (noise - low)
        mid += .52 * (noise - mid)
        hiss = mid - low
        if name == "warning":
            phase += tau * (72 + 370 * (t / seconds)**3 + 2 * low) / RATE
            signal = (.09 + t * .041) * (sin(phase) + .33 * sin(phase*2)) + .12 * hiss
        else:
            signal = .045 * hiss + .06 * low
            for start, gain in [(.17, 1.), (.50, .72), (1.22, .55)]:
                x = t - start
                if x < 0 or (start > 1 and name != "recorded"):
                    continue
                impact = .48*sin(tau*154*x) + .26*sin(tau*421*x) + .16*sin(tau*977*x)
                signal += gain * (impact * exp(-19*x) + hiss * exp(-85*x))
            if name == "static":
                signal = .23 * hiss + signal * (.42 if t < .28 else .04)
        fade = min(1., t/.045, (seconds-t)/.15)
        out.append(int(31000 * fade * max(-1., min(1., signal))))
    run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1",
         "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"assets/story/surge_{name}.ogg"],
        input=out.tobytes(), check=True)


if __name__ == "__main__":
    for clip, duration in [("warning", 3), ("recorded", 2), ("heard", 2), ("static", 1.2)]:
        render(clip, duration)
