// Scrolling magical energy (portals, beams, cores, the Heart of Imagination).
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 color_a : source_color = vec4(0.55, 0.42, 1.0, 1.0);
uniform vec4 color_b : source_color = vec4(0.25, 0.95, 1.0, 1.0);
uniform float speed = 1.0;
uniform float bands = 6.0;
uniform float intensity = 1.2;
uniform float alpha = 0.8;

void fragment() {
	float t = TIME * speed;
	float s = sin((UV.y * bands - t * 2.0) * 6.2831) * 0.5 + 0.5;
	float s2 = sin((UV.x * bands * 0.5 + t) * 6.2831) * 0.5 + 0.5;
	vec3 c = mix(color_a.rgb, color_b.rgb, s * s2);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = c * intensity * (0.5 + fres);
	ALPHA = alpha * (0.35 + 0.65 * s) ;
}
