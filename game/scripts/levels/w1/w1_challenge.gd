extends LevelBase
## World 1 challenge: WALL DANCE — Ćaki-focused wall-jump gauntlet over the
## abyss with grapple rests. Unlocked with 3 golden tickets.


func build(k: LevelKit) -> void:
	k.slab(Vector3(0, 0, 0), Vector2(10, 10), 3.0)
	k.spawn(Vector3(0, 0, 3), Vector3(0, 0, -1))
	k.talk(Vector3(0, 0, 3), Vector3(6, 3, 6), &"challenge_intro")
	k.hint(Vector3(0, 0, -2), Vector3(8, 3, 3), "HINT_WALLJUMP", 5.0)
	var y: float = 0.0
	var z: float = -8.0
	for i: int in 5:
		# Shaft: two facing wall-jump walls, landing at the top.
		k.wall_jump_wall(Vector3(-1.6, y + 3.5, z), Vector3(0.6, 7, 3))
		k.wall_jump_wall(Vector3(1.6, y + 3.5, z), Vector3(0.6, 7, 3))
		k.sparks_column(Vector3(0, y + 1.0, z), 4.5, 4)
		y += 5.0
		z -= 5.0
		k.slab(Vector3(0, y, z), Vector2(4, 3), 1.0, {"alt": true})
		if i == 2:
			k.checkpoint(Vector3(0, y, z), 180)
		z -= 3.0
		if i % 2 == 1:
			k.anchor(Vector3(0, y + 4.0, z - 2.0))
	k.slab(Vector3(0, y, z - 3.0), Vector2(8, 6), 1.0)
	k.exit_portal(Vector3(0, y, z - 4.0), 0, false, &"caki")
	k.heart(Vector3(2, y, z - 2.0))
	k.prop("tree_canopy_large", Vector3(-14, -6, -20), 0, 2.0)
	k.prop("cliff_chunk", Vector3(12, -10, -30), 0, 3.0)
