// Stylized water: gentle waves, depth tint, foam where geometry meets the surface.
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled, depth_draw_always;

uniform vec4 shallow_color : source_color = vec4(0.37, 0.78, 0.90, 0.75);
uniform vec4 deep_color : source_color = vec4(0.11, 0.42, 0.66, 0.92);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wave_height = 0.06;
uniform float wave_speed = 1.2;
uniform float foam_distance = 0.6;
uniform float depth_fade = 3.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.8 + TIME * wave_speed) * wave_height + cos(wp.z * 0.6 + TIME * wave_speed * 0.8) * wave_height;
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 upos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -upos.z / upos.w;
	float surf_z = -VERTEX.z;
	float thickness = max(scene_z - surf_z, 0.0);
	float d = clamp(thickness / depth_fade, 0.0, 1.0);
	vec4 col = mix(shallow_color, deep_color, d);
	float ripple = sin(wp.x * 3.0 + TIME * 2.0) * sin(wp.z * 2.6 - TIME * 1.7);
	float foam = 1.0 - smoothstep(0.0, foam_distance + ripple * 0.1, thickness);
	foam = step(0.45, foam + ripple * 0.15) * foam;
	vec3 c = mix(col.rgb, foam_color.rgb, foam);
	ALBEDO = c;
	ALPHA = mix(col.a, 1.0, foam);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	RIM = 0.4;
	RIM_TINT = 0.2;
}
