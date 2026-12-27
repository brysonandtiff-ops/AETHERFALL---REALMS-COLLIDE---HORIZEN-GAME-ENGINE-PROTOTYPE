#!/usr/bin/env bash
# From the repository root: GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/new-evidence-directory
set -euo pipefail
MODE="${AF_EVIDENCE_MODE:-all}"
case "$MODE" in all|prepare) ;; *) echo 'AF_EVIDENCE_MODE must be all or prepare' >&2; exit 2 ;; esac
if [[ -n "${AF_REACH_CAPTURE_HERO:-}" ]]; then
  echo 'Full/prepare evidence cannot inherit a partial hero filter' >&2
  exit 2
fi
GODOT="${GODOT:-godot}"
OUT="${1:?Supply a new output directory}"
tested_commit=$(git rev-parse --verify HEAD)
if [[ -n "${EXPECTED_TESTED_SHA:-}" && "$tested_commit" != "$EXPECTED_TESTED_SHA" ]]; then
  echo "Expected checkout $EXPECTED_TESTED_SHA, found $tested_commit" >&2
  exit 1
fi
mkdir "$OUT"
OUT=$(cd "$OUT" && pwd)
mkdir "$OUT/frames"
# The shared helper installs only on disposable hosted Ubuntu, using its signed sources.
python3 tools/ensure_native_media_tools.py

"$GODOT" --version | tee "$OUT/engine.txt"
grep -q '^4\.8\.stable' "$OUT/engine.txt"
printf '%s\n' "$tested_commit" > "$OUT/tested-commit.txt"
printf '%s\n' "${PR_HEAD_SHA:-$tested_commit}" > "$OUT/source-head.txt"
printf '%s\n' 'Graphical Linux native software-rendered scripted test; NOT Android, human input or production FPS.' > "$OUT/scope.txt"

# Run from the same immutable source ZIP delivered with the evidence.
source_dir=$(mktemp -d)
trap 'rm -rf -- "$source_dir"' EXIT
source_zip="$OUT/Unbound-Reach-Godot-Project.zip"
git archive --format=zip --output="$source_zip" "$tested_commit" \
  game docs/game-design/TANK_REACH_PLAYTEST.md docs/game-design/DAMAGE_REACH_PLAYTEST.md \
  docs/art/proposals/DAMAGE_REACH_MODELS.json docs/art/proposals/REACH_TWILIGHT_0_5_12.md \
  art/blender/characters/*/Reach_Damage.blend tools/build_damage_trial_models.py \
  art/asset_registry.json docs/characters/plans \
  art/blender/characters/*/Reach_Tank.blend tools/build_tank_trial_models.py \
  docs/game-design/UNBOUND_REACH_PLAYTEST.md docs/game-design/UNBOUND_REACH_PLAYER_HUD.json \
  docs/game-design/THORNDELL_TRIAL.md docs/game-design/LOCKJAW_TRIAL.md docs/game-design/KUMBRALO_TRIAL.md \
  docs/game-design/HERO_ROSTER.md docs/game-design/MESHY_PHONE_IMPORTS.json docs/game-design/ROSTER_PRACTICE.md \
  docs/game-design/SYPHRA_TRIAL.md docs/characters/plans/CHR_Syphra.json \
  docs/game-design/KRAITOR_TRIAL.md docs/characters/plans/CHR_KRAIT.json docs/characters/KRAITOR_WINGED_CANON_V3.md \
  evidence/characters/CHR_KRAIT art/blender/characters/CHR_KRAIT tools/build_kraitor_v3.py tools/build_kraitor_v4.py tools/build_kraitor_v5_viewmodel.py \
  docs/game-design/NYXARA_TRIAL.md docs/characters/plans/CHR_Nyxara.json \
  evidence/characters/CHR_Nyxara art/blender/characters/CHR_Nyxara tools/build_nyxara_v3.py tools/build_nyxara_v4.py tools/repair_armor_surface.py \
  evidence/characters/CHR_Syphra art/blender/characters/CHR_Syphra tools/build_syphra_v2.py tools/build_syphra_v3.py tools/build_syphra_v4.py \
  docs/characters/SUPPORT_BLOCKOUTS_HANDOFF_V01.md \
  art/concepts/characters/CHR_Kumbralo art/blender/characters/CHR_Kumbralo tools/build_kumbralo_trial.py
