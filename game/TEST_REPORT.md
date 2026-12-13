# Test Report

All results below were produced by the automated tools in this repository on the build machine.
**They are automated checks, not a human playthrough.** Gameplay tests drive the real characters with scripted input through Godot's
physics (Jolt, 60 Hz) in headless mode.

## Automated test suite

Run: `godot --headless --path . res://tests/test_runner.tscn`

- Generated: 2026-12-13T00:25:28, engine 4.8-stable (official)
- **61 tests, 0 failed, 613 assertions**

| Suite | Test | Result | Time (ms) |
|---|---|---|---|
| test_save | test_roundtrip | PASS | 1 |
| test_save | test_backup_and_corruption_recovery | PASS | 1 |
| test_save | test_checksum_tamper_detected | PASS | 0 |
| test_save | test_migration_v1 | PASS | 1 |
| test_save | test_delete_and_summary | PASS | 0 |
| test_save | test_progression_save_load | PASS | 1 |
| test_settings_input | test_settings_persist | PASS | 2 |
| test_settings_input | test_audio_bus_volume_applied | PASS | 0 |
| test_settings_input | test_preset | PASS | 0 |
| test_settings_input | test_rebind_and_conflict | PASS | 1 |
| test_settings_input | test_event_serialization | PASS | 0 |
| test_settings_input | test_prompts_exist | PASS | 0 |
| test_progression | test_catalog_totals | PASS | 0 |
| test_progression | test_duplicate_prevention | PASS | 0 |
| test_progression | test_unlock_chain | PASS | 0 |
| test_progression | test_abilities_order | PASS | 1 |
| test_progression | test_completion_bounds | PASS | 2 |
| test_localization | test_all_keys_have_both_languages | PASS | 3 |
| test_localization | test_dialogue_keys_exist | PASS | 2 |
| test_localization | test_bosnian_glyphs_in_fonts | PASS | 2 |
| test_localization | test_locale_switch | PASS | 1 |
| test_movement | test_jump_heights | PASS | 4211 |
| test_movement | test_variable_jump_height | PASS | 1766 |
| test_movement | test_coyote_time | PASS | 1181 |
| test_movement | test_jump_buffer | PASS | 1131 |
| test_movement | test_double_jump | PASS | 2383 |
| test_movement | test_defko_has_no_double_jump | PASS | 2345 |
| test_movement | test_run_speeds_and_sprint | PASS | 2888 |
| test_movement | test_frame_rate_independence | PASS | 3823 |
| test_movement | test_step_climb_and_moving_platform | PASS | 3888 |
| test_movement | test_ledge_grab_and_climb | PASS | 1941 |
| test_abilities | test_wall_jump | PASS | 1072 |
| test_abilities | test_air_dash | PASS | 978 |
| test_abilities | test_ground_slam_breaks_floor | PASS | 2286 |
| test_abilities | test_charge_breaks_barrier | PASS | 1958 |
| test_abilities | test_lift_and_throw_into_socket | PASS | 3551 |
| test_abilities | test_caki_cannot_lift_heavy | PASS | 1056 |
| test_abilities | test_push_block_onto_plate | PASS | 3098 |
| test_abilities | test_crawl_tunnel_caki_only | PASS | 6878 |
| test_abilities | test_grapple | PASS | 2713 |
| test_abilities | test_companion_launch_switches_to_caki | PASS | 3559 |
| test_party_companion | test_switching_preserves_state | PASS | 1110 |
| test_party_companion | test_switch_denied_in_cinematic | PASS | 883 |
| test_party_companion | test_companion_follows | PASS | 6221 |
| test_party_companion | test_companion_stay_and_follow_commands | PASS | 7714 |
| test_party_companion | test_companion_recovers_when_far | PASS | 3634 |
| test_party_companion | test_companion_holds_plate_when_switched_away | PASS | 3629 |
| test_party_companion | test_companion_assist_command | PASS | 4710 |
| test_world_systems | test_plate_weights | PASS | 1329 |
| test_world_systems | test_puzzle_gate_and_reset | PASS | 3885 |
| test_world_systems | test_collectible_persistence | PASS | 1931 |
| test_world_systems | test_health_damage_and_knockout | PASS | 4844 |
| test_world_systems | test_hazard_fall_respawn | PASS | 3224 |
| test_world_systems | test_boss_defeat_restores_core | PASS | 5078 |
| test_flow | test_main_menu_loads | PASS | 902 |
| test_flow | test_new_game_intro_skip_reaches_hub | PASS | 2623 |
| test_flow | test_level_transition_and_pause | PASS | 695 |
| test_flow | test_dialogue_progression | PASS | 2000 |
| test_flow | test_full_campaign_progression | PASS | 1 |
| test_flow | test_corrupt_save_menu_path | PASS | 1 |
| test_flow | test_postgame_load_into_hub | PASS | 587 |

## Campaign validator

Run: `godot --headless --path . res://tests/tools/validate_levels.tscn`

For every level, the validator checks that the scene loads and that the spawn point, checkpoints and exits have floor under them.
It also checks: that heroes don't spawn inside geometry; that collectible counts are correct (100 sparks and 3 tickets per main level); that no collectible ID is duplicated across the campaign;
that puzzles are wired (inputs and outputs); that the abilities each level requires are available by then; that a boss is present; and that the mandatory route is reachable: rise per step is checked against
real jump capabilities (Ćaki 3.38 m with double jump, Defko 1.56 m), and gaps along each segment against Defko's 4.2 m jump, after simulating that all puzzles are solved.

