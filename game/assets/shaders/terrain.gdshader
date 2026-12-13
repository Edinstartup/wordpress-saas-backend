// Stylized natural terrain: grass / earth / rock / peak colours chosen by
// height and slope, with painted noise breakup and toon lighting.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec4 low_color : source_color = vec4(0.42, 0.72, 0.30, 1.0);   // valley floor / grass
uniform vec4 mid_color : source_color = vec4(0.36, 0.62, 0.27, 1.0);   // hills
uniform vec4 cliff_color : source_color = vec4(0.55, 0.45, 0.36, 1.0); // steep rock
uniform vec4 peak_color : source_color = vec4(0.97, 0.97, 1.0, 1.0);   // snow / frosting caps
uniform vec4 shore_color : source_color = vec4(0.85, 0.78, 0.58, 1.0); // near water
uniform float water_level = -20.0;
uniform float peak_height = 30.0;
uniform float hill_height = 8.0;
uniform float base_height = 0.0;
uniform float paint_scale = 0.08;

varying vec3 wp;
varying vec3 wn;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = noise(wp * paint_scale) * 0.6 + noise(wp * paint_scale * 4.0) * 0.4;
	float h = wp.y;
	vec3 col = mix(low_color.rgb, mid_color.rgb, smoothstep(base_height + 1.0, hill_height, h + n * 3.0));
	// Shore band.
	col = mix(shore_color.rgb, col, smoothstep(water_level + 0.15, water_level + 0.8 + n * 0.5, h));
	// Cliffs on steep slopes.
	float slope = 1.0 - wn.y;
	float cliff = smoothstep(0.32, 0.5, slope + (n - 0.5) * 0.15);
	vec3 rock = cliff_color.rgb * (0.85 + 0.3 * noise(wp * vec3(0.3, 1.6, 0.3)));
	col = mix(col, rock, cliff);
	// Peaks (snow, frosting, crystal...).
	float peak = smoothstep(peak_height - 4.0, peak_height + 2.0, h + n * 6.0) * (1.0 - cliff * 0.6);
	col = mix(col, peak_color.rgb, peak);
	col *= 0.92 + n * 0.16;
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));  // low-poly faceted look
	ALBEDO = col;
	ROUGHNESS = 0.95;
	RIM = 0.15;
	RIM_TINT = 0.5;
}
