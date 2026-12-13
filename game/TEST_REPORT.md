# Test Report

All results below were produced by the automated tools in this repository on the build machine.
**They are automated checks, not a human playthrough.** Gameplay tests drive the real characters with scripted input through Godot's
physics (Jolt, 60 Hz) in headless mode.

## Automated test suite

Run: `godot --headless --path . res://tests/test_runner.tscn`

- Generated: 2026-12-13T01:27:54, engine 4.8-stable (official)
- **61 tests, 0 failed, 613 assertions**

| Suite | Test | Result | Time (ms) |
|---|---|---|---|
| test_save | test_roundtrip | PASS | 1 |
| test_save | test_backup_and_corruption_recovery | PASS | 0 |
| test_save | test_checksum_tamper_detected | PASS | 1 |
| test_save | test_migration_v1 | PASS | 0 |
| test_save | test_delete_and_summary | PASS | 1 |
| test_save | test_progression_save_load | PASS | 0 |
| test_settings_input | test_settings_persist | PASS | 2 |
| test_settings_input | test_audio_bus_volume_applied | PASS | 0 |
| test_settings_input | test_preset | PASS | 1 |
| test_settings_input | test_rebind_and_conflict | PASS | 1 |
| test_settings_input | test_event_serialization | PASS | 0 |
| test_settings_input | test_prompts_exist | PASS | 0 |
| test_progression | test_catalog_totals | PASS | 0 |
| test_progression | test_duplicate_prevention | PASS | 0 |
| test_progression | test_unlock_chain | PASS | 0 |
| test_progression | test_abilities_order | PASS | 0 |
| test_progression | test_completion_bounds | PASS | 3 |
| test_localization | test_all_keys_have_both_languages | PASS | 3 |
| test_localization | test_dialogue_keys_exist | PASS | 2 |
| test_localization | test_bosnian_glyphs_in_fonts | PASS | 3 |
| test_localization | test_locale_switch | PASS | 0 |
| test_movement | test_jump_heights | PASS | 4222 |
| test_movement | test_variable_jump_height | PASS | 1765 |
| test_movement | test_coyote_time | PASS | 1179 |
| test_movement | test_jump_buffer | PASS | 1132 |
| test_movement | test_double_jump | PASS | 2382 |
| test_movement | test_defko_has_no_double_jump | PASS | 2346 |
| test_movement | test_run_speeds_and_sprint | PASS | 2891 |
| test_movement | test_frame_rate_independence | PASS | 3820 |
| test_movement | test_step_climb_and_moving_platform | PASS | 3883 |
| test_movement | test_ledge_grab_and_climb | PASS | 1951 |
| test_abilities | test_wall_jump | PASS | 1061 |
| test_abilities | test_air_dash | PASS | 979 |
| test_abilities | test_ground_slam_breaks_floor | PASS | 2291 |
| test_abilities | test_charge_breaks_barrier | PASS | 1966 |
| test_abilities | test_lift_and_throw_into_socket | PASS | 3548 |
| test_abilities | test_caki_cannot_lift_heavy | PASS | 1042 |
| test_abilities | test_push_block_onto_plate | PASS | 3104 |
| test_abilities | test_crawl_tunnel_caki_only | PASS | 6883 |
| test_abilities | test_grapple | PASS | 2717 |
| test_abilities | test_companion_launch_switches_to_caki | PASS | 3556 |
| test_party_companion | test_switching_preserves_state | PASS | 1109 |
| test_party_companion | test_switch_denied_in_cinematic | PASS | 884 |
| test_party_companion | test_companion_follows | PASS | 6219 |
| test_party_companion | test_companion_stay_and_follow_commands | PASS | 7716 |
| test_party_companion | test_companion_recovers_when_far | PASS | 3629 |
| test_party_companion | test_companion_holds_plate_when_switched_away | PASS | 3638 |
| test_party_companion | test_companion_assist_command | PASS | 4715 |
| test_world_systems | test_plate_weights | PASS | 1312 |
| test_world_systems | test_puzzle_gate_and_reset | PASS | 3885 |
| test_world_systems | test_collectible_persistence | PASS | 1925 |
| test_world_systems | test_health_damage_and_knockout | PASS | 4854 |
| test_world_systems | test_hazard_fall_respawn | PASS | 3216 |
| test_world_systems | test_boss_defeat_restores_core | PASS | 5082 |
| test_flow | test_main_menu_loads | PASS | 912 |
| test_flow | test_new_game_intro_skip_reaches_hub | PASS | 2674 |
| test_flow | test_level_transition_and_pause | PASS | 712 |
| test_flow | test_dialogue_progression | PASS | 2000 |
| test_flow | test_full_campaign_progression | PASS | 1 |
| test_flow | test_corrupt_save_menu_path | PASS | 1 |
| test_flow | test_postgame_load_into_hub | PASS | 609 |

