extends BossLevel
## World 4 boss: CAPTAIN CAROUSEL — a theatrical ringmaster atop a spinning
## carousel in a flooded arena. Cane sweeps (jump the rings), horse lobs and
## confetti rain. To stop the carousel, stand on BOTH brake plates (send your
## partner to one with the companion command); then hit the wind-up key.


func build(k: LevelKit) -> void:
	var sand := Color("f2d6a2")
	k.slab(Vector3(0, 0, 0), Vector2(32, 32), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.checkpoint(Vector3(6, 0, 9), 200)
	for i: int in 10:
		var a: float = TAU * i / 10.0
		k.prop("buoy", Vector3(cos(a) * 15.5, 0, sin(a) * 15.5), 0, 1.4)
	var pa: PressurePlate = k.plate(Vector3(-9, 0, 4), 1.0)
	var pb: PressurePlate = k.plate(Vector3(9, 0, 4), 1.0)
	for i: int in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0
		ammo(k, Vector3(cos(a) * 11.0, 0, sin(a) * 11.0), "barrel", Color("e63946"))
	k.heart(Vector3(0, 0, 12))
	k.prop("carnival_tent", Vector3(-24, -1, -16), 60, 1.8)
	k.prop("carnival_tent", Vector3(24, -1, -14), -60, 1.8)
	k.slab(Vector3(0, -3.0, -40), Vector2(80, 30), 1.0, {"top": sand, "side": Color("1b6ca8")})
	k.water(Vector3(0, -3.0, -40), Vector3(80, 2.6, 30))
	var b: Boss = place_boss(k, Vector3(0, 0, -6), 0.0)
	b.plates = [pa, pb] as Array[PressurePlate]
	k.hint(Vector3(0, 0, 7), Vector3(10, 3, 4), "HINT_HOLD_PLATE", 6.0)
