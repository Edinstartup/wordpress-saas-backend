# Architecture

Godot **4.8-stable**, Forward+ renderer, Jolt physics, strongly typed GDScript.
Physics runs at a fixed 60 Hz with physics interpolation enabled. Level content is
authored in code through a level-building toolkit (`LevelKit`). Each playable space is a
small `.tscn` wrapper around its level script, so all 27 spaces stay reviewable and diffable.

## Directory layout
```
game/
  project.godot, export_presets.cfg
  assets/
    characters/{caki,defko}/*.glb   rigged heroes (Blender-generated, 25 bones, 55–57 actions)
    environments/props|enemies|bosses|npcs/*.glb   104 props, 10 enemies, 6 bosses, 5 NPCs
    audio/music|ambience|sfx|voice  original procedural audio (123 files)
    fonts/                          Baloo 2 + Nunito (SIL OFL)
    shaders/                        toon_world, foliage, water, collectible, energy, sky, outline
    icons/                          app icon + generated character portraits
    source/blend/                   editable .blend sources (ignored by Godot via .gdignore)
  localization/strings.csv          Bosnian (primary) + English, ~530 keys
  scenes/                           bootstrap, menus, ui, characters, cinematics, worlds/<world>/<level>.tscn
  scripts/
    core/        event_bus, settings_manager, input_manager, scene_manager, game_manager
    audio/       audio_manager
    save/        save_manager
    progression/ progression_manager
    dialogue/    dialogue_manager, dialogue_db
    characters/  game_character, movement_config, character_intent, player_brain, party,
                 character_visual, procedural_face_modifier
    abilities/   ability (base) + 13 abilities (double/wall jump, air dash, grapple, crawl,
                 attack, ground slam, charge, lift/throw, heavy push, companion launch, passives)
    ai/          companion_ai
    camera/      camera_rig
    enemies/     enemy (10 families), enemy_projectile
    bosses/      boss (6 bosses), boss_projectile, boss_shockwave
    puzzles/     puzzle_input, pressure_plate, lever, socket, liftable, push_block,
                 powered_mover, puzzle_controller, pattern_display, inverter
    world/       collectible, checkpoint, exit/level/world portals, moving/rotating platforms,
                 conveyor, bounce pad, crumble platform, force zone, water, hazard, grapple
                 anchor, launch pad, breakable, camera zone, trigger zone, air pocket, crusher,
                 ferris wheel, NPC, activation point, effects, material library, mesh factory,
                 props loader, world themes, environment builder, level catalog
    levels/      level_base, level_kit, boss_level, hub/, w1..w5/, finale/
    cinematics/  cinematic_player, intro_cinematic, ending_cinematic
    ui/          ui_theme, menu_util, boot, main_menu, settings_menu, pause_menu, world_map,
                 level_complete, credits, hud, dialogue_box
  tests/         test framework, unit/gameplay/integration suites, campaign validator, capture tool
  tools/         blender/ (characters, props, creatures), generation/ (audio, strings, scenes)
```

## Autoloads (singletons)
| Autoload | Responsibility |
|---|---|
| `EventBus` | Signals only (no state): switching, health, collectibles, puzzles, bosses, dialogue, camera shake. |
| `SettingsManager` | Graphics, audio, gameplay and accessibility settings; presets; persisted to `user://settings.cfg`. |
| `InputManager` | Default bindings, runtime rebinding with conflict swap, device detection, dynamic prompts, disconnect pause. |
| `AudioManager` | Buses (Master/Music/SFX/Dialogue/Ambience/UI), music crossfade, ambience, pooled 2D/3D SFX with pitch variation, pause low-pass. |
| `SaveManager` | Three slots; atomic write → verify → rotate backup; SHA-256 checksum; corruption fallback; migration. |
| `ProgressionManager` | Campaign state: collectibles, levels, cores, bosses, abilities, flags, hub stage, completion. |
| `DialogueManager` | Blocking conversations and non-blocking barks; all text is translation keys. |
| `SceneManager` | Fades plus threaded background loading. |
| `GameManager` | Level registration, team health and difficulty, knockouts, autosave, pause and overlays. |

Ownership is one-way: gameplay nodes emit `EventBus` signals or call manager APIs, and managers never reach into scenes.

## Character pipeline (control is decoupled from visuals)
```
PlayerBrain ─┐              ┌─> Ability nodes (try_trigger / physics_active / try_air_jump)
             ├─> CharacterIntent ─> GameCharacter (CharacterBody3D, fixed physics)
CompanionAI ─┘                         │ anim_event / jumped / landed signals
                                       └─> CharacterVisual (model + AnimationTree + procedural layer)
```
- **GameCharacter** reads only a `CharacterIntent`, so switching just moves the `PlayerBrain` to the other hero and enables the other hero's `CompanionAI`. State, position, velocity and held object are untouched.
- **MovementConfig** `.tres` files hold all tuning (speeds, accelerations, gravity, coyote time, jump buffer, air control, body size, swim).
- **States**: NORMAL, ABILITY, LEDGE_HANG, LEDGE_CLIMB, SWIM, STUN, KNOCKOUT, CINEMATIC.
- **CharacterVisual** builds an `AnimationTree`: a transition node over locomotion, carry, crawl, air, swim, push and hang blend spaces, plus two crossfading action slots. On top of that it adds procedural squash and stretch, lean and turn tilt. A `SkeletonModifier3D` (`ProceduralFaceModifier`) handles head tracking, blinking and jaw-flap while talking. Replacing the hero model only requires a GLB whose animation names match.

