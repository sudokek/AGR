shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// The curtain that keeps the air of the ring world in where a road runs out through its floor.
// UV is where on it (m).

float wave(vec2 at) {
	return sin(at.x * 0.09 + TIME * 1.7) + sin(at.y * 0.13 - TIME * 1.1) + sin((at.x + at.y) * 0.06 + TIME * 0.8);
}

void fragment() {
	float line = smoothstep(0.24, 0.0, abs(wave(UV)));
	float flat_on = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = vec3(0.2, 0.75, 1.0) * (0.05 + 0.2 * line + 0.3 * flat_on * flat_on);
}
