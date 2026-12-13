extends BossLevel
## World 5 boss: THE FACTORY SUPERVISOR — directs the production floor with
## crane claws. Claw stomps, conveyor charges and bolt rain. Defko slams the
## orange OVERLOAD plate; the monitor face opens — throw a crate into it.


func build(k: LevelKit) -> void:
	var steel := Color("6e6a7c")
	var purple := Color("3b2350")
	k.slab(Vector3(0, 0, 0), Vector2(32, 32), 4.0, {"top": steel, "side": purple})
	for i: int in 8:
		var a: float = TAU * i / 8.0
		k.prop("smokestack", Vector3(cos(a) * 17.0, 0, sin(a) * 17.0), 0, 1.0)
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.checkpoint(Vector3(6, 0, 9), 200)
	var overload: PressurePlate = k.slam_plate(Vector3(0, 0, 3))
	for i: int in 4:
		var a: float = TAU * i / 4.0 + PI / 4.0
		ammo(k, Vector3(cos(a) * 10.5, 0, sin(a) * 10.5), "factory_crate_stack", Color("ff8c1a"))
	k.heart(Vector3(-12, 0, 6))
	k.heart(Vector3(12, 0, 6))
	k.prop("assembly_arm", Vector3(-14, 0, -12), 45, 1.6)
	k.prop("assembly_arm", Vector3(14, 0, -12), -45, 1.6)
	var b: Boss = place_boss(k, Vector3(0, 0, -7), 0.0)
	b.slam_plate = overload
