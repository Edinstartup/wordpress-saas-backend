// Stylized world surface: separate top/side colours chosen by world normal,
// hand-painted variation from procedural noise, toon lighting and rim light.
shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 top_color : source_color = vec4(0.48, 0.79, 0.31, 1.0);
uniform vec4 side_color : source_color = vec4(0.72, 0.47, 0.25, 1.0);
uniform vec4 accent_color : source_color = vec4(0.36, 0.62, 0.25, 1.0);
uniform float top_threshold = 0.6;
uniform float paint_scale = 0.35;
uniform float paint_strength = 0.14;
uniform float stripe_strength = 0.0;
uniform float rim_amount = 0.25;
uniform float highlight = 0.0;
uniform vec4 highlight_color : source_color = vec4(1.0, 0.9, 0.4, 1.0);

varying vec3 world_pos;
varying vec3 world_nrm;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0,0,0)), hash(i + vec3(1,0,0)), f.x),
				   mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
				   mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n1 = noise(world_pos * paint_scale);
	float n2 = noise(world_pos * paint_scale * 3.7 + 11.0);
	float paint = (n1 * 0.65 + n2 * 0.35) - 0.5;
	// Soft "painted" edge between top and side colours.
	float edge = noise(world_pos * 2.1) * 0.12;
	float t = smoothstep(top_threshold - 0.05 - edge, top_threshold + 0.05 - edge, world_nrm.y);
	vec3 side = side_color.rgb;
	// Horizontal plank/brick stripes on sides.
	float stripes = step(0.5, fract(world_pos.y * 1.6 + n1 * 0.4));
	side = mix(side, side * 0.85, stripes * stripe_strength);
	vec3 col = mix(side, top_color.rgb, t);
	col = mix(col, accent_color.rgb, smoothstep(0.58, 0.8, n2) * 0.5 * t);
	col *= 1.0 + paint * paint_strength * 2.0;
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));  // low-poly faceted look
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	RIM = rim_amount;
	RIM_TINT = 0.6;
	EMISSION = highlight_color.rgb * highlight * (0.6 + 0.4 * sin(TIME * 6.0));
}
