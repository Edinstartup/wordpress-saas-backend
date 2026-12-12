// Wind-animated foliage (leaves, grass, flowers) with toon lighting.
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

uniform vec4 albedo : source_color = vec4(0.36, 0.73, 0.30, 1.0);
uniform vec4 tip_color : source_color = vec4(0.62, 0.86, 0.38, 1.0);
uniform float sway_strength = 0.08;
uniform float sway_speed = 1.6;
uniform float height_ref = 1.5;

varying float h;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	h = clamp(VERTEX.y / height_ref, 0.0, 1.0);
	float phase = wp.x * 0.35 + wp.z * 0.27;
	float s = sin(TIME * sway_speed + phase) * 0.7 + sin(TIME * sway_speed * 2.3 + phase * 1.7) * 0.3;
	VERTEX.x += s * sway_strength * h * h;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + phase) * sway_strength * 0.6 * h * h;
}

void fragment() {
	ALBEDO = mix(albedo.rgb, tip_color.rgb, h);
	ROUGHNESS = 0.9;
	RIM = 0.3;
	RIM_TINT = 0.7;
	BACKLIGHT = vec3(0.25, 0.35, 0.1);
}
