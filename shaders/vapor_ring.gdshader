shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The skirt of vapor that stands round a ship for a moment as it gets faster than sound.
// UV.x goes round it and UV.y from its front edge to its back edge.

// 0 as it appears, 1 when it is gone.
uniform float age = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// Round and round without a seam.
	vec2 way = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
	float torn = noise(way * 2.2 + vec2(UV.y * 3.0, age * 3.0)) * 0.65 + noise(way * 5.5 + vec2(age * 5.0, UV.y * 7.0)) * 0.35;
	float edge = smoothstep(0.0, 0.12, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
	float there = smoothstep(0.0, 0.08, age) * pow(clamp(1.0 - age, 0.0, 1.0), 1.4);
	ALBEDO = vec3(0.93, 0.97, 1.0);
	// Thinner the further it has torn, and never a wall right in front of the camera.
	ALPHA = clamp(edge * smoothstep(age * 0.75 - 0.3, age * 0.75 + 0.5, torn) * there * 1.25, 0.0, 0.85) * smoothstep(0.6, 3.5, -VERTEX.z);
}