- Generated: 2026-12-13T00:27:03 — **0 errors, 10 warnings** across 27 levels

| Level | Kind | Result | Sparks | Tickets | Checkpoints | Route points | Load (ms) | Warnings |
|---|---|---|---|---|---|---|---|---|
| hub | hub | OK | 0 | 0 | 0 | 1 | 418 | - |
| w1_l1 | main | OK | 100 | 3 | 1 | 17 | 166 | 5 collectibles have no ground within 14 m below (e.g. (0.7, 3.6, -25.0), (15.2, 6.2, -69.4), (16.4, 6.5, -70.8)) |
| w1_l2 | main | OK | 100 | 3 | 2 | 9 | 210 | - |
| w1_l3 | main | OK | 100 | 3 | 3 | 18 | 169 | - |
| w1_boss | boss | OK | 0 | 0 | 1 | 1 | 138 | - |
| w1_challenge | challenge | OK | 20 | 0 | 1 | 2 | 124 | 20 collectibles have no ground within 14 m below (e.g. (0.0, 1.6, -8.0), (0.0, 3.1, -8.0), (0.0, 4.6, -8.0)) |
| w2_l1 | main | OK | 100 | 3 | 2 | 12 | 140 | - |
| w2_l2 | main | OK | 100 | 3 | 1 | 9 | 129 | - |
| w2_l3 | main | OK | 100 | 3 | 2 | 11 | 135 | 3 collectibles have no ground within 14 m below (e.g. (4.0, 9.2, -14.0), (4.0, 9.2, -15.7), (4.0, 9.2, -17.3)) |
| w2_boss | boss | OK | 0 | 0 | 1 | 1 | 125 | - |
| w2_challenge | challenge | OK | 10 | 0 | 1 | 2 | 135 | - |
| w3_l1 | main | OK | 100 | 3 | 2 | 9 | 130 | 11 collectibles have no ground within 14 m below (e.g. (0.0, 0.6, -9.0), (0.0, 2.7, -11.0), (0.0, 3.9, -13.0)) |
| w3_l2 | main | OK | 100 | 3 | 2 | 7 | 127 | 9 collectibles have no ground within 14 m below (e.g. (0.0, 0.8, -15.0), (0.0, 0.8, -18.0), (0.0, 0.8, -21.0)) |
| w3_l3 | main | OK | 100 | 3 | 2 | 15 | 128 | 2 collectibles have no ground within 14 m below (e.g. (2.0, 9.0, -13.5), (4.0, 11.0, -15.0)) |
| w3_boss | boss | OK | 0 | 0 | 1 | 1 | 132 | - |
| w3_challenge | challenge | OK | 14 | 0 | 1 | 2 | 128 | - |
| w4_l1 | main | OK | 100 | 3 | 2 | 8 | 150 | - |
| w4_l2 | main | OK | 100 | 3 | 2 | 10 | 141 | 1 collectibles have no ground within 14 m below (e.g. (-3.6, 15.9, -50.8)) |
| w4_l3 | main | OK | 100 | 3 | 2 | 6 | 123 | - |
| w4_boss | boss | OK | 0 | 0 | 1 | 1 | 138 | - |
| w4_challenge | challenge | OK | 9 | 0 | 0 | 2 | 128 | - |
| w5_l1 | main | OK | 100 | 3 | 2 | 8 | 135 | 2 collectibles have no ground within 14 m below (e.g. (-1.8, 2.1, -55.4), (1.8, 4.1, -59.6)) |
| w5_l2 | main | OK | 100 | 3 | 2 | 8 | 128 | 4 collectibles have no ground within 14 m below (e.g. (-3.0, 0.6, -6.0), (3.0, 0.6, -10.0), (-3.0, 0.6, -14.0)) |
| w5_l3 | main | OK | 100 | 3 | 3 | 11 | 134 | 3 collectibles have no ground within 14 m below (e.g. (0.0, 8.900001, -29.0), (0.0, 10.5, -31.0), (0.0, 11.0, -33.0)) |
| w5_boss | boss | OK | 0 | 0 | 1 | 1 | 134 | - |
| w5_challenge | challenge | OK | 6 | 0 | 1 | 2 | 133 | - |
| finale | finale | OK | 16 | 0 | 2 | 6 | 128 | - |

Warnings like "N collectibles have no ground within 14 m below" are intentional sparks along jump arcs, low-gravity leaps and
updrafts. The tool lists examples so each one can be reviewed.

## Manual / visual checks performed

- Screenshots of every level, the menus and the characters were rendered in-engine (Forward+, lavapipe) and inspected; see `documentation/screenshots/`.
  Issues found and fixed: the boss-arena spawn cramped the camera; the festival arch blocked the hub spawn camera; Defko's original expression read as grumpy; floor gaps that caused falls in W2-L1, W4-L1 and W4-L3; sparks embedded in geometry; and the squash spring blowing up at low FPS.
- Not performed: a full human playthrough with a controller, real-GPU frame-rate measurement, Windows runtime test (the Windows build was exported but not executed here) and Steam Deck testing.