## Companion AI
States: Idle, Follow, CatchUp, Wait, HoldPosition, Navigate, JumpTraversal, ClimbTraversal, Assist, Interact, React, Recover, Cinematic. To reach the player it tries, in order:
1. Direct steering over continuous, hazard-free ground. It aims behind and beside the player relative to the camera, so it doesn't block the view.
2. A `NavigationAgent3D` path on a navmesh baked at level start.
3. The player's breadcrumb trail. Crumbs are platform-relative so moving platforms work, and they mark where the player jumped and double-jumped. The companion replays jumps and waits if it lacks a required ability.

Recovery runs path recalculation, then breadcrumbs, then a "bond warp" to a safe crumb near the player, preferring spots outside the camera frustum. It never warps while holding an assigned puzzle position.

## Levels
`LevelBase` builds the environment (`EnvironmentBuilder`), then calls `build(kit)`. After that it spawns the party, camera and HUD, bakes navigation, registers with `GameManager` and plays the intro conversation. `LevelKit` provides placement helpers (slabs, pillars, ramps, stairs, crawl tunnels, props, scatter, MultiMesh grass, collectibles with deterministic IDs, every mechanism, puzzles, enemies, NPCs, triggers, camera zones). It also records the mandatory route for the validator. `BossLevel` adds the boss lifecycle and core restoration.

### Retro (PS1 cartoon) style
Low-poly models: `MaterialLibrary.low_poly()` runs from `toonify()` when `graphics/retro_style` is on.
- For each triangle surface it indexes the mesh, simplifies it to ~40% with `SurfaceTool.generate_lod` (meshes under 120 triangles are kept), then de-indexes it and regenerates flat normals.
- Skin weights are kept; meshes with blend shapes are skipped.
- The result is cached per source mesh.
- Shader-based level geometry and terrain get faceting from derivative normals.

Outlines: `scripts/world/retro_post_effect.gd` is a `CompositorEffect` (compute shader, POST_TRANSPARENT) that `EnvironmentBuilder` attaches to every WorldEnvironment.
1. Pass 0 copies colour into a scratch texture.
2. Pass 1 draws ink lines from depth silhouettes (inner and outer side, skipping features thinner than the line), depth-curvature creases, and colour edges that sit on a depth step.

Line width scales with screen height. Colour quantisation and dither are available but off by default (`color_levels` 255, `dither_amount` 0).

### Natural terrain
`scripts/world/terrain_builder.gd` runs after a level's `build()`.

How it works:
1. It raycasts the finished geometry on a grid of about 2 m cells.
2. It computes a distance field to all gameplay: solid ground, plus mid-air marks from gameplay objects, spark arcs and route segments.
3. It turns that field into a heightfield.

The heightfield has two modes:
- **mesa** (levels): rock rises under thick ground, and canyons sit below the kill plane, then hills, then ridged mountains.
- **valley** (hub): the ground continues outward, then cliffs and mountains. Enclosed holes such as the canal and the lab hatch stay open.

The result is one mesh with `terrain.gdshader` (colour by height and slope) and a trimesh collider (group `unsafe`), plus a themed water/lava surface.

It is added outside the `Navigation` region, so the baked navmesh and the companion ignore it. Unsupported decoration within 3 m of the terrain is snapped onto it, together with its collider. `terrain_mode` on `LevelBase` can override the mode or set `none`.

## Puzzles (data-driven)
`PuzzleInput` subclasses (pressure plates with weights, slam plates, levers with timed/pulse/complex variants, colour and tag sockets, activation points) feed a `PuzzleController`. The controller supports four modes (`all`, `any`, `sequence`, `count`) plus latch, persistence, reset (R) and hints. Its outputs are any nodes implementing `set_powered(bool)`: gates, bridges and lifts (`PoweredMover`), moving platforms, conveyors (stop or reverse), water levels, Ferris wheel, crushers, exits, and `Inverter` adapters for route switching. Liftables and push blocks return home when lost.

## Persistence
Saves are JSON wrapped in `{checksum, body}`. They are written to a temp file and verified before the previous file is rotated into `.bak`. Loading falls back to the backup when the main file is corrupt. Version migration lives in `SaveManager.migrate`. Spawning raycasts to valid floor, so a loaded checkpoint can never place characters inside geometry.

## Rendering and performance
- One toon shader family is reused everywhere, with material caching and mesh caching per platform size.
- Grass and flowers use MultiMesh with visibility ranges.
- Particles scale with quality settings; directional shadows have 4 splits; SSAO and MSAA are optional.
- Navigation is baked once per level; companion repaths are throttled to every 0.35 s; audio uses fixed pools (12×2D, 24×3D).
