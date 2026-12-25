shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Northern lights: a tall curtain in the sky. UV.x runs along it, UV.y up.
uniform vec3 low : source_color = vec3(0.1, 1.0, 0.45);
uniform vec3 high : source_color = vec3(0.45, 0.2, 1.0);

float wave(float x) {
	return sin(x) * 0.5 + sin(x * 2.3 + 1.7) * 0.3 + sin(x * 5.1 + 0.4) * 0.2;
}

void vertex() {
	VERTEX.xz *= 1.0 + 0.05 * wave(UV.x * 9.0 + TIME * 0.12);
	VERTEX.y += 90.0 * wave(UV.x * 6.0 - TIME * 0.09);
}

void fragment() {
	float rays = 0.55 + 0.45 * wave(UV.x * 90.0 + wave(UV.x * 14.0 + TIME * 0.2) * 5.0 + TIME * 0.35);
	float patches = smoothstep(-0.5, 0.6, wave(UV.x * 11.0 - TIME * 0.15));
	float up = smoothstep(0.0, 0.08, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.6);
	float ends = smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = mix(low, high, smoothstep(0.1, 0.8, UV.y)) * rays * patches * up * ends * 1.1;
}
