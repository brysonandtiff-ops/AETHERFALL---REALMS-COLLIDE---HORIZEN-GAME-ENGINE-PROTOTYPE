# Aetherfall 0.5.24 · Light and spell effects

Open **Bot Match** on Home, choose Solsera, select Relaxed and start. Approach the ward along the left side of the first bridge. Hold the primary attack and press **F** then **E** on a group. Use **Q** to dash. At full charge press **G** while targeting a visible enemy. Press **V** to compare first-person and shoulder views.

The [0.5.23 match guide](REACH_0523.md) covers controls, routes and all six local match kits. The control clock, combat rules, bot behavior, inputs, collision layout and source character models are unchanged in this pass.

## Visual cues

- On the court, the outer rim shows the holder. The inner arc tracks the challenge over 2.25 seconds. Alternating blue and rose indicate a contest. The score panel also states the outcome in words. A change of ownership sends a ripple out from the centre.
- In combat, a ribbon connects a cast to its endpoint. A dash leaves a wake along the actual path. Gold sparks scatter on damage, blue sparks sweep around shields, and mint sparks rise from healing. Charged attacks add a second wave and a short pool of light.
- Incoming damage leaves a directional arc. A green edge means you received healing. A plus sign on the reticle confirms that you healed a target. The ultimate icon fills with charge. First-person arms catch the cast colour.
- In the training range, try K.R.A.I.T.O.R’s Vault and Symbion’s recovery skills. Their releases share the spark and contact shaders. The home screen, hero gallery and practice results share an illuminated dial behind the hero.
- Use **Tour the Reach** to compare the moon, high galleries, gilded paths, waterfalls and valleys. The practice range and Starfall use separate contact maps.

## Performance and comfort

Quality uses twelve sky-visibility samples for moon shafts and contact shading in the valley pass. Balanced uses six samples. Both tiers use one instanced batch of airborne embers per world when glow and motion are enabled. Performance skips the valley pass, moving foot shadows, ambient embers, dash trails, extra contact flares and the secondary spell light. It retains ownership and targeting cues.

Starfall reuses four pools of GLB effects. They hold at most twelve ribbons, ten ground pulses, eight shells and eight endpoint flares on Quality or Balanced. Each recipient reuses its spark batch. The simulation clock advances the pools, so pausing holds them in place. Results and Rematch clear active effects. The light budget is one extra short-lived, shadowless light at a time.

Reduced motion keeps a static dial, sky lighting, crystal and floor etching. The ownership arc still follows the score. It suppresses moving contact sparks, dash trails, shell animations, arm kick, takeover pulses and transient spell lights. The reduced graphics settings preserve the original cast timings and hit checks.

## Verification

Use a temporary copy of the project for the first import. Run from the game directory with Godot 4.7.2.

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 -s tests/starfall_light_test.gd
godot --headless --fixed-fps 60 -s tests/starfall_match_test.gd
godot --headless --fixed-fps 60 -s tests/starfall_routes_test.gd
godot --headless --fixed-fps 60 -s tests/reach_cinema_test.gd
```

For visual review, compare the same camera on the same graphics preset against 0.5.23 at `aa1b6cdd0189a8a9e57469454bb4055e73a7be93`. Check that close casts leave the reticle readable, moving heroes stay visible during an ultimate and the objective resets on Rematch. Use physical devices to judge frame pacing, colour and heat. A separate checkout of the prior commit allows rollback without changing saved progress.
