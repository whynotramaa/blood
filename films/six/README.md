# Six

A twelve-second film in Blood, rendered with Bloodshot: a stylised recreation of Virat Kohli's straight six off Haris Rauf, Melbourne, 23 October 2022.

- From match reports: a back-of-a-length ball on the stumps, room made to leg, a straight bat off the back foot, about 90 metres back over the bowler.
- Staged for the film: joint angles, ball speed, timings, field positions, cameras and all sound. The ball is drawn larger with distance.
- Kits are plain team colours, without crests or sponsors.

```sh
bash ../../.claude/skills/blood-field-notes/scripts/setup-bloodshot.sh
bash render.sh             # 1280x720, 12 samples, upscaled to 1080p in out/six.mp4
bash render.sh 480 4       # quick look
```

`render.sh` runs one process per frame, because the Linux tracer takes deforming bodies only from the geometry bank. Rerun it to resume.
