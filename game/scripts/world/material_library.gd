class_name MaterialLibrary
extends RefCounted
## Shared, cached materials so the whole game reuses a small set of shaders
## (material reuse keeps draw-call state changes and memory low).

const SH_WORLD: String = "res://assets/shaders/toon_world.gdshader"
const SH_FOLIAGE: String = "res://assets/shaders/foliage.gdshader"
const SH_WATER: String = "res://assets/shaders/water.gdshader"
const SH_COLLECT: String = "res://assets/shaders/collectible.gdshader"
const SH_ENERGY: String = "res://assets/shaders/energy.gdshader"
const SH_SKY: String = "res://assets/shaders/sky.gdshader"
const SH_OUTLINE: String = "res://assets/shaders/outline.gdshader"

static var _toon: Dictionary = {}
static var _world: Dictionary = {}
static var _converted: Dictionary = {}
static var _shaders: Dictionary = {}
static var _blob: Texture2D = null
static var _outline: ShaderMaterial = null


static func shader(path: String) -> Shader:
	if not _shaders.has(path):
		_shaders[path] = load(path)
	return _shaders[path]


static func toon(color: Color, emissive: float = 0.0, rim: float = 0.3) -> StandardMaterial3D:
	var key: String = "%s_%.2f_%.2f" % [color.to_html(), emissive, rim]
	if _toon.has(key):
		return _toon[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.75
	m.rim_enabled = rim > 0.0
	m.rim = rim
	m.rim_tint = 0.6
	if color.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emissive
	_toon[key] = m
	return m


## Platform/terrain material with separate top and side colours.
static func world(top: Color, side: Color, accent: Color = Color(0, 0, 0, 0), stripes: float = 0.0) -> ShaderMaterial:
	var key: String = "%s_%s_%s_%.2f" % [top.to_html(), side.to_html(), accent.to_html(), stripes]
	if _world.has(key):
		return _world[key]
	var m := ShaderMaterial.new()
	m.shader = shader(SH_WORLD)
	m.set_shader_parameter("top_color", top)
	m.set_shader_parameter("side_color", side)
	m.set_shader_parameter("accent_color", accent if accent.a > 0.0 else top.darkened(0.15))
	m.set_shader_parameter("stripe_strength", stripes)
	_world[key] = m
	return m


static func foliage(base: Color, tip: Color, sway: float = 0.08, height_ref: float = 1.5) -> ShaderMaterial:
	var key: String = "fol_%s_%s_%.2f_%.2f" % [base.to_html(), tip.to_html(), sway, height_ref]
	if _world.has(key):
		return _world[key]
	var m := ShaderMaterial.new()
	m.shader = shader(SH_FOLIAGE)
	m.set_shader_parameter("albedo", base)
	m.set_shader_parameter("tip_color", tip)
	m.set_shader_parameter("sway_strength", sway)
	m.set_shader_parameter("height_ref", height_ref)
	_world[key] = m
	return m


static func water(shallow: Color, deep: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(SH_WATER)
	m.set_shader_parameter("shallow_color", shallow)
	m.set_shader_parameter("deep_color", deep)
	return m


static func collectible(color: Color, glow: Color, strength: float = 1.4) -> ShaderMaterial:
	var key: String = "col_%s_%s_%.2f" % [color.to_html(), glow.to_html(), strength]
	if _world.has(key):
		return _world[key]
	var m := ShaderMaterial.new()
	m.shader = shader(SH_COLLECT)
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_strength", strength)
	_world[key] = m
	return m


static func energy(a: Color, b: Color, speed: float = 1.0, alpha: float = 0.8) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(SH_ENERGY)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("alpha", alpha)
	return m


static func sky_material(top: Color, horizon: Color, bottom: Color, clouds: float = 0.45, stars: float = 0.0, cloud_tint: Color = Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(SH_SKY)
	m.set_shader_parameter("top_color", top)
	m.set_shader_parameter("horizon_color", horizon)
	m.set_shader_parameter("bottom_color", bottom)
	m.set_shader_parameter("cloud_coverage", clouds)
	m.set_shader_parameter("stars", stars)
	m.set_shader_parameter("cloud_color", cloud_tint)
	m.set_shader_parameter("cloud_shade", cloud_tint.darkened(0.15).lerp(top, 0.2))
	return m


static func outline() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = shader(SH_OUTLINE)
	return _outline


## Converts every material of an imported model to the game's toon look,
## honouring the naming convention (_emit, _glass, _metal) from ART_STYLE.md.
static func toonify(root: Node, outline_thickness: float = 0.0) -> void:
	var lowpoly: bool = SettingsManager.retro_enabled()
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		if lowpoly and mi.mesh is ArrayMesh:
			mi.mesh = low_poly(mi.mesh as ArrayMesh)
		for s: int in mi.mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(s)
			if src == null:
				src = mi.mesh.surface_get_material(s)
			if not src is StandardMaterial3D:
				continue
			mi.set_surface_override_material(s, _convert(src as StandardMaterial3D, outline_thickness))


static var _low: Dictionary = {}

## PS1-style low-poly version of a mesh: simplified to ~40% of its triangles
## (small meshes are kept) and flat-shaded so every facet reads. Cached per mesh.
## Skin weights survive; meshes with blend shapes are left untouched.
static func low_poly(src: ArrayMesh) -> ArrayMesh:
	var key: int = src.get_instance_id()
	if _low.has(key):
		return _low[key]
	if src.get_blend_shape_count() > 0:
		_low[key] = src
		return src
	var out := ArrayMesh.new()
	for s: int in src.get_surface_count():
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), src.surface_get_arrays(s))
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
			continue
		var st := SurfaceTool.new()
		st.create_from(src, s)
		st.index()
		var arrays: Array = st.commit_to_arrays()
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if idx.size() > 360:
			var target: int = maxi(120, int(idx.size() * 0.4) / 3 * 3)
			var simplified: PackedInt32Array = st.generate_lod(25.0, target)
			if simplified.size() >= 36:
				arrays[Mesh.ARRAY_INDEX] = simplified
		var st2 := SurfaceTool.new()
		st2.create_from_arrays(arrays)
		st2.deindex()
		st2.generate_normals()
		var final_arrays: Array = st2.commit_to_arrays()
		final_arrays[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, final_arrays)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
		out.surface_set_name(out.get_surface_count() - 1, src.surface_get_name(s))
	_low[key] = out
	return out


static func _convert(src: StandardMaterial3D, outline_thickness: float) -> StandardMaterial3D:
	var key: String = "%d_%.3f" % [src.get_instance_id(), outline_thickness]
	if _converted.has(key):
		return _converted[key]
	var m := src.duplicate() as StandardMaterial3D
	var nm: String = src.resource_name.to_lower()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = maxf(m.roughness, 0.55)
	m.metallic = 0.0
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.6
	if nm.ends_with("_emit") or nm.contains("_emit"):
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 1.6
	if nm.contains("_metal"):
		m.metallic = 0.35
		m.roughness = 0.4
	if nm.contains("_glass"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = minf(m.albedo_color.a, 0.65)
	if outline_thickness > 0.0 and not nm.contains("_glass") and not nm.contains("eye"):
		var o := ShaderMaterial.new()
		o.shader = shader(SH_OUTLINE)
		o.set_shader_parameter("thickness", outline_thickness)
		m.next_pass = o
	_converted[key] = m
	return m


static func blob_shadow_texture() -> Texture2D:
	if _blob != null:
		return _blob
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.85))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_blob = t
	return t
