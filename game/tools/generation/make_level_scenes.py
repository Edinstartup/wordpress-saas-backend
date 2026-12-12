"""Writes the tiny .tscn wrappers for every level script (one scene per level)."""
import os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# id: (folder, script, theme, kill_y, intro, extra)
L = {
 "w1_l1": ("workshop", "w1/w1_l1.gd", "workshop", -12, "w1_intro", {}),
 "w1_l2": ("workshop", "w1/w1_l2.gd", "workshop", -10, "w1_l2_intro", {}),
 "w1_l3": ("workshop", "w1/w1_l3.gd", "workshop", -10, "w1_l3_intro", {}),
 "w1_boss": ("workshop", "w1/w1_boss.gd", "workshop", -10, "w1_boss_intro", {"boss_id": "&\"gardening_machine\"", "outro_conversation": "&\"w1_boss_outro\"", "arena_radius": "15.0"}),
 "w1_challenge": ("workshop", "w1/w1_challenge.gd", "workshop", -14, "", {}),
 "w2_l1": ("candy", "w2/w2_l1.gd", "candy", -14, "w2_intro", {}),
 "w2_l2": ("candy", "w2/w2_l2.gd", "candy", -12, "w2_l2_intro", {}),
 "w2_l3": ("candy", "w2/w2_l3.gd", "candy", -14, "w2_l3_intro", {}),
 "w2_boss": ("candy", "w2/w2_boss.gd", "candy", -10, "w2_boss_intro", {"boss_id": "&\"chef_bonbon\"", "outro_conversation": "&\"w2_boss_outro\"", "arena_radius": "14.0"}),
 "w2_challenge": ("candy", "w2/w2_challenge.gd", "candy", -14, "", {}),
 "w3_l1": ("gravity", "w3/w3_l1.gd", "gravity", -16, "w3_intro", {}),
 "w3_l2": ("gravity", "w3/w3_l2.gd", "gravity", -16, "w3_l2_intro", {}),
 "w3_l3": ("gravity", "w3/w3_l3.gd", "gravity", -14, "w3_l3_intro", {}),
 "w3_boss": ("gravity", "w3/w3_boss.gd", "gravity", -10, "w3_boss_intro", {"boss_id": "&\"gravity_inspector\"", "outro_conversation": "&\"w3_boss_outro\"", "arena_radius": "14.0"}),
 "w3_challenge": ("gravity", "w3/w3_challenge.gd", "gravity", -16, "", {}),
 "w4_l1": ("carnival", "w4/w4_l1.gd", "carnival", -16, "w4_intro", {}),
 "w4_l2": ("carnival", "w4/w4_l2.gd", "carnival", -14, "w4_l2_intro", {}),
 "w4_l3": ("carnival", "w4/w4_l3.gd", "carnival", -18, "w4_l3_intro", {}),
 "w4_boss": ("carnival", "w4/w4_boss.gd", "carnival", -10, "w4_boss_intro", {"boss_id": "&\"captain_carousel\"", "outro_conversation": "&\"w4_boss_outro\"", "arena_radius": "14.0"}),
 "w4_challenge": ("carnival", "w4/w4_challenge.gd", "carnival", -18, "", {}),
 "w5_l1": ("factory", "w5/w5_l1.gd", "factory", -12, "w5_intro", {}),
 "w5_l2": ("factory", "w5/w5_l2.gd", "factory", -12, "w5_l2_intro", {}),
 "w5_l3": ("factory", "w5/w5_l3.gd", "factory", -14, "w5_l3_intro", {}),
 "w5_boss": ("factory", "w5/w5_boss.gd", "factory", -10, "w5_boss_intro", {"boss_id": "&\"factory_supervisor\"", "outro_conversation": "&\"w5_boss_outro\"", "arena_radius": "14.0"}),
 "w5_challenge": ("factory", "w5/w5_challenge.gd", "factory", -14, "", {}),
 "finale": ("finale", "finale/finale.gd", "finale", -16, "", {}),
}
for lid, (folder, script, theme, kill, intro, extra) in L.items():
    path = os.path.join(ROOT, "scenes", "worlds", folder, lid + ".tscn")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    lines = ["[gd_scene format=3]", "", '[ext_resource type="Script" path="res://scripts/levels/%s" id="1"]' % script, "",
             '[node name="%s" type="Node3D"]' % lid.upper(), 'script = ExtResource("1")', 'level_id = &"%s"' % lid,
             'theme_id = &"%s"' % theme, "kill_y = %.1f" % kill]
    if intro:
        lines.append('intro_conversation = &"%s"' % intro)
    for k, v in extra.items():
        lines.append("%s = %s" % (k, v))
    if os.path.exists(os.path.join(ROOT, "scripts", "levels", script)):
        open(path, "w").write("\n".join(lines) + "\n")
        print("scene", lid)