unzip -q "$source_zip" -d "$source_dir"
project="$source_dir/game"
# Import the immutable archive once with fresh, engine-generated settings.
export XDG_DATA_HOME="$source_dir/user-data"
export XDG_CONFIG_HOME="$source_dir/editor-config"
export XDG_CACHE_HOME="$source_dir/editor-cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
"$GODOT" --headless --path "$project" --import 2>&1 | tee "$OUT/import.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/import.log"; then exit 1; fi
# Retain the five-frame boot on the same imported project.
"$GODOT" --headless --path "$project" --quit-after 5 2>&1 | tee "$OUT/boot.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/boot.log"; then exit 1; fi
printf '%s\n' 'AETHERFALL_IMPORT_BOOT_PASS' | tee -a "$OUT/boot.log"
timeout 75 "$GODOT" --headless --path "$project" --script res://tests/xbox_range_test.gd 2>&1 | tee "$OUT/xbox.log"
grep -q '^XBOX_RANGE_NATIVE_PASS:' "$OUT/xbox.log"
timeout 75 "$GODOT" --headless --path "$project" --script res://tests/unified_startup_test.gd 2>&1 | tee "$OUT/startup.log"
grep -q '^AETHERFALL_UNIFIED_STARTUP_PASS:' "$OUT/startup.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/xbox.log" "$OUT/startup.log"; then exit 1; fi
timeout 75 "$GODOT" --headless --path "$project" --script res://tests/unbound_reach_test.gd 2>&1 | tee "$OUT/native.log"
grep -q '^UNBOUND_REACH_NATIVE_PASS:' "$OUT/native.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/import.log" "$OUT/native.log"; then exit 1; fi
timeout 75 "$GODOT" --headless --path "$project" --fixed-fps 60 --script res://tests/thorndell_trial_test.gd 2>&1 | tee "$OUT/thorndell.log"
grep -q '^THORNDELL_TRIAL_PASS:' "$OUT/thorndell.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/thorndell.log"; then exit 1; fi
timeout 75 "$GODOT" --headless --path "$project" --fixed-fps 60 --script res://tests/lockjaw_trial_test.gd 2>&1 | tee "$OUT/lockjaw.log"
grep -q '^LOCKJAW_TRIAL_PASS:' "$OUT/lockjaw.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/lockjaw.log"; then exit 1; fi
timeout 75 "$GODOT" --headless --path "$project" --fixed-fps 60 --script res://tests/kumbralo_trial_test.gd 2>&1 | tee "$OUT/kumbralo.log"
grep -q '^KUMBRALO_TRIAL_PASS:' "$OUT/kumbralo.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/kumbralo.log"; then exit 1; fi
for suite in hero_roster dreadhull_drill roster_practice reach_hero_playtest command_menu reach_ui reach_environment syphra_trial kraitor_trial nyxara_trial tank_reach_views damage_reach_views; do
  timeout 75 "$GODOT" --headless --path "$project" --fixed-fps 60 --script "res://tests/${suite}_test.gd" 2>&1 | tee "$OUT/$suite.log"
  grep -q "^${suite^^}_PASS:" "$OUT/$suite.log"
  if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/$suite.log"; then exit 1; fi
done
for suite in starfall_match starfall_alpha starfall_kit starfall_team starfall_feel starfall_arrival starfall_light starfall_routes starfall_input_recovery starfall_intent_order reach_controller_ownership starfall_feedback starfall_teamplay starfall_gap; do
  timeout 75 "$GODOT" --headless --path "$project" --fixed-fps 60 --script "res://tests/${suite}_test.gd" 2>&1 | tee "$OUT/$suite.log"
  grep -Eq "^${suite^^}_PASS([ :]|$)" "$OUT/$suite.log"
  if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/$suite.log"; then exit 1; fi
done
timeout 75 "$GODOT" --headless --audio-driver Dummy --path "$project" --fixed-fps 60 --script res://tests/capture_audio_shutdown_test.gd 2>&1 | tee "$OUT/capture_audio_shutdown.log"
grep -q '^CAPTURE_AUDIO_SHUTDOWN_PASS:' "$OUT/capture_audio_shutdown.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/capture_audio_shutdown.log"; then exit 1; fi
python3 tools/verify_private_lan.py --project "$project" --output-dir "$OUT/private-lan" 2>&1 | tee "$OUT/private_lan.log"
if [[ "$MODE" == prepare ]]; then
  python3 tools/unbound_reach_evidence_shards.py seal-prepared "$OUT"
  exit 0
