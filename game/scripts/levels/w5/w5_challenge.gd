extends LevelBase
## World 5 challenge: GEAR MARATHON — a long run over spinning cogs,
## crushers and belts. Unlocked with 15 golden tickets.


func build(k: LevelKit) -> void:
	var steel := Color("6e6a7c")
	var purple := Color("3b2350")
	k.slab(Vector3(0, 0, 0), Vector2(8, 8), 4.0, {"top": steel, "side": purple})
	k.spawn(Vector3(0, 0, 2), Vector3(0, 0, -1))
	k.talk(Vector3(0, 0, 2), Vector3(6, 3, 6), &"challenge_intro")
	var z: float = -8.0
	for i: int in 6:
		k.rotating(Vector3(0, 0.0 + i * 0.4, z), Vector3(5, 0.5, 5), 40.0 * (1 if i % 2 == 0 else -1), {"disc": true, "top": Color("c9a227"), "side": purple})
		k.spark(Vector3(0, 0.25 + i * 0.4, z))
		z -= 5.5
		if i == 2:
			k.slab(Vector3(0, 1.0, z), Vector2(4, 4), 4.0, {"top": steel, "side": purple})
			k.checkpoint(Vector3(0, 1.0, z), 180)
			z -= 5.0
	k.slab(Vector3(0, 2.4, z), Vector2(6, 14), 4.0, {"top": steel, "side": purple})
	for i: int in 3:
		k.crusher(Vector3(0, 3.0, z + 4 - i * 4), Vector3(3, 1.0, 2.4), 3.0, 2.4, i * 0.8)
	z -= 9.0
	k.slab(Vector3(0, 2.4, z), Vector2(8, 6), 4.0, {"top": steel, "side": purple})
	k.exit_portal(Vector3(0, 2.4, z - 1), 0, false, &"caki")
