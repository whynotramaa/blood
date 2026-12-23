#!/bin/sh
# Renders the whole film: sh render.sh [WIDTH] [SAMPLES]
set -eu
cd "$(dirname "$0")"
w=${1:-1920}
n=${2:-6}
h=$((w * 804 / 1920))
mkdir -p out
[ -f data/dem_e084.tif ] || sh fetch.sh
blood build --opt 3 --lto thin -o ./pokhara
./pokhara score out/score.wav
./pokhara film 0 240 "$w" "$n" |
    ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s "${w}x${h}" -r 24 -i - -i out/score.wav \
        -vf "scale=out_color_matrix=bt709:out_range=tv" -c:v libx264 -preset slow -crf 15 -pix_fmt yuv420p \
        -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -shortest -movflags +faststart out/pokhara.mp4
