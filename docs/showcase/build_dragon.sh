#!/bin/sh
# Joins the dragon_*.lua parts into dragon_scene.lua (a Leorix script cannot load other files).
# Usage: sh build_dragon.sh [extra.lua ...]   (extra files, e.g. a camera override, are appended last)
cd "$(dirname "$0")" || exit 1
out=dragon_scene.lua
: > "$out"
for p in lib village ground landmarks body fire main rig look; do
  [ -f "dragon_$p.lua" ] && { cat "dragon_$p.lua" >> "$out"; printf '\n' >> "$out"; }
done
for x in "$@"; do cat "$x" >> "$out"; printf '\n' >> "$out"; done
echo "wrote $out ($(wc -l < "$out") lines)"
