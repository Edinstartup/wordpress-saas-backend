extends BossLevel
## World 1 boss: THE GARDENING MACHINE — a round hedge-maze garden. The
## machine charges across the lawn (telegraphed red lane), lobs seed bombs and
## sweeps shockwave rings. After a charge it crashes into a stump and stalls:
## the valve on its back glows — throw acorn bombs (both heroes can carry
## them; Defko's ground slam next to it also works).


func build(k: LevelKit) -> void:
	k.slab(Vector3(0, 0, 0), Vector2(40, 40), 3.0, {"top": Color("7bc950"), "side": Color("8a5a2b")})
	k.platform(Vector3(0, 0.02, 0), Vector3(34, 0.1, 34), {"cylinder": true, "top": Color("5dbb4c"), "side": Color("3e8e41"), "stripes": 0.0})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	# Ring of hedges as the arena wall + stumps the machine crashes into.
	for i: int in 16:
		var a: float = TAU * i / 16.0
		var p := Vector3(cos(a) * 17.5, 0, sin(a) * 17.5)
		k.platform(p + Vector3.UP * 1.2, Vector3(4.4, 2.4, 2.0), {"rot_y": rad_to_deg(-a) + 90.0, "top": Color("3e8e41"), "side": Color("2f6e33"), "stripes": 0.0, "no_ledge": true})
		k.prop("bush_b", p * 1.05, rad_to_deg(a), 1.4)
	for i: int in 6:
		var a: float = TAU * i / 6.0 + 0.3
		k.pillar(Vector3(cos(a) * 14.5, 1.2, sin(a) * 14.5), 1.0, 0.0, {"top": Color("c87533"), "side": Color("8a5a2b")})
	for i: int in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0
		ammo(k, Vector3(cos(a) * 10.0, 0, sin(a) * 10.0), "liftable_crate", Color("c87533"))
	k.heart(Vector3(-12, 0, 0))
	k.heart(Vector3(12, 0, 0))
	k.prop("tree_canopy_large", Vector3(-28, -1, -22), 0, 1.6)
	k.prop("tree_canopy_large", Vector3(26, -1, -24), 90, 1.5)
	k.prop("workshop_building", Vector3(0, -1, -32), 0, 1.6)
	for p: Vector3 in [Vector3(-8, 0, 8), Vector3(9, 0, -7), Vector3(-6, 0, -10), Vector3(7, 0, 9)]:
		k.prop("flower_daisy", p, randf() * 360.0, 1.3)
	k.grass_field(Vector3(0, 0, 0), Vector2(15, 15), 1500)
	k.checkpoint(Vector3(6, 0, 9), 200)
	place_boss(k, Vector3(0, 0, -8), 0.0)
