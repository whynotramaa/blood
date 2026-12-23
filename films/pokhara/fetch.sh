#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p data
scene=https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/44/R/QS/2025/11/S2C_44RQS_20251125_0_L2A
dem=https://copernicus-dem-30m.s3.amazonaws.com
for b in B04 B03 B02; do
    curl -fsS "$scene/$b.tif" -o "data/$b.tif" &
done
for e in 083 084; do
    t=Copernicus_DSM_COG_10_N28_00_E${e}_00_DEM
    curl -fsS "$dem/$t/$t.tif" -o "data/dem_e$e.tif" &
done
wait
