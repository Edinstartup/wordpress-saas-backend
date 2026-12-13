@tool
class_name RetroPostEffect
extends CompositorEffect
## Retro "PS1 cartoon" post-process, run on the low-resolution internal image
## (the viewport upscales it with nearest filtering, so every pixel is chunky):
##  * ink outlines on every object: silhouettes from depth jumps, creases from
##    depth curvature, drawn as a darkened version of the surface colour;
##  * 15-bit colour (32 levels per channel) with a 4x4 ordered (Bayer) dither.

@export var outline_strength: float = 0.92
@export var silhouette_threshold: float = 0.045
@export var crease_threshold: float = 0.03
@export var color_levels: float = 255.0
@export var dither_amount: float = 0.0

var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID
var _sampler: RID

const GLSL: String = """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D color_image;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(rgba16f, set = 0, binding = 2) uniform image2D src_image;
layout(push_constant, std430) uniform Params {
	mat4 inv_proj;
	vec2 size;
	float outline_strength;
	float sil_th;
	float crease_th;
	float levels;
	float dither;
	float mode;  // 0: copy colour into src_image, 1: ink + dither from src_image
} p;

float lin(ivec2 c) {
	c = clamp(c, ivec2(0), ivec2(p.size) - 1);
	float d = texelFetch(depth_tex, c, 0).r;
	vec2 uv = (vec2(c) + 0.5) / p.size;
	vec4 v = p.inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

const float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	if (px.x >= int(p.size.x) || px.y >= int(p.size.y)) return;
	if (p.mode < 0.5) {
		imageStore(src_image, px, imageLoad(color_image, px));
		return;
	}
	vec4 col = imageLoad(src_image, px);
	// Line thickness follows the screen resolution (about 2 px per 1080 lines, both sides).
	int K = max(1, int(round(p.size.y / 450.0)));
	float c = lin(px);
	float l = lin(px + ivec2(-K, 0));
	float r = lin(px + ivec2(K, 0));
	float u = lin(px + ivec2(0, -K));
	float d = lin(px + ivec2(0, K));
	float edge = 0.0;
	if (c < 2000.0) {
		// Silhouette: a neighbour is clearly further away (the outline sits on the near side).
		float far_jump = max(max(l, r), max(u, d)) - c;
		float T = p.sil_th * c + 0.06;
		// One-pixel-thin features (grass blades, wires) stay un-inked to avoid noise.
		float thin = max(step(T, l - c) * step(T, r - c), step(T, u - c) * step(T, d - c));
		edge = max(edge, step(T, far_jump) * (1.0 - thin));
		// Outer half of the line: a neighbour is nearer and that object is at least 2 px wide.
		float outer = 0.0;
		outer = max(outer, step(T, c - l) * step(T, c - lin(px + ivec2(-2 * K, 0))));
		outer = max(outer, step(T, c - r) * step(T, c - lin(px + ivec2(2 * K, 0))));
		outer = max(outer, step(T, c - u) * step(T, c - lin(px + ivec2(0, -2 * K))));
		outer = max(outer, step(T, c - d) * step(T, c - lin(px + ivec2(0, 2 * K))));
		edge = max(edge, outer);
		// Colour edge against something behind (character sides standing on the ground).
		vec3 gc = sqrt(max(col.rgb, vec3(0.0)));
		float Tc = 0.006 * c + 0.02;
		float cdiff = 0.0;
		ivec2 offs[4] = ivec2[](ivec2(-K, 0), ivec2(K, 0), ivec2(0, -K), ivec2(0, K));
		float dn[4] = float[](l, r, u, d);
		for (int k = 0; k < 4; k++) {
			ivec2 q = clamp(px + offs[k], ivec2(0), ivec2(p.size) - 1);
			vec3 gn = sqrt(max(imageLoad(src_image, q).rgb, vec3(0.0)));
			cdiff = max(cdiff, length(gn - gc) * step(Tc, dn[k] - c));
		}
		edge = max(edge, step(0.2, cdiff));
		// Crease: second derivative of depth (an edge between two faces).
		float k = max(abs(l + r - 2.0 * c), abs(u + d - 2.0 * c));
		edge = max(edge, step(p.crease_th * c + 0.09, k) * step(far_jump, p.sil_th * c + 0.06) * 0.85);
	}
	vec3 rgb = col.rgb;
	vec3 ink = rgb * 0.07 + vec3(0.006, 0.004, 0.012);
	rgb = mix(rgb, ink, edge * p.outline_strength);
	// 15-bit colour with ordered dither, quantised in a gamma-ish space.
	vec3 g = sqrt(max(rgb, vec3(0.0)));
	float th = (bayer[(px.y & 3) * 4 + (px.x & 3)] + 0.5) / 16.0 - 0.5;
	g = floor(g * p.levels + 0.5 + th * p.dither) / p.levels;
	rgb = g * g;
	imageStore(color_image, px, vec4(rgb, col.a));
}
"""


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_rd = RenderingServer.get_rendering_device()
	if _rd != null:
		RenderingServer.call_on_render_thread(_setup)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd != null:
		if _shader.is_valid():
			_rd.free_rid(_shader)  # also frees the pipeline
		if _sampler.is_valid():
			_rd.free_rid(_sampler)


