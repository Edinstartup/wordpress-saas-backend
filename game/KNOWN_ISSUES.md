# Known Issues and Limitations

This list is intentionally candid. Items marked **PLACEHOLDER / TEMPORARY** are not final production assets.

## Assets
- **Ćaki and Defko are TEMPORARY ORIGINAL PROXY characters.** No owner designs were supplied: `assets/source/characters/caki|defko/` was empty, and no AGENTS.md existed. The proxies follow `documentation/ART_STYLE.md`. Gameplay is fully decoupled from the visuals: replacing `assets/characters/<id>/<id>.glb` with a model that uses the same animation names (see `tools/blender/characters.py`) is enough. The same pipeline can rig an unrigged owner mesh by reusing the skeleton and pose library.
- Hero skinning is **rigid per-part** (each body part is weighted 100% to one bone). This is robust, but elbows, knees and the neck show cartoon-style part overlap rather than smooth deformation.
- Hero animations (55 for Ćaki, 57 for Defko) are **procedurally keyed pose animations**, not hand-animated. Missing: foot IK (some foot sliding at in-between speeds is possible), finger animation, and facial shapes beyond blink, jaw flap and head tracking. Hand-authored animation polish is still needed for a commercial release.
- Bosses, enemies and NPCs are part-based models animated procedurally (rotating and bobbing named parts); they have no skeletal animation.
- Audio is original and procedurally synthesized, but **nobody has listened to it**. Levels, keys and loops were verified numerically only. Character "voices" are gibberish formant blips; there is no voice acting.
- `push_loop.wav` is re-triggered while pushing rather than looping via an import flag.

## Gameplay
- The Upside-Down City's "gravity changes" are low-gravity fields, updraft lifts and rotating or rotatable geometry. The controller does **not** support walking on walls or ceilings with true gravity inversion.
- The companion AI doesn't use grapple, air dash or companion launch on its own. When the player's breadcrumbs show a double jump the companion can't do, it waits (and tells you). Once the player is far enough away, it bond-warps to a safe spot near the player, never while holding a puzzle position.
- A **pull** animation exists, but there is no pull mechanic; blocks are push-only. Puzzle reset (R) returns blocks home if they get stuck.
- Boss fights share one boss framework. Each boss has its own model, vulnerability rule and attack mix, but the attack *types* (charge, lob, shockwave, stomp, rain) are reused.
- "Hidden paths" in Biscuit Boulevard are off-route ledges below the avenue edge; there are no invisible platforms.

## Verification gaps
- **No full human playthrough** has been performed. All verification is automated: 61 tests, the campaign validator over all 27 levels, and in-engine screenshots.
- **Campaign length (target 4–7 hours) has not been measured.** It can't be claimed without real playtesting.
- **60 FPS on mid-range hardware has not been measured**; no GPU was available. Performance numbers in TEST_REPORT.md come from CPU software rendering, with draw-call, primitive and memory counts.
- The Windows build was exported but not executed (no Windows machine available). The Linux build was smoke-tested headless.
- Steam Deck and PlayStation/Xbox controllers have not been physically tested; input mapping and prompt switching are implemented and covered by unit tests.
- Dialogue in Bosnian/Serbian (primary) and English was written for this project; a native-speaker editorial pass is recommended.

## Minor
- The low-poly look comes from automatic simplification at load time, not hand-made low-poly models. Very small details can lose shape, and per-vertex PS1 "jitter" / affine texture warping are not emulated.
- Level layouts themselves are still built from rectangular platforms. The terrain, colours and outlines blend them in, but the levels were not re-sculpted into organic shapes.
- Natural terrain is generated procedurally around the hand-built levels; it isn't hand-sculpted.
  - Hills and mountains are scenery; they can't be explored.
  - The playable route is unchanged: the generator keeps every gameplay object, spark arc and route segment clear.
  - The terrain stays out of the navigation mesh, so the companion never paths onto it.
- Physics-interpolation warnings may print for cameras in headless test runs; they are harmless.
- Some decorative props are placed by scatter raycasts and can occasionally overlap other decoration.