fi
export LIBGL_ALWAYS_SOFTWARE=1
mkdir "$OUT/frames/damage" "$OUT/damage-views"
AF_DAMAGE_CAPTURE_DIR="$OUT/damage-views" AF_DAMAGE_FRAME_DIR="$OUT/frames/damage" \
  xvfb-run -a timeout 620 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 854x480 --fixed-fps 60 --path "$project" --script res://tests/damage_reach_views_test.gd 2>&1 | tee "$OUT/damage-graphics.log"
grep -q '^DAMAGE_REACH_VIEWS_PASS: .*742 rendered frames' "$OUT/damage-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/damage-graphics.log"; then exit 1; fi
damage_snapshots=("$OUT"/damage-views/CHR_*.png)
[[ "${#damage_snapshots[@]}" == 24 ]]
test -s "$OUT/damage-views/Reach_Twilight_Hub.png"
test -s "$OUT/damage-views/Reach_Twilight_Arena.png"
ffmpeg -v error -xerror -framerate 24 -i "$OUT/frames/damage/frame-%03d.png" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/Reach_Damage_Abilities.mp4"
[[ "$(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$OUT/Reach_Damage_Abilities.mp4")" == 742 ]]
mkdir "$OUT/frames/tanks" "$OUT/tank-views"
AF_TANK_CAPTURE_DIR="$OUT/tank-views" AF_TANK_FRAME_DIR="$OUT/frames/tanks" \
  xvfb-run -a timeout 620 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 854x480 --fixed-fps 60 --path "$project" --script res://tests/tank_reach_views_test.gd 2>&1 | tee "$OUT/tank-graphics.log"
grep -q '^TANK_REACH_VIEWS_PASS: .*728 rendered frames' "$OUT/tank-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/tank-graphics.log"; then exit 1; fi
tank_snapshots=("$OUT"/tank-views/*.png)
[[ "${#tank_snapshots[@]}" == 22 ]]
ffmpeg -v error -xerror -framerate 24 -i "$OUT/frames/tanks/frame-%03d.png" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/Reach_Tanks_Abilities.mp4"
[[ "$(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$OUT/Reach_Tanks_Abilities.mp4")" == 728 ]]
mkdir "$OUT/frames/nyxara"
AF_NYXARA_CAPTURE_DIR="$OUT" AF_NYXARA_MOTION_DIR="$OUT/frames/nyxara" \
  xvfb-run -a timeout 215 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --path "$project" --script res://tests/nyxara_trial_test.gd 2>&1 | tee "$OUT/nyxara-graphics.log"
grep -q '^NYXARA_TRIAL_PASS:' "$OUT/nyxara-graphics.log"
grep -q '^NYXARA_V4_MOTION_PASS:' "$OUT/nyxara-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/nyxara-graphics.log"; then exit 1; fi
for capture in Profile Umbra_Screen Total_Eclipse Void_Grasp; do
  test -s "$OUT/Nyxara_$capture.png"
done
ffmpeg -v error -xerror -framerate 24 -i "$OUT/frames/nyxara/frame-%03d.png" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/Nyxara_V4_Reach.mp4"
[[ "$(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$OUT/Nyxara_V4_Reach.mp4")" == 150 ]]
mkdir "$OUT/frames/kraitor"
AF_KRAITOR_CAPTURE_DIR="$OUT" AF_KRAITOR_MOTION_DIR="$OUT/frames/kraitor" \
  xvfb-run -a timeout 215 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --path "$project" --script res://tests/kraitor_trial_test.gd 2>&1 | tee "$OUT/kraitor-graphics.log"
grep -q '^KRAITOR_TRIAL_PASS:' "$OUT/kraitor-graphics.log"
grep -q '^KRAITOR_V5_MOTION_PASS:' "$OUT/kraitor-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/kraitor-graphics.log"; then exit 1; fi
test -s "$OUT/Kraitor_Profile.png"
test -s "$OUT/Kraitor_Intercept.png"
test -s "$OUT/Kraitor_V5_First_Person.png"
test -s "$OUT/Kraitor_V5_Portrait.png"
ffmpeg -v error -xerror -framerate 24 -i "$OUT/frames/kraitor/frame-%03d.png" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/Kraitor_V5_Motion.mp4"
kraitor_frames=("$OUT"/frames/kraitor/frame-*.png)
[[ "$(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$OUT/Kraitor_V5_Motion.mp4")" == "${#kraitor_frames[@]}" ]]
AF_SYPHRA_CAPTURE_DIR="$OUT" xvfb-run -a timeout 215 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --path "$project" --script res://tests/syphra_trial_test.gd 2>&1 | tee "$OUT/syphra-graphics.log"
grep -q '^SYPHRA_TRIAL_PASS:' "$OUT/syphra-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/syphra-graphics.log"; then exit 1; fi
test -s "$OUT/Syphra_Profile.png"
test -s "$OUT/Syphra_Dominion.png"
test -s "$OUT/Syphra_Perch.png"
mkdir "$OUT/frames/syphra"
AF_SYPHRA_MOTION_DIR="$OUT/frames/syphra" xvfb-run -a timeout 175 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 24 --path "$project" --script res://tests/syphra_motion_capture.gd 2>&1 | tee "$OUT/syphra-motion.log"
grep -q '^SYPHRA_V4_MOTION_PASS:' "$OUT/syphra-motion.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/syphra-motion.log"; then exit 1; fi
cp "$OUT/frames/syphra/frame-000.png" "$OUT/Syphra_V4_In_Game.png"
ffmpeg -v error -xerror -framerate 24 -i "$OUT/frames/syphra/frame-%03d.png" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/Syphra_V4_Motion.mp4"
motion_frames=("$OUT"/frames/syphra/frame-*.png)
[[ "$(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$OUT/Syphra_V4_Motion.mp4")" == "${#motion_frames[@]}" ]]
AF_COMMAND_MENU_CAPTURE_DIR="$OUT" xvfb-run -a timeout 110 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --path "$project" --script res://tests/command_menu_test.gd 2>&1 | tee "$OUT/command-menu-graphics.log"
grep -q '^COMMAND_MENU_PASS:' "$OUT/command-menu-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/command-menu-graphics.log"; then exit 1; fi
for capture in Home Heroes Practice_Lab Compact; do
  test -s "$OUT/Command_$capture.png"
done
AF_REACH_HERO_CAPTURE_DIR="$OUT" xvfb-run -a timeout 170 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --path "$project" --script res://tests/reach_hero_playtest_test.gd 2>&1 | tee "$OUT/reach-hero-graphics.log"
grep -q '^REACH_HERO_PLAYTEST_PASS:' "$OUT/reach-hero-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/reach-hero-graphics.log"; then exit 1; fi
for capture in Hub Hero_Trials Lockjaw Cupcake ThornDell_Root; do
  test -s "$OUT/Reach_050_$capture.png"
done
export AF_CAPTURE_DIR="$OUT/frames"
xvfb-run -a timeout 220 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 24 --path "$project" --script res://tests/unbound_reach_capture.gd 2>&1 | tee "$OUT/graphics.log"
grep -q '^UNBOUND_REACH_GRAPHICAL_CAPTURE:' "$OUT/graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/graphics.log"; then exit 1; fi
for item in '015 hub' '059 arena-hit' '077 sniper' '132 support'; do read -r frame name <<< "$item"; cp "$OUT/frames/frame-$frame.png" "$OUT/$name.png"; done
ffmpeg -v error -framerate 24 -start_number 0 -i "$OUT/frames/frame-%03d.png" -frames:v 180 -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/range-interactions.mp4"
ffprobe -v error -select_streams v:0 -show_entries stream=width,height,nb_frames,duration -of json "$OUT/range-interactions.mp4" > "$OUT/video-metadata.json"
python3 - "$OUT/video-metadata.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding='utf-8') as f:
    stream = json.load(f)['streams'][0]
if int(stream['nb_frames']) != 180 or abs(float(stream['duration']) - 7.5) > 0.05:
    raise SystemExit('Unexpected recording length')
PY
# Genuine single-take title -> hub -> drills -> title demonstration from the same checkout.
mkdir -p "$OUT/frames/unified"
export AF_UNIFIED_CAPTURE_DIR="$OUT/frames/unified" AF_FORCE_TOUCH_UI=1
xvfb-run -a timeout 280 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 24 --path "$project" --script res://tests/unified_playtest_capture.gd 2>&1 | tee "$OUT/unified-graphics.log"
grep -q '^AETHERFALL_UNIFIED_VISUAL_PASS:' "$OUT/unified-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/unified-graphics.log"; then exit 1; fi
ffmpeg -v error -framerate 24 -start_number 0 -i "$OUT/frames/unified/frame-%03d.png" -frames:v 240 -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/unified-startup-drills.mp4"
ffprobe -v error -select_streams v:0 -show_entries stream=width,height,nb_frames,duration -of json "$OUT/unified-startup-drills.mp4" > "$OUT/unified-startup-metadata.json"
python3 - "$OUT/unified-startup-metadata.json" <<'PY'
import json,sys
stream=json.load(open(sys.argv[1],encoding="utf-8"))["streams"][0]
assert int(stream["nb_frames"])==240 and int(stream["width"])==960 and int(stream["height"])==540
assert abs(float(stream["duration"])-10.0)<0.05
PY
AF_THORNDELL_CAPTURE_DIR="$OUT" xvfb-run -a timeout 180 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 30 --path "$project" --script res://tests/thorndell_trial_test.gd 2>&1 | tee "$OUT/thorndell-graphics.log"
grep -q '^THORNDELL_TRIAL_PASS:' "$OUT/thorndell-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/thorndell-graphics.log"; then exit 1; fi
test -s "$OUT/ThornDell.png"
test -s "$OUT/ThornDell_Abilities.png"
mkdir "$OUT/frames/thorndell"
AF_FORCE_TOUCH_UI=0 AF_THORNDELL_MOTION_DIR="$OUT/frames/thorndell" \
  xvfb-run -a timeout 180 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 24 --path "$project" --script res://tests/thorndell_motion_capture.gd 2>&1 | tee "$OUT/thorndell-motion.log"
grep -q '^THORNDELL_MOTION_CAPTURE_PASS:' "$OUT/thorndell-motion.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/thorndell-motion.log"; then exit 1; fi
ffmpeg -v error -xerror -framerate 24 -i "$OUT/frames/thorndell/frame-%03d.png" -frames:v 168 -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/ThornDell_Motion.mp4"
[[ "$(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$OUT/ThornDell_Motion.mp4")" == 168 ]]
AF_FORCE_TOUCH_UI=0 AF_LOCKJAW_CAPTURE_DIR="$OUT" \
  xvfb-run -a timeout 180 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 30 --path "$project" --script res://tests/lockjaw_trial_test.gd 2>&1 | tee "$OUT/lockjaw-graphics.log"
grep -q '^LOCKJAW_TRIAL_PASS:' "$OUT/lockjaw-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/lockjaw-graphics.log"; then exit 1; fi
test -s "$OUT/Lockjaw.png"
test -s "$OUT/Lockjaw_Rend.png"
AF_FORCE_TOUCH_UI=0 AF_KUMBRALO_CAPTURE_DIR="$OUT" \
  xvfb-run -a timeout 180 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 30 --path "$project" --script res://tests/kumbralo_trial_test.gd 2>&1 | tee "$OUT/kumbralo-graphics.log"
grep -q '^KUMBRALO_TRIAL_PASS:' "$OUT/kumbralo-graphics.log"
if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/kumbralo-graphics.log"; then exit 1; fi
test -s "$OUT/Kumbralo.png"
test -s "$OUT/Kumbralo_Transport.png"
test -s "$OUT/Kumbralo_Mist.png"
for suite in hero_roster dreadhull_drill roster_practice; do
  AF_FORCE_TOUCH_UI=0 AF_ROSTER_CAPTURE_DIR="$OUT" \
    xvfb-run -a timeout 100 "$GODOT" --display-driver x11 --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 30 --path "$project" --script "res://tests/${suite}_test.gd" 2>&1 | tee "$OUT/$suite-graphics.log"
  grep -q "^${suite^^}_PASS:" "$OUT/$suite-graphics.log"
  if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):' "$OUT/$suite-graphics.log"; then exit 1; fi
done
test -s "$OUT/Hero_Roster.png"
test -s "$OUT/Murkfin_Roster.png"
test -s "$OUT/Cupcake_Roster.png"
test -s "$OUT/Dreadhull_Roster.png"
test -s "$OUT/Dreadhull_Model.png"
test -s "$OUT/Dreadhull_Drill.png"
test -s "$OUT/Tidebreaker_Practice.png"
test -s "$OUT/Temporis_Practice.png"
test -s "$OUT/Cupcake_Practice.png"
(cd "$OUT" && sha256sum *.png *.mp4 *.txt *.zip > SHA256SUMS)
