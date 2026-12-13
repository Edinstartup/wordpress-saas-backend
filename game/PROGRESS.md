# Progress / Implementation Checklist

Legend: ✅ implemented and verified by automated tests or validator · 🟢 implemented and visually checked (screenshots) ·
🟡 implemented with limitations (see KNOWN_ISSUES.md) · ⛔ not done

## Milestone 1 — Foundation
- ✅ Godot 4.8-stable project (Forward+, Jolt, 60 Hz physics with interpolation), 9 autoloads
- ✅ Input map with runtime rebinding, conflict swap, defaults, device detection, prompts, disconnect pause
- ✅ Scene management (fades, threaded loading)
- ✅ Save system: 3 slots, atomic replace, backup, checksum, corruption fallback, migration, deletion confirmation
- ✅ Settings persistence (graphics, audio, gameplay, accessibility)
- ✅ Startup: boot splash → title → main menu

## Milestone 2 — Core gameplay
- ✅ CharacterBody3D controller: camera-relative analog movement; walk/run/sprint; acceleration and deceleration; turning; air control (momentum-preserving); variable jump; coyote time and jump buffer; falling; soft and hard landings; slippery slides; moving-platform inheritance; slopes; step climbing; ledge grab and climb; swimming with breath; knockback; stun; respawn; interaction; carrying; switching
- ✅ Tuning in `resources/characters/*.tres` (MovementConfig), with the spec's starting values
- ✅ Frame-rate independence verified (60 Hz vs 120 Hz jump height test)
- ✅ Ćaki abilities: double jump, wall jump, air dash, grapple, narrow passage, mechanism expertise, precision air control
- ✅ Defko abilities: ground slam, heavy push, heavy lift, throw (auto-aim), charge, weight activation, companion launch
- ✅ Instant switching (Tab/Y): state preserved, ~0.3 s camera blend, HUD update, denied with feedback in cinematics
- ✅ Companion AI: 13 states, navmesh + breadcrumbs + direct steering, hold/assist/follow commands (tap/hold), recovery (bond warp, never away from a puzzle post), reactions
- ✅ Third-person camera: SpringArm3D collision, mouse/stick orbit, sensitivity and inversion, auto-recenter, focus recenter, look-ahead, vertical smoothing, adaptive zoom, camera zones, boss framing, adjustable shake
- 🟡 Animation: AnimationTree state architecture + 55/57 keyed actions per hero (all 45 shared + character-specific) + procedural squash and stretch, lean, head tracking, blink and talk. Keyed procedurally, not hand-animated; no foot IK

## Milestone 3 — Vertical slice (World 1)
- ✅ 3 levels + boss + challenge, puzzles, collectibles, enemies, HUD, audio, checkpoints, exits — validated; screenshots inspected

## Milestone 4 — Characters
- 🟡 Ćaki and Defko built, rigged (25 bones, adaptive skeleton incl. jaw, eyelids and accessories) and animated in Blender; exported GLB; portraits rendered. **Temporary original proxies**: no owner assets were provided

## Milestone 5 — Content
- ✅ Hub (Festival Town) with 6 evolution stages, NPCs, museum, playground, rooftops and secret room, canal, underground lab, side objective, challenge trophies
- ✅ 15 main levels, each with 100 sparks and 3 tickets (validated); shortcut, secret, character-specific section, environmental and combined puzzles
- ✅ 5 bosses (unique vulnerability mechanics, 3 phases each), 5 challenges, finale (3 phases, Director Zero)

## Milestone 6 — Narrative
- ✅ ~530 localized strings in Bosnian (primary) and English: dialogue for every story beat, barks, UI, hints, credits
- ✅ In-engine cinematic system (cuts, moves, orbits, dialogue sync, animation events, letterbox, fades, skip that keeps story state) — intro, boss intros, hub restorations, finale, ending
- ✅ Ending cinematic → credits → post-game hub; game-completed save state

## Milestone 7 — Polish
- 🟢 Natural terrain (`TerrainBuilder`) for the hub and all 27 levels, generated from each level's geometry:
  - Platforms become mesa tops with rock cliffs, and gaps become canyons with a river, sea, chocolate or lava below the kill plane.
  - Hills and snow-capped (themed) mountain ranges rise further out.
  - The hub sits in a valley ringed by cliffs and hills, with a winding river; the cliffs act as natural barriers.
  - Decoration is scattered across the slopes.
- 🟢 "PS1 cartoon" look (on by default, toggle in Settings → Graphics):
  - At level load, every model gets a low-poly, flat-shaded version: about 40% of its triangles, simplified with meshoptimizer via `SurfaceTool.generate_lod`.
  - A compositor post-process draws resolution-scaled ink outlines on everything: depth silhouettes, creases and colour edges.
  - Rendering stays at full resolution.
- 🟢 Terrain blends into the levels: it takes each world's ground and wall colours, and the hub's edge continues as a walkable meadow with grass, hills and wandering mountain ranges instead of a square cliff.
- 🟢 Toon shading family, wind foliage, stylized water with foam, sky with clouds, energy and collectible shaders, outlines on enemies, particles, MultiMesh grass, fog, glow, SSAO
- 🟢 Juicy UI: animated buttons, focus navigation, controller support, high-contrast prompts, subtitle sizes
- 🟢 Accessibility: subtitle size, high-contrast prompts, camera shake scale, reduced flashing, sprint toggle, extended timers, jump assist, navigation-hint arrow
- 🟡 Audio: complete original soundtrack and SFX (123 files), but not reviewed by ear

## Milestone 8 — Release validation
- ✅ 61 automated tests (unit, gameplay physics, integration) — all passing; campaign validator — 0 errors over 27 levels
- ✅ Performance probe (CPU software-render numbers; real-GPU FPS unmeasured)
- ✅ Windows + Linux export presets; builds exported (see BUILD_INSTRUCTIONS.md)
- ⛔ Human full playthrough and playtime measurement (not possible in this environment)
