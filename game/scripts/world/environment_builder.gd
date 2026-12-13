class_name EnvironmentBuilder
extends RefCounted
## Builds the WorldEnvironment (sky, fog, glow, SSAO, tonemapping) and sun
## for a theme. Shared by levels, menus and cinematics.


static func build(parent: Node, theme: Dictionary) -> Dictionary:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = MaterialLibrary.sky_material(theme["sky_top"], theme["sky_horizon"], theme["sky_bottom"], float(theme.get("clouds", 0.4)), float(theme.get("stars", 0.0)))
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme["ambient"]
	env.ambient_light_energy = float(theme["ambient_energy"])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(theme.get("exposure", 1.05))
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = theme["fog_color"]
	env.fog_density = float(theme["fog_density"])
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = SettingsManager.get_bool("graphics", "ssao")
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	environment.environment = env
	var retro := RetroPostEffect.new()
	retro.enabled = SettingsManager.retro_enabled()
	var comp := Compositor.new()
	comp.compositor_effects = [retro]
	environment.compositor = comp
	parent.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = theme["sun_color"]
	sun.light_energy = float(theme["sun_energy"])
	sun.rotation_degrees = theme["sun_angle"]
	sun.shadow_enabled = SettingsManager.shadows_enabled()
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.04
	parent.add_child(sun)
	var cb := func() -> void:
		if is_instance_valid(sun):
			sun.shadow_enabled = SettingsManager.shadows_enabled()
			env.ssao_enabled = SettingsManager.get_bool("graphics", "ssao")
			retro.enabled = SettingsManager.retro_enabled()
	EventBus.settings_applied.connect(cb)
	sun.tree_exiting.connect(func() -> void:
		if EventBus.settings_applied.is_connected(cb):
			EventBus.settings_applied.disconnect(cb))
	return {"environment": environment, "sun": sun, "env": env}
