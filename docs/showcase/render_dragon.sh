#!/bin/sh
# Renders the dragon showcase: the hero frame plus three crops, the project file and the rigged GLB.
# Usage: sh docs/showcase/render_dragon.sh [spp]    (run from the repository root; one render at a time)
set -e
SPP=${1:-640}
EXE=${LEORIX:-build/leorix.exe}
TMP=${TMPDIR:-/tmp}
sh docs/showcase/build_dragon.sh
$EXE --headless-render docs/showcase/dragon_scene.lua docs/images/hero_dragon.png --width 2400 --height 1200 --spp "$SPP" --denoise 1 \
     --save docs/showcase/dragon_scene.leorix --export-glb docs/showcase/dragon_rigged.glb
# the other views are the same scene with a different camera appended
printf 'camera{eye = {17, 29, 24}, target = {5, 24.5, -10}, lens = 50}\n' > "$TMP/dragon_cam_head.lua"
printf 'camera{eye = {45, 10, 38}, target = {30, 8, -4}, lens = 40}\n' > "$TMP/dragon_cam_fire.lua"
printf 'camera{eye = {42, 15, 68}, target = {6, 17, -14}, lens = 27}\n' > "$TMP/dragon_cam_wide.lua"
for v in head:dragon_head fire:village_fire wide:dragon_wide; do
  cam=${v%%:*}; out=${v##*:}
  sh docs/showcase/build_dragon.sh "$TMP/dragon_cam_$cam.lua" > /dev/null
  $EXE --headless-render docs/showcase/dragon_scene.lua "docs/images/$out.png" --width 1600 --height 900 --spp $((SPP / 2)) --denoise 1
done
sh docs/showcase/build_dragon.sh   # leave the committed scene file with the hero camera
