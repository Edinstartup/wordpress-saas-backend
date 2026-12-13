# Build Instructions

## Requirements
- **Godot 4.8-stable** (standard build, not .NET). Verified with `4.8.stable.official.6b1d9928d`.
- Godot 4.8 export templates, required only for exporting builds.
- Optional, only to regenerate assets:
  - Python 3.11+ with `numpy` and `Pillow`, plus `ffmpeg` (audio).
  - `bpy` 5.x, which is Blender as a Python module (`pip install bpy`), or Blender 5.x (3D assets).

## Run the game
```bash
godot --path game                 # opens the game (boots to the splash/menu)
godot -e --path game              # opens the editor
```
On the first open, Godot imports all assets (GLB models, audio, fonts, the translation CSV). In a headless environment, run `godot --headless --path game --import` first.

## Export
```bash
cd game
godot --headless --export-release "Windows Desktop" build/windows/CakiDefko.exe
godot --headless --export-release "Linux" build/linux/CakiDefko.x86_64
```
Presets live in `export_presets.cfg`. They exclude tests, documentation, tools and raw sources from the shipped PCK.

## Automated tests and validation
```bash
cd game
godot --headless --path . res://tests/test_runner.tscn        # unit + gameplay + integration tests → documentation/test_results.json
godot --headless --path . res://tests/tools/validate_levels.tscn   # campaign validator → documentation/validation_report.json
tools/capture_all.sh w1_l1:0,180 hub:0                        # screenshots (needs xvfb-run + a Vulkan or software Vulkan driver)
```

## Regenerating generated content
| Content | Command |
|---|---|
| Hero models, rigs and animations (Ćaki, Defko) + portraits | `python3 tools/blender/characters.py` |
| Environment prop library (104 props) | `python3 tools/blender/props_library.py` |
| Enemies, bosses, NPCs (part-based) | `python3 tools/blender/creatures_library.py` |
| Music, ambience, SFX, voices | `python3 tools/generation/generate_audio.py` then `python3 tools/generation/verify_audio.py` |
| Localization CSV (Bosnian + English) | `python3 tools/generation/build_strings.py` |
| Level scene wrappers | `python3 tools/generation/make_level_scenes.py` |

All generators are deterministic and seeded. Editable sources are saved to `assets/source/blend/`.

## Saves and settings
Runtime data is written to Godot's user directory under `CakiDefko/`. On Linux that is `~/.local/share/CakiDefko/`; on Windows it is `%APPDATA%\CakiDefko\`. It contains:
- `saves/slot_N.save` (plus `.bak` backup copies)
- `settings.cfg`
- `input.cfg`

Nothing mutable is written inside `res://`.
