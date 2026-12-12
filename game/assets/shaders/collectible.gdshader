// Glowing collectible: pulsing emission plus a fresnel halo.
shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo : source_color = vec4(1.0, 0.85, 0.3, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.75, 0.2, 1.0);
uniform float glow_strength = 1.4;
uniform float pulse_speed = 3.0;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
	ALBEDO = albedo.rgb;
	EMISSION = glow.rgb * (0.35 + fres * 1.2) * glow_strength * pulse;
	ROUGHNESS = 0.3;
	RIM = 0.6;
}