## Campaign validator

Run: `godot --headless --path . res://tests/tools/validate_levels.tscn`

For every level, the validator checks that the scene loads and that the spawn point, checkpoints and exits have floor under them.
It also checks: that heroes don't spawn inside geometry; that collectible counts are correct (100 sparks and 3 tickets per main level); that no collectible ID is duplicated across the campaign;
that puzzles are wired (inputs and outputs); that the abilities each level requires are available by then; that a boss is present; and that the mandatory route is reachable: rise per step is checked against
real jump capabilities (Ćaki 3.38 m with double jump, Defko 1.56 m), and gaps along each segment against Defko's 4.2 m jump, after simulating that all puzzles are solved.

- Generated: 2026-12-13T01:29:30 — **0 errors, 10 warnings** across 27 levels

| Level | Kind | Result | Sparks | Tickets | Checkpoints | Route points | Load (ms) | Warnings |
|---|---|---|---|---|---|---|---|---|
| hub | hub | OK | 0 | 0 | 0 | 4 | 629 | - |
| w1_l1 | main | OK | 100 | 3 | 1 | 17 | 233 | 5 collectibles have no ground within 14 m below (e.g. (0.7, 3.6, -25.0), (15.2, 6.2, -69.4), (16.4, 6.5, -70.8)) |
| w1_l2 | main | OK | 100 | 3 | 2 | 9 | 138 | - |
| w1_l3 | main | OK | 100 | 3 | 3 | 18 | 168 | - |
| w1_boss | boss | OK | 0 | 0 | 1 | 1 | 132 | - |
| w1_challenge | challenge | OK | 20 | 0 | 1 | 2 | 135 | 20 collectibles have no ground within 14 m below (e.g. (0.0, 1.6, -8.0), (0.0, 3.1, -8.0), (0.0, 4.6, -8.0)) |
| w2_l1 | main | OK | 100 | 3 | 2 | 12 | 136 | - |
| w2_l2 | main | OK | 100 | 3 | 1 | 9 | 158 | - |
| w2_l3 | main | OK | 100 | 3 | 2 | 11 | 137 | 3 collectibles have no ground within 14 m below (e.g. (4.0, 9.2, -14.0), (4.0, 9.2, -15.7), (4.0, 9.2, -17.3)) |
| w2_boss | boss | OK | 0 | 0 | 1 | 1 | 134 | - |
| w2_challenge | challenge | OK | 10 | 0 | 1 | 2 | 126 | - |
| w3_l1 | main | OK | 100 | 3 | 2 | 9 | 133 | 11 collectibles have no ground within 14 m below (e.g. (0.0, 0.6, -9.0), (0.0, 2.7, -11.0), (0.0, 3.9, -13.0)) |
| w3_l2 | main | OK | 100 | 3 | 2 | 7 | 133 | 9 collectibles have no ground within 14 m below (e.g. (0.0, 0.8, -15.0), (0.0, 0.8, -18.0), (0.0, 0.8, -21.0)) |
| w3_l3 | main | OK | 100 | 3 | 2 | 15 | 132 | 2 collectibles have no ground within 14 m below (e.g. (2.0, 9.0, -13.5), (4.0, 11.0, -15.0)) |
| w3_boss | boss | OK | 0 | 0 | 1 | 1 | 130 | - |
| w3_challenge | challenge | OK | 14 | 0 | 1 | 2 | 134 | - |
| w4_l1 | main | OK | 100 | 3 | 2 | 8 | 128 | - |
| w4_l2 | main | OK | 100 | 3 | 2 | 10 | 135 | 1 collectibles have no ground within 14 m below (e.g. (-3.6, 15.9, -50.8)) |
| w4_l3 | main | OK | 100 | 3 | 2 | 6 | 138 | - |
| w4_boss | boss | OK | 0 | 0 | 1 | 1 | 132 | - |
| w4_challenge | challenge | OK | 9 | 0 | 0 | 2 | 124 | - |
| w5_l1 | main | OK | 100 | 3 | 2 | 8 | 136 | 2 collectibles have no ground within 14 m below (e.g. (-1.8, 2.1, -55.4), (1.8, 4.1, -59.6)) |
| w5_l2 | main | OK | 100 | 3 | 2 | 8 | 129 | 4 collectibles have no ground within 14 m below (e.g. (-3.0, 0.6, -6.0), (3.0, 0.6, -10.0), (-3.0, 0.6, -14.0)) |
| w5_l3 | main | OK | 100 | 3 | 3 | 11 | 140 | 3 collectibles have no ground within 14 m below (e.g. (0.0, 8.900001, -29.0), (0.0, 10.5, -31.0), (0.0, 11.0, -33.0)) |
| w5_boss | boss | OK | 0 | 0 | 1 | 1 | 120 | - |
| w5_challenge | challenge | OK | 6 | 0 | 1 | 2 | 138 | - |
| finale | finale | OK | 16 | 0 | 2 | 6 | 133 | - |

