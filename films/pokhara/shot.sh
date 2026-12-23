#!/bin/sh
# usage: shot.sh NAME FRAME WIDTH SAMPLES
./pokhara still $2 $3 $4 out/$1.ppm && ffmpeg -v error -y -i out/$1.ppm out/$1.png
