extends BossLevel
## World 3 boss: THE GRAVITY INSPECTOR — patrols a floating plaza stamping
## "violations". Stamp stomps, bolt lobs and gravity sweeps. When he steps
## into a blue ring, slam the ground beside him with Defko to knock his rings
## off, then attack, throw or charge while he is stunned.


func build(k: LevelKit) -> void:
	var road := Color("8c86a8")
	var night := Color("2e2a5a")
	k.slab(Vector3(0, 0, 0), Vector2(32, 32), 4.0, {"top": road, "side": night})
	for i: int in 8:
		var a: float = TAU * i / 8.0
		k.prop("street_light_modern", Vector3(cos(a) * 15.0, 0, sin(a) * 15.0), rad_to_deg(-a))
	for i: int in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0
		ammo(k, Vector3(cos(a) * 10.0, 0, sin(a) * 10.0), "factory_crate_stack", Color("3ef2ff"))
	for p: Vector3 in [Vector3(-26, 8, -16), Vector3(26, 14, -18), Vector3(0, 20, -30)]:
		k.prop("city_block_building", p, randf() * 360.0, 2.0).rotation_degrees.z = 180
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.checkpoint(Vector3(6, 0, 9), 200)
	k.heart(Vector3(-11, 0, 4))
	k.heart(Vector3(11, 0, 4))
	place_boss(k, Vector3(0, 0, -7), 0.0)
