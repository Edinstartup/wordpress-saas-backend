#!/bin/bash
# Renders screenshots of the given levels (software Vulkan via Xvfb works headless).
cd "$(dirname "$0")/.."
OUT=documentation/screenshots
for spec in "$@"; do
  id="${spec%%:*}"; yaws="${spec#*:}"; [ "$yaws" = "$spec" ] && yaws="0"
  scene=$(grep -l "level_id = &\"$id\"" scenes -r | head -1)
  timeout 150 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 res://tests/tools/capture.tscn -- res://$scene $PWD/$OUT/$id 45 "$yaws" 2>&1 | grep -E "CAPTURED|SCRIPT ERROR" 
done
