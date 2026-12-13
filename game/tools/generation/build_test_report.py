"""Builds TEST_REPORT.md from documentation/test_results.json,
validation_report.json and performance_report.json (actual results)."""
import json, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
def load(n):
    p = os.path.join(ROOT, "documentation", n)
    return json.load(open(p)) if os.path.exists(p) else None
t = load("test_results.json"); v = load("validation_report.json"); perf = load("performance_report.json")
L = ["# Test Report", "",
     "All results below were produced by the automated tools in this repository on the build machine.",
     "**They are automated checks, not a human playthrough.** Gameplay tests drive the real characters with scripted input through Godot's",
     "physics (Jolt, 60 Hz) in headless mode.", ""]
if t:
    L += ["## Automated test suite", "", "Run: `godot --headless --path . res://tests/test_runner.tscn`", "",
          "- Generated: %s, engine %s" % (t["generated"], t["engine"]),
          "- **%d tests, %d failed, %d assertions**" % (t["tests"], t["failed"], t["asserts"]), "",
          "| Suite | Test | Result | Time (ms) |", "|---|---|---|---|"]
    for r in t["results"]:
        L.append("| %s | %s | %s | %d |" % (r["suite"], r["test"], "PASS" if r["passed"] else "FAIL: " + "; ".join(r["failures"]), r["ms"]))
    L.append("")
if v:
    L += ["## Campaign validator", "", "Run: `godot --headless --path . res://tests/tools/validate_levels.tscn`", "",
          "For every level, the validator checks that the scene loads and that the spawn point, checkpoints and exits have floor under them.",
          "It also checks: that heroes don't spawn inside geometry; that collectible counts are correct (100 sparks and 3 tickets per main level); that no collectible ID is duplicated across the campaign;",
          "that puzzles are wired (inputs and outputs); that the abilities each level requires are available by then; that a boss is present; and that the mandatory route is reachable: rise per step is checked against",
          "real jump capabilities (Ćaki %.2f m with double jump, Defko %.2f m), and gaps along each segment against Defko's %.1f m jump, after simulating that all puzzles are solved." % (v["capabilities"]["caki"]["rise"], v["capabilities"]["defko"]["rise"], v["capabilities"]["defko"]["gap"]), "",
          "- Generated: %s — **%d errors, %d warnings** across %d levels" % (v["generated"], v["errors"], v["warnings"], len(v["levels"])), "",
          "| Level | Kind | Result | Sparks | Tickets | Checkpoints | Route points | Load (ms) | Warnings |", "|---|---|---|---|---|---|---|---|---|"]
    for r in v["levels"]:
        s = r.get("stats", {})
        L.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (r["level"], r["kind"], "OK" if not r["errors"] else "FAIL: " + "; ".join(r["errors"]),
                 s.get("sparks", "-"), s.get("tickets", "-"), s.get("checkpoints", "-"), s.get("route_points", "-"), s.get("load_ms", "-"), "; ".join(r["warnings"]) or "-"))
    L += ["", "Warnings like \"N collectibles have no ground within 14 m below\" are intentional sparks along jump arcs, low-gravity leaps and",
          "updrafts. The tool lists examples so each one can be reviewed.", ""]
if perf:
    L += ["## Performance measurements", "", "Run: `xvfb-run godot --path . res://tests/tools/perf_probe.tscn`", "",
          "- Renderer: %s on **%s** (software rasterizer, %s, %d cores)" % (perf["renderer"], perf["adapter"], perf["cpu"], perf["cores"]),
          "- **Frame rates and frame times here come from CPU software rendering, so they are NOT representative of a real GPU.**",
          "  Draw calls, primitives, node counts, memory, script and physics CPU time, and load times are meaningful. The 60 FPS target on mid-range",
          "  gaming hardware has **not been measured**, because no GPU is available in this environment.", "",
          "| Level | Load (ms) | Build (ms) | Avg frame (ms, SW render) | Script (ms) | Physics (ms) | Nav (ms) | Draw calls | Primitives | Objects | Nodes | Static mem (MB) | Nav polys |",
          "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for r in perf["levels"]:
        L.append("| %s | %s | %s | %s | %s | %s | %s | %d | %d | %d | %d | %s | %d |" % (r["level"], r["load_ms"], r.get("build_ms"), r["frame_ms"], r["process_ms"], r["physics_ms"], r.get("nav_ms", "-"),
                 r["draws"], r["prims"], r["objects"], r["nodes"], r["static_mem_mb"], r["nav_polygons"]))
    L.append("")
L += ["## Manual / visual checks performed", "",
      "- Screenshots of every level, the menus and the characters were rendered in-engine (Forward+, lavapipe) and inspected; see `documentation/screenshots/`.",
      "  Issues found and fixed: the boss-arena spawn cramped the camera; the festival arch blocked the hub spawn camera; Defko's original expression read as grumpy; floor gaps that caused falls in W2-L1, W4-L1 and W4-L3; sparks embedded in geometry; and the squash spring blowing up at low FPS.",
      "- Not performed: a full human playthrough with a controller, real-GPU frame-rate measurement, Windows runtime test (the Windows build was exported but not executed here) and Steam Deck testing.", ""]
open(os.path.join(ROOT, "TEST_REPORT.md"), "w").write("\n".join(L) + "\n")
print("TEST_REPORT.md written")