Warnings like "N collectibles have no ground within 14 m below" are intentional sparks along jump arcs, low-gravity leaps and
updrafts. The tool lists examples so each one can be reviewed.

## Performance measurements

Run: `xvfb-run godot --path . res://tests/tools/perf_probe.tscn`

- Renderer: forward_plus on **llvmpipe (LLVM 20.1.2, 256 bits) — Mesa lavapipe software Vulkan** (software rasterizer, Intel(R) Xeon(R) Processor @ 2.30GHz, 4 cores)
- **Frame rates and frame times here come from CPU software rendering, so they are NOT representative of a real GPU.**
  Draw calls, primitives, node counts, memory, script and physics CPU time, and load times are meaningful. The 60 FPS target on mid-range
  gaming hardware has **not been measured**, because no GPU is available in this environment.

| Level | Load (ms) | Build (ms) | Avg frame (ms, SW render) | Script (ms) | Physics (ms) | Nav (ms) | Draw calls | Primitives | Objects | Nodes | Static mem (MB) | Nav polys |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| hub | 11570.5 | 805.0 | 351.91 | 356.78 | 1.75 | 0.01 | 1170 | 584808 | 1505 | 738 | 173.3 | 539 |
| w1_l1 | 2992.1 | 77.0 | 346.23 | 348.91 | 2.53 | 0.01 | 775 | 447968 | 1271 | 931 | 188.9 | 162 |
| w1_l2 | 1196.6 | 49.0 | 299.96 | 306.19 | 2.52 | 0.01 | 719 | 427032 | 1112 | 888 | 190.3 | 111 |
| w1_l3 | 1505.9 | 76.0 | 334.65 | 337.42 | 2.27 | 0.01 | 858 | 504155 | 1177 | 871 | 193.6 | 159 |
| w1_boss | 1357.2 | 22.0 | 323.85 | 329.25 | 1.22 | 0.01 | 643 | 386150 | 888 | 355 | 199.4 | 301 |
| w1_challenge | 481.6 | 11.0 | 244.01 | 249.49 | 1.48 | 0.01 | 213 | 184280 | 313 | 343 | 199.2 | 14 |
| w2_l1 | 608.3 | 48.0 | 308.52 | 311.99 | 2.19 | 0.01 | 536 | 397380 | 922 | 844 | 205.2 | 92 |
| w2_l2 | 1280.5 | 44.0 | 319.5 | 322.8 | 2.7 | 0.01 | 605 | 397359 | 906 | 799 | 206.1 | 115 |
| w2_l3 | 578.1 | 22.0 | 274.66 | 279.56 | 2.22 | 0.01 | 490 | 308797 | 775 | 751 | 206.5 | 43 |
| w2_boss | 544.1 | 14.0 | 285.45 | 291.31 | 1.51 | 0.03 | 490 | 340602 | 645 | 338 | 206.0 | 2 |
| w2_challenge | 550.7 | 19.0 | 224.29 | 231.2 | 1.61 | 0.01 | 194 | 152215 | 268 | 289 | 206.1 | 24 |
| w3_l1 | 678.2 | 30.0 | 293.07 | 297.03 | 2.66 | 0.01 | 528 | 263275 | 836 | 762 | 211.8 | 32 |
| w3_l2 | 523.2 | 19.0 | 266.45 | 269.99 | 2.52 | 0.02 | 454 | 234991 | 758 | 713 | 214.0 | 16 |
| w3_l3 | 579.4 | 29.0 | 286.94 | 290.72 | 2.87 | 0.01 | 694 | 292753 | 1001 | 765 | 214.6 | 55 |
| w3_boss | 616.1 | 11.0 | 298.04 | 306.46 | 1.41 | 0.01 | 591 | 272006 | 753 | 257 | 214.2 | 2 |
| w3_challenge | 513.0 | 9.0 | 246.71 | 254.92 | 1.92 | 0.01 | 244 | 181162 | 314 | 303 | 214.8 | 32 |
| w4_l1 | 606.3 | 42.0 | 332.9 | 338.08 | 3.76 | 0.01 | 619 | 221819 | 792 | 801 | 220.8 | 124 |
| w4_l2 | 631.6 | 25.0 | 326.0 | 331.6 | 2.74 | 0.01 | 470 | 263019 | 638 | 811 | 221.2 | 126 |
| w4_l3 | 659.5 | 35.0 | 333.61 | 339.9 | 3.23 | 0.01 | 644 | 277867 | 935 | 762 | 221.6 | 102 |
| w4_boss | 622.6 | 13.0 | 319.2 | 326.4 | 1.6 | 0.01 | 478 | 304541 | 669 | 272 | 221.0 | 4 |
| w4_challenge | 518.1 | 11.0 | 277.69 | 283.05 | 1.85 | 0.01 | 228 | 254299 | 302 | 276 | 221.4 | 15 |
| w5_l1 | 2151.0 | 43.0 | 310.01 | 315.02 | 3.35 | 0.01 | 613 | 286683 | 883 | 786 | 227.2 | 65 |
| w5_l2 | 552.4 | 21.0 | 312.12 | 315.58 | 2.83 | 0.01 | 555 | 317472 | 753 | 798 | 227.4 | 34 |
| w5_l3 | 762.0 | 32.0 | 334.41 | 339.16 | 3.09 | 0.01 | 611 | 385627 | 801 | 797 | 227.8 | 24 |
| w5_boss | 596.9 | 11.0 | 299.45 | 309.68 | 1.89 | 0.01 | 531 | 267878 | 661 | 261 | 228.1 | 2 |
| w5_challenge | 479.4 | 10.0 | 243.41 | 251.02 | 1.94 | 0.01 | 199 | 149263 | 276 | 267 | 228.3 | 12 |

## Builds
- `godot --headless --export-release "Linux"` → `build/linux/CakiDefko.x86_64` + `.pck` (exit 0). **Smoke-tested**: ran headless for 400 frames (boot → splash → menu) with no script errors.
- `godot --headless --export-release "Windows Desktop"` → `build/windows/CakiDefko.exe` + `.pck` (exit 0). **Not executed** (no Windows machine available).
- The performance probe hit its 25-minute limit under software rendering; 26 of 27 levels were sampled (w5_challenge was not).

## Manual / visual checks performed

- Screenshots of every level, the menus and the characters were rendered in-engine (Forward+, lavapipe) and inspected; see `documentation/screenshots/`.
  Issues found and fixed: the boss-arena spawn cramped the camera; the festival arch blocked the hub spawn camera; Defko's original expression read as grumpy; floor gaps that caused falls in W2-L1, W4-L1 and W4-L3; sparks embedded in geometry; and the squash spring blowing up at low FPS.
- Not performed: a full human playthrough with a controller, real-GPU frame-rate measurement, Windows runtime test (the Windows build was exported but not executed here) and Steam Deck testing.

