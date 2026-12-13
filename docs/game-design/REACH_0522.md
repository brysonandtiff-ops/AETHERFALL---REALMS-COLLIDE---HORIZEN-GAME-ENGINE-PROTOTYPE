# The Unbound Reach 0.5.22

Open `game/project.godot` in Godot 4.7.2. Once assets finish importing, press **F5**.

## Take the tour

Select **Tour the Reach** on Home for a 25-second flight. Six camera moves show the floating islands, Western Arch, Crystal Overlook, Rescue Gardens, Arena and Northern Citadel. The last view hands control to you in the Hero Hub. **Enter Hero Hub** on Home still goes straight there. **Heroes** and **Practice Lab** still launch their own activities.

- Select **Pause** or press **Space** to hold the camera. Select **Resume** or press **Space** again to continue. Clouds and leaves can still move while the camera is paused.
- **Next** advances to another view. **Finish** on the last view enters the hub. Select **Enter hub**, press **Esc**, or use the controller's **B** or **Start** button to leave early.
- In **Display**, turn on **Reduced motion** for six still views. Advance at your own pace. This also stops the new cloud drift and blossom movement.
- **Menu music** controls the hall and tour theme. **Bloom & colour grading** controls the world colour pass independently of the clouds.

## What to look for

Try **Balanced** first. Look below the bridges for the cloud deck and towards the towers for the warmer light. Cross the garden paths and look for damp stone beneath the cherry trees. Follow the engraved compass patterns around the four lookouts. On the Home and Heroes pages, compare the highlights and shadows on a moving model.

| Display setting | Cloud deck | Moving blossoms | Hero preview shadows | Extra contact shading |
| --- | --- | --- | --- | --- |
| Quality | Yes | Yes | Yes | Yes |
| Balanced | Yes | Yes | Yes | No |
| Performance | No | No | No | No |

The cloud layer uses seven depth-clipped samples through a cached noise field. Quality adds nearby contact shading from scene depth. Both effects share one pass drawn on the imported Veil mesh. Glass, ability effects and HUD elements draw afterwards. Performance keeps the sky and distant haze. The new work has no measured frame-rate target on a physical phone.

The tour uses its own camera and suppresses practice input. It never takes the player off the hub spawn. Terrain collision, route connections, trial rules, hero designs, GLB files and animation clips are unchanged. The material and lighting work cannot add missing rig or mesh detail. Character detail still varies across the roster.

## Regression checks

Use a disposable copy of the project. Run these commands from the copy of `game/`.

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 -s tests/reach_cinematic_test.gd
godot --headless --fixed-fps 60 -s tests/reach_glb_test.gd
godot --headless --fixed-fps 60 -s tests/reach_crossings.gd
godot --headless --fixed-fps 60 -s tests/reach_hero_playtest_test.gd
```

For window checks, set `AF_REACH_HERO_CAPTURE_DIR` to an existing writable folder and run `godot --fixed-fps 60 -s tests/reach_cinematic_test.gd` with a display. Inspect the title, buttons, camera handoff and narrow layout. Resizing the desktop window simulates screen sizes only. Check thermal performance, touch gestures and safe areas on a device before mobile sign-off.

For comparison or rollback, open the previous playtest at commit `5dcc67767e66bc164da5f9a0e95cab3a3d2d8935` in a separate checkout. No saved data migration is needed.
