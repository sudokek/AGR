shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Panes that keep the air in: clear when looked at straight, milky and bright at a slant.
uniform vec3 tint : source_color = vec3(0.55, 0.85, 1.0);

void fragment() {
	float slant = pow(clamp(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = tint;
	ALPHA = mix(0.1, 0.6, slant);
	EMISSION = tint * mix(0.02, 0.22, slant);
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
}
