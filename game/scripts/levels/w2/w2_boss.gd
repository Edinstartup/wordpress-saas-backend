extends BossLevel
## World 2 boss: CHEF BONBON — a dramatic pastry chef in his floating kitchen.
## Rolling-pin stomps (telegraphed circles), sprinkle rain and dough lobs.
## After each combo he gets dizzy: throw an ingredient at the cherry on his
## hat (auto-aim), or charge him with Defko.


func build(k: LevelKit) -> void:
	var cream := Color("fff4e0")
	k.slab(Vector3(0, 0, 0), Vector2(34, 34), 3.0, {"top": Color("ffd6e8"), "side": Color("e8b96a")})
	# Checkerboard kitchen floor tiles.
	for x: int in 6:
		for z: int in 6:
			if (x + z) % 2 == 0:
				k.platform(Vector3(-12.5 + x * 5.0, 0.03, -12.5 + z * 5.0), Vector3(5, 0.06, 5), {"top": cream, "side": cream, "stripes": 0.0, "radius": 0.02})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	for i: int in 12:
		var a: float = TAU * i / 12.0
		k.prop("candy_cane", Vector3(cos(a) * 16.5, 0, sin(a) * 16.5), rad_to_deg(a), 1.8)
	for i: int in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0
		ammo(k, Vector3(cos(a) * 9.5, 0, sin(a) * 9.5), "barrel", Color("ffb3c8"))
	k.prop("cupcake_house", Vector3(-24, -1, -14), 40, 1.4)
	k.prop("cupcake_house", Vector3(24, -1, -12), -40, 1.3)
	k.prop("chocolate_bar", Vector3(0, -1, -24), 0, 3.0)
	k.heart(Vector3(-11, 0, 6))
	k.heart(Vector3(11, 0, 6))
	k.checkpoint(Vector3(6, 0, 9), 200)
	place_boss(k, Vector3(0, 0, -7), 0.0)
