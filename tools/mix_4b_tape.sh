#!/usr/bin/env bash
# Rebuild the distributed effects bed with the CC0 recordings from tools/fetch_audio.py.
# bretbernhoft (static1.wav) and Ogrebane (wood_and_metal_vol.2/wood2.aif).
# The clock in the room is deliberately absent from this recording.
set -eu
cd "$(dirname "$0")/.."
ffmpeg -v error -y -i assets/audio/sfx/radio_static_1047.ogg -i assets/audio/sfx/wood_knock.ogg \
  -filter_complex '[0:a]highpass=f=200,lowpass=f=3400,volume=1.3,afade=t=in:d=0.035,afade=t=out:st=8.965:d=0.035[bed];
  [1:a]volume=0.78,asplit=2[a][b];
  [a]adelay=4700:all=1[one];
  [b]adelay=7800:all=1[two];
  [bed][one][two]amix=inputs=3:duration=first:normalize=0[out]' \
  -map '[out]' -ac 1 -ar 44100 -c:a libvorbis -q:a 5 -metadata license=CC0-1.0 assets/story/experiment_0258.ogg
