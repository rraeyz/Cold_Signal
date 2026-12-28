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
# Keep the return separate. One impact arrives 0.5 s ahead of the tape.
ffmpeg -v error -y -i assets/audio/sfx/radio_static_1047.ogg -i assets/audio/sfx/wood_knock.ogg \
  -filter_complex '[0:a]lowpass=f=1250,volume=0.65[bed];[1:a]adelay=4200:all=1[pulse];[bed][pulse]amix=inputs=2:duration=first:normalize=0[out]' \
  -map '[out]' -ac 1 -ar 44100 -c:a libvorbis -q:a 5 -metadata license=CC0-1.0 assets/story/return_0313.ogg
# Downsample the real bed to a peak envelope, 50 points per second.
ffmpeg -v error -i assets/story/experiment_0258.ogg -af 'asetnsamples=n=882,astats=metadata=1:reset=1,ametadata=print:key=lavfi.astats.Overall.Peak_level:file=-' -f null - |
  LC_ALL=C awk -F= 'BEGIN{printf "["} /^lavfi/{printf "%s%.4f",n++?",":"",10^($2/20)} END{print "]"}' >data/story/experiment_peaks.json
