// Cartoon sky: three-colour gradient, soft sun disc and drifting stylized clouds.
shader_type sky;

uniform vec4 top_color : source_color = vec4(0.32, 0.6, 0.95, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.55, 0.72, 0.85, 1.0);
uniform vec4 cloud_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 cloud_shade : source_color = vec4(0.82, 0.86, 0.96, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float cloud_coverage = 0.45;
uniform float cloud_speed = 0.01;
uniform float stars = 0.0;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1,0)), f.x), mix(hash2(i + vec2(0,1)), hash2(i + vec2(1,1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * vnoise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 col = mix(horizon_color.rgb, top_color.rgb, smoothstep(0.0, 0.6, y));
	col = mix(col, bottom_color.rgb, smoothstep(0.0, -0.35, y));
	// Sun
	vec3 sun_dir = normalize(-LIGHT0_DIRECTION);
	float sd = dot(d, sun_dir);
	col += sun_color.rgb * smoothstep(0.9975, 0.999, sd) * 1.5;
	col += sun_color.rgb * pow(max(sd, 0.0), 24.0) * 0.25;
	// Clouds on a virtual dome.
	if (y > 0.0) {
		vec2 uv = d.xz / (y + 0.25) * 1.2;
		uv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float n = fbm(uv * 1.4);
		float c = smoothstep(1.0 - cloud_coverage, 1.0 - cloud_coverage + 0.08, n);
		float shade = smoothstep(1.0 - cloud_coverage, 1.0, fbm(uv * 1.4 + vec2(0.05, 0.05)));
		vec3 cc = mix(cloud_color.rgb, cloud_shade.rgb, shade * 0.8);
		col = mix(col, cc, c * smoothstep(0.0, 0.15, y));
	}
	// Optional stars (night / dimension skies).
	if (stars > 0.0) {
		vec2 sp = d.xz / (abs(y) + 0.3) * 60.0;
		float s = step(0.997, hash2(floor(sp)));
		col += vec3(s) * stars * smoothstep(0.0, 0.3, y);
	}
	COLOR = col;
}
