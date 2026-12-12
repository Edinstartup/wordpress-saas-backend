extends LevelBase
## World 3 challenge: NEON HOPS — precision jumps across small neon panels
## with low-gravity pockets. Unlocked with 9 golden tickets.


func build(k: LevelKit) -> void:
	var night := Color("2e2a5a")
	k.slab(Vector3(0, 0, 0), Vector2(8, 8), 4.0, {"top": Color("8c86a8"), "side": night})
	k.spawn(Vector3(0, 0, 2), Vector3(0, 0, -1))
	k.talk(Vector3(0, 0, 2), Vector3(6, 3, 6), &"challenge_intro")
	var cols: Array[Color] = [Color("ff4fd8"), Color("3ef2ff"), Color("c6ff4a"), Color("ffc94a")]
	var p := Vector3(0, 0, -7)
	for i: int in 14:
		k.slab(p, Vector2(1.8, 1.8), 0.6, {"top": cols[i % 4], "side": night})
		k.spark(p)
		if i == 7:
			k.slab(p, Vector2(3, 3), 0.6, {"top": cols[0], "side": night})
			k.checkpoint(p, 180)
		if i % 5 == 4:
			k.force_zone(p + Vector3(0, -1, -4), Vector3(3, 8, 6), Vector3.ZERO, 0.3)
			p += Vector3(0, 1.5, -7.5)
		else:
			p += Vector3([-2.5, 2.5, 0.0][i % 3], 0.8, -4.2)
	k.slab(p, Vector2(6, 6), 1.0, {"top": Color("8c86a8"), "side": night})
	k.exit_portal(p + Vector3(0, 0, -1), 0, false, &"caki")
