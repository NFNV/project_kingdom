#!/bin/bash
set -e
project_dir="$(cd "$(dirname "$0")/../.." && pwd)"
godot_bin="$HOME/Downloads/Godot.app/Contents/MacOS/Godot"
if [ ! -x "$godot_bin" ]; then
  godot_bin="/Applications/Godot.app/Contents/MacOS/Godot"
fi
if [ ! -x "$godot_bin" ]; then
  godot_bin="$(command -v godot || command -v godot4 || true)"
fi
if [ ! -x "$godot_bin" ]; then
  echo "Open experiments/combat_lab_v01/arena.tscn in Godot and press F6."
  exit 1
fi
exec "$godot_bin" --path "$project_dir" res://experiments/combat_lab_v01/arena.tscn
