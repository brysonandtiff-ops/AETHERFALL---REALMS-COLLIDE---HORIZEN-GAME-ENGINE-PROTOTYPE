# Fleet cloud capture receipt — 5 Dec 2026

This receipt ties the README "Cloud capture" row to the exact source it recorded.
It is **cloud evidence only**. It is not real-phone proof, not gameplay proof and not a release certificate. Release stays **HOLD**.

| Field | Value |
|---|---|
| Source commit captured | `b99d862070926d73d7c698399445e9c2baf273e5` (`main` on 2026-12-05, before the README-only commit 6346b5d) |
| How the source was taken | `git archive b99d862 game` into a clean temporary folder (no local edits) |
| Project | `game/project.godot` |
| Engine | Godot `4.7.2.stable.official.ed1daf0bf`, Linux x86_64 binary SHA-256 `8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e` (official 4.7.2 release; owner sign-off of this hash is still pending) |
| Run | `--headless --import`, then `--rendering-driver opengl3 --write-movie --fixed-fps 30 --quit-after 600` under Xvfb (1280×720, software GL) |
| Input | none (idle run, no player input) |
| Result | 20.0 s recording. Import and run logs hold no `ERROR:` or `SCRIPT ERROR` lines |
| Where the files are | owner's private evidence storage (not linked from this public repo) |

## SHA-256 manifest

```
fee5357272b2119f5eacf841fc86830104b3b1041e44a4d716a71a676033749c  aetherfall---realms-collide---horizen-game-engine-prototype_gameplay_capture.mp4
12f4ff44f39e6e33e89d5038896120afd6ade141a63d6942fdbabb8f08e0d656  aetherfall---realms-collide---horizen-game-engine-prototype_frame_1s.png
12f4ff44f39e6e33e89d5038896120afd6ade141a63d6942fdbabb8f08e0d656  aetherfall---realms-collide---horizen-game-engine-prototype_frame_5s.png
381d343b7f21eeea884ff5b381c952cba7356f6b320769d948cdf67592f1dc31  aetherfall---realms-collide---horizen-game-engine-prototype_frame_10s.png
381d343b7f21eeea884ff5b381c952cba7356f6b320769d948cdf67592f1dc31  aetherfall---realms-collide---horizen-game-engine-prototype_frame_18s.png
66617891ed455cb1711b02feeb31d2f7c8fa0a8d8b1ed97bdb2c2b0d770a81c8  aetherfall---realms-collide---horizen-game-engine-prototype_contact_sheet.png
f15ffd4c558b01611d562c8c257508942bdc2dc542124f423ae2a592a46edfa6  import.log
60075d96371414b1c68e8b35a3647325bb56cb568d6385469098dde1c402322f  capture.log
```

The four frames show only **two distinct images** (1 s = 5 s, 10 s = 18 s). This idle run proves that the project imports and renders in Godot 4.7.2 in the cloud. It does not prove that any gameplay works.

## Not verified

- Real-phone acceptance (Android 17): NOT RUN.
- Gameplay with input, combat or the work in open pull requests: NOT RUN.
- Independent review of this capture: NOT DONE.