func _setup() -> void:
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = GLSL
	var spirv: RDShaderSPIRV = _rd.shader_compile_spirv_from_source(src)
	if spirv.compile_error_compute != "":
		push_error("RetroPostEffect: " + spirv.compile_error_compute)
		return
	_shader = _rd.shader_create_from_spirv(spirv)
	if not _shader.is_valid():
		return
	_pipeline = _rd.compute_pipeline_create(_shader)
	var ss := RDSamplerState.new()
	ss.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	ss.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	_sampler = _rd.sampler_create(ss)


func _render_callback(type: int, render_data: RenderData) -> void:
	if _rd == null or type != EFFECT_CALLBACK_TYPE_POST_TRANSPARENT or not _pipeline.is_valid():
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene_data: RenderSceneData = render_data.get_render_scene_data()
	if buffers == null or scene_data == null:
		return
	var size: Vector2i = buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	var groups := Vector3i((size.x - 1) / 8 + 1, (size.y - 1) / 8 + 1, 1)
	for view: int in buffers.get_view_count():
		var color: RID = buffers.get_color_layer(view)
		var depth: RID = buffers.get_depth_layer(view)
		var inv: Projection = scene_data.get_view_projection(view).inverse()
		var pc := PackedFloat32Array()
		for col_i: int in 4:
			var v: Vector4 = inv[col_i]
			pc.append_array([v.x, v.y, v.z, v.w])
		pc.append_array([float(size.x), float(size.y), outline_strength, silhouette_threshold, crease_threshold, color_levels, dither_amount, 0.0])
		if not buffers.has_texture(&"retro", &"src"):
			buffers.create_texture(&"retro", &"src", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
				RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT,
				RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
		var src_tex: RID = buffers.get_texture(&"retro", &"src")
		var u_color := RDUniform.new()
		u_color.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u_color.binding = 0
		u_color.add_id(color)
		var u_depth := RDUniform.new()
		u_depth.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u_depth.binding = 1
		u_depth.add_id(_sampler)
		u_depth.add_id(depth)
		var u_src := RDUniform.new()
		u_src.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u_src.binding = 2
		u_src.add_id(src_tex)
		var uset: RID = UniformSetCacheRD.get_cache(_shader, 0, [u_color, u_depth, u_src])
		var list: int = _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(list, _pipeline)
		_rd.compute_list_bind_uniform_set(list, uset, 0)
		for mode: int in 2:
			pc[pc.size() - 1] = float(mode)
			var bytes: PackedByteArray = pc.to_byte_array()
			_rd.compute_list_set_push_constant(list, bytes, bytes.size())
			_rd.compute_list_dispatch(list, groups.x, groups.y, groups.z)
			if mode == 0:
				_rd.compute_list_add_barrier(list)
		_rd.compute_list_end()
