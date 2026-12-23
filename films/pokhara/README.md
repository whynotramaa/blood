# Pokhara

A ten-second film rendered on the CPU by Blood code: Phewa Lake at first light, then Machapuchare above the clouds.

- Terrain: Copernicus GLO-30 elevation. Contains modified Copernicus data, (c) DLR and Airbus, provided under COPERNICUS by the European Union and ESA.
- Colour: Sentinel-2 L2A scene of 25 November 2025. Contains modified Copernicus Sentinel data 2025.
- Added by the renderer: trees, fine rock and snow detail, water, mist, clouds, the boat and all sound.

```sh
sh fetch.sh            # about 800 MB of survey files into data/
blood pkg lock
sh render.sh 1920 6    # full quality: over an hour on 4 cores
sh render.sh 480 2     # quick look
./pokhara still 60 1920 6 out/frame.ppm
```

`ffmpeg` is used only to encode frames and sound into an MP4.
