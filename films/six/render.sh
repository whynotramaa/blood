#!/bin/bash
# Renders the film: bash render.sh [WIDTH] [SAMPLES] [JOBS]. Stop and rerun to resume.
# Needs the Bloodshot checkout from setup-bloodshot.sh (BLOODSHOT_DIR to override).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
w="${1:-1280}"; spp="${2:-12}"; jobs="${3:-$(nproc)}"
h=$((w * 9 / 16))
bs="${BLOODSHOT_DIR:-$HOME/anomalyco/bloodshot}"
[ -d "$bs" ] || bs="$here/../../../anomalyco/bloodshot"
export BLOOD_CC="${BLOOD_CC:-clang-20}" PATH="$HOME/.local/opt/ffmpeg-8.1/bin:$PATH"
export BLOODSHOT_TRACE="${BLOODSHOT_TRACE:-cpu}" BLOODSHOT_SPP="$spp"
mkdir -p "$here/out/$w-$spp" "$bs/src/examples/flagship/six"
rsync -a --include='*.blood' --exclude='*' "$here/" "$bs/src/examples/flagship/six/"
cd "$bs"
./scripts/bloodshot build six
export dir="$here/out/$w-$spp" size="${w}x$h"

# One process per frame: each bakes that frame's own deforming bodies.
one() {
  f="$1"; out="$dir/$(printf %04d "$f").png"
  [ -s "$out" ] && return 0
  tmp="$dir/tmp$f"
  SIX_FRAME="$f" ./target/six --size "$size" --scale 1 --stills "$tmp" --at "f$f" >"$dir/log$f" 2>&1 &&
    mv "$tmp/f$f.png" "$out" && rm -rf "$tmp" "$dir/log$f"
}
export -f one
# Every eighth frame first, so that an early look covers the whole film.
for s in 0 4 2 6 1 5 3 7; do seq "$s" 8 287; done | xargs -P "$jobs" -I{} bash -c 'one {}'

n=$(ls "$dir"/[0-9]*.png | wc -l)
[ "$n" = 288 ] || { echo "render.sh: only $n of 288 frames; see $dir/log*" >&2; exit 1; }
ffmpeg -v error -y -framerate 24 -i "$dir/%04d.png" -i target/six.wav \
  -vf "hqdn3d=1.2:1.0:2.5:2.0,scale=1920:1080:flags=lanczos,fade=in:0:11,fade=out:274:13,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
  -c:v libx264 -preset slow -crf 15 -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -c:a aac -b:a 256k -shortest -movflags +faststart "$here/out/six.mp4"
echo "$here/out/six.mp4"
