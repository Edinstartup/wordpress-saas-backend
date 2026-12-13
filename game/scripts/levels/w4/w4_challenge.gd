extends LevelBase
## World 4 challenge: DIVING RING — an underwater course through rings of
## coral with only air pockets to breathe. Unlocked with 12 golden tickets.


func build(k: LevelKit) -> void:
	var sand := Color("f2d6a2")
	var deep := Color("1b6ca8")
	k.slab(Vector3(0, 0, 4), Vector2(10, 8), 3.0, {"top": sand, "side": deep, "surface": "wood"})
	k.spawn(Vector3(0, 0, 6), Vector3(0, 0, -1))
	k.talk(Vector3(0, 0, 6), Vector3(6, 3, 6), &"challenge_intro")
	k.slab(Vector3(0, -12.0, -30), Vector2(24, 64), 1.0, {"top": sand, "side": deep})
	k.water(Vector3(0, -12.0, -30), Vector3(24, 11.8, 64))
	var p := Vector3(0, -4.0, -6)
	for i: int in 9:
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 1.4
		t.outer_radius = 1.8
		ring.mesh = t
		ring.material_override = MaterialLibrary.toon(Color("ff7f6b") if i % 2 == 0 else Color("2ec4b6"), 0.6)
		ring.position = p
		ring.rotation_degrees.x = 90
		k.decor_root.add_child(ring)
		k.spark(p - Vector3(0, 0.6, 0))
		if i % 2 == 1:
			k.air_pocket(p + Vector3(2.5, 0, 0), 1.1)
		p += Vector3([-3.0, 3.0, 0.0][i % 3], [-1.5, 1.0, 0.5][i % 3], -6.0)
	k.slab(Vector3(0, 0, -60), Vector2(10, 8), 12.0, {"top": sand, "side": deep, "surface": "wood"})
	k.slab(Vector3(0, -1.5, -55.5), Vector2(6, 2), 1.0, {"top": sand, "side": deep})
	k.exit_portal(Vector3(0, 0, -61), 0, false, &"swim")
	for i: int in 8:
		k.prop(["coral_a", "coral_b", "seashell"][i % 3], Vector3(randf_range(-10, 10), -12, -6 - i * 7), randf() * 360.0, 1.5)
