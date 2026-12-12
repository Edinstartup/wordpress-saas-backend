extends LevelBase
## World 2 challenge: SUGAR SPRINT — air-dash and bounce across shrinking
## cloud islands. Unlocked with 6 golden tickets.


func build(k: LevelKit) -> void:
	k.slab(Vector3(0, 0, 0), Vector2(8, 8), 2.0, {"top": Color("ffffff"), "side": Color("ffd6e8")})
	k.spawn(Vector3(0, 0, 2), Vector3(0, 0, -1))
	k.talk(Vector3(0, 0, 2), Vector3(6, 3, 6), &"challenge_intro")
	var p := Vector3(0, 0, -9)
	var colors: Array[Color] = [Color("ffb3c8"), Color("a8e6cf"), Color("c9b6f2"), Color("fff4e0")]
	for i: int in 10:
		var size: float = 3.0 - i * 0.12
		k.slab(p, Vector2(size, size), 1.0, {"top": colors[i % 4], "side": Color("ffffff")})
		k.spark(p)
		if i == 4:
			k.checkpoint(p, 180)
		if i % 3 == 2:
			k.bounce(p + Vector3(0.6, 0, 0), 14.0, 0.6)
			p += Vector3(-3.0, 4.5, -6.0)
		else:
			p += Vector3(2.0 if i % 2 == 0 else -2.0, 0.4, -7.0)
	k.slab(p, Vector2(6, 6), 1.0, {"top": Color("ffffff"), "side": Color("ffd6e8")})
	k.exit_portal(p + Vector3(0, 0, -1), 0, false, &"caki")
	k.prop("cloud_puff", Vector3(-12, -8, -30), 0, 5.0)
	k.prop("cloud_puff", Vector3(14, -6, -50), 0, 5.0)
