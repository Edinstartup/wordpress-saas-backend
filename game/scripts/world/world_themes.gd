class_name WorldThemes
extends RefCounted
## Visual + audio identity per world: sky, light, fog, platform palettes,
## decoration sets, ambient particles, music and footstep surface.

const THEMES: Dictionary = {
	&"hub": {
		"sky_top": Color("4f8fe6"), "sky_horizon": Color("bfe3ff"), "sky_bottom": Color("8fb8d8"), "clouds": 0.42,
		"sun_color": Color("fff1d0"), "sun_energy": 1.25, "sun_angle": Vector3(-48, 35, 0),
		"ambient": Color("b8c8e8"), "ambient_energy": 0.55, "fog_color": Color("cfe6ff"), "fog_density": 0.004,
		"top": Color("7bc950"), "side": Color("b9a58f"), "accent": Color("68b543"), "stripes": 0.25,
		"alt_top": Color("d8c7a8"), "alt_side": Color("9c8a74"),
		"music": "hub_festival", "ambience": "amb_town", "surface": "stone",
		"particles": "petals", "water_shallow": Color(0.37, 0.78, 0.9, 0.7), "water_deep": Color(0.12, 0.45, 0.7, 0.9),
		"decor": ["tree_round", "bush_a", "bush_b", "flower_tulip", "street_lamp", "bench", "barrel"],
	},
	&"workshop": {
		"sky_top": Color("5aa0e0"), "sky_horizon": Color("d6f2c8"), "sky_bottom": Color("7fb26b"), "clouds": 0.5,
		"sun_color": Color("ffe7b0"), "sun_energy": 1.3, "sun_angle": Vector3(-55, -30, 0),
		"ambient": Color("b6d9a8"), "ambient_energy": 0.5, "fog_color": Color("cfeec0"), "fog_density": 0.006,
		"top": Color("5dbb4c"), "side": Color("b7793f"), "accent": Color("3e8e41"), "stripes": 0.45,
		"alt_top": Color("c87533"), "alt_side": Color("8a5a2b"),
		"music": "world1_workshop", "ambience": "amb_workshop", "surface": "grass",
		"particles": "fireflies", "water_shallow": Color(0.37, 0.78, 0.9, 0.7), "water_deep": Color(0.12, 0.45, 0.6, 0.9),
		"decor": ["tree_canopy_large", "flower_daisy", "mushroom_cluster", "bush_a", "grass_clump", "gear_small", "pipe_straight", "rock_a"],
	},
	&"candy": {
		"sky_top": Color("e98cc8"), "sky_horizon": Color("ffd2e6"), "sky_bottom": Color("f7b6d4"), "clouds": 0.55,
		"sun_color": Color("fff0e6"), "sun_energy": 1.15, "sun_angle": Vector3(-45, 60, 0), "exposure": 0.86,
		"ambient": Color("d9b8e0"), "ambient_energy": 0.42, "fog_color": Color("f4c6dc"), "fog_density": 0.0035,
		"top": Color("fff4e0"), "side": Color("e8b96a"), "accent": Color("ffb3c8"), "stripes": 0.3,
		"alt_top": Color("a8e6cf"), "alt_side": Color("6b3e26"),
		"music": "world2_candy", "ambience": "amb_candy", "surface": "candy",
		"particles": "sugar", "water_shallow": Color(0.55, 0.3, 0.18, 0.95), "water_deep": Color(0.35, 0.18, 0.1, 1.0),
		"decor": ["lollipop_tree", "candy_cane", "cupcake_house", "cloud_puff", "balloon", "chocolate_bar"],
	},
	&"gravity": {
		"sky_top": Color("1c1840"), "sky_horizon": Color("6a3fa0"), "sky_bottom": Color("2e2a5a"), "clouds": 0.25,
		"sun_color": Color("c9b6ff"), "sun_energy": 0.9, "sun_angle": Vector3(-40, 20, 0), "stars": 1.0,
		"ambient": Color("8c86d8"), "ambient_energy": 0.7, "fog_color": Color("3b2f6e"), "fog_density": 0.01,
		"top": Color("8c86a8"), "side": Color("2e2a5a"), "accent": Color("ff4fd8"), "stripes": 0.6,
		"alt_top": Color("3ef2ff"), "alt_side": Color("4a3f7a"),
		"music": "world3_gravity", "ambience": "amb_city", "surface": "metal",
		"particles": "neon", "water_shallow": Color(0.3, 0.9, 1.0, 0.6), "water_deep": Color(0.2, 0.2, 0.6, 0.9),
		"decor": ["city_block_building", "neon_sign_frame", "gravity_crystal", "street_light_modern", "train_car"],
	},
	&"carnival": {
		"sky_top": Color("1b6ca8"), "sky_horizon": Color("7fe0d6"), "sky_bottom": Color("2ec4b6"), "clouds": 0.4,
		"sun_color": Color("e8fff8"), "sun_energy": 1.1, "sun_angle": Vector3(-60, 10, 0),
		"ambient": Color("9ad8d0"), "ambient_energy": 0.65, "fog_color": Color("6fd0c8"), "fog_density": 0.012,
		"top": Color("f2d6a2"), "side": Color("e63946"), "accent": Color("ff7f6b"), "stripes": 0.5,
		"alt_top": Color("ffffff"), "alt_side": Color("1b6ca8"),
		"music": "world4_carnival", "ambience": "amb_underwater", "surface": "wood",
		"particles": "bubbles", "water_shallow": Color(0.18, 0.77, 0.71, 0.6), "water_deep": Color(0.06, 0.35, 0.6, 0.92),
		"decor": ["coral_a", "coral_b", "carnival_tent", "carousel_horse", "buoy", "seashell", "ticket_booth"],
	},
	&"factory": {
		"sky_top": Color("2a1638"), "sky_horizon": Color("a0522d"), "sky_bottom": Color("3b2350"), "clouds": 0.55,
		"sun_color": Color("ffb070"), "sun_energy": 1.0, "sun_angle": Vector3(-35, -60, 0),
		"ambient": Color("9a7ab8"), "ambient_energy": 0.6, "fog_color": Color("4a2f5c"), "fog_density": 0.012,
		"top": Color("6e6a7c"), "side": Color("3b2350"), "accent": Color("f2c94c"), "stripes": 0.7,
		"alt_top": Color("c9a227"), "alt_side": Color("5a3a78"),
		"music": "world5_factory", "ambience": "amb_factory", "surface": "metal",
		"particles": "embers", "water_shallow": Color(1.0, 0.55, 0.1, 0.9), "water_deep": Color(0.8, 0.25, 0.05, 1.0),
		"decor": ["smokestack", "assembly_arm", "factory_crate_stack", "gear_large", "energy_tube", "warning_sign", "clock_face_broken"],
	},
	&"finale": {
		"sky_top": Color("140a2e"), "sky_horizon": Color("8e6cff"), "sky_bottom": Color("2a1650"), "clouds": 0.35, "stars": 1.0,
		"sun_color": Color("e8e0ff"), "sun_energy": 1.0, "sun_angle": Vector3(-60, 0, 0),
		"ambient": Color("b0a0ff"), "ambient_energy": 0.75, "fog_color": Color("3a2670"), "fog_density": 0.008,
		"top": Color("f4f0ff"), "side": Color("8e6cff"), "accent": Color("3ef2ff"), "stripes": 0.3,
		"alt_top": Color("ffd35c"), "alt_side": Color("5a3a9a"),
		"music": "final_theme", "ambience": "amb_heart", "surface": "stone",
		"particles": "neon", "water_shallow": Color(0.6, 0.5, 1.0, 0.6), "water_deep": Color(0.3, 0.2, 0.7, 0.9),
		"decor": ["gravity_crystal", "gear_large", "lollipop_tree", "coral_a", "tree_round"],
	},
}


static func get_theme(id: StringName) -> Dictionary:
	return THEMES.get(id, THEMES[&"hub"])
