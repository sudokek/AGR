shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Lies over a road of glowing liquid (ground_road.gdshader) under the storm sky, see StormSlit: the
// liquid shines by itself, in wide, calm patches that drift. UV, UV2 and COLOR are as there.
uniform float there = 1.0;
// How much of it there is over the road, and how dark and how bright its own color gets.
uniform float cover = 0.55;
uniform vec3 deep = vec3(0.26, 0.2, 0.1);
uniform vec3 bright = vec3(1.2, 1.0, 0.45);

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x;
	float s = UV.y;
	// The ground has the same gaps, with the road in them.
	float ragged = noise(vec2(x * 0.16, s * 0.035)) * 0.6 + noise(vec2(x * 0.6, s * 0.12)) * 0.3 + noise(vec2(x * 1.7, s * 0.6)) * 0.1;
	float over = UV2.x * 1.5 + smoothstep(8.0, 30.0, abs(x)) * 0.3 * smoothstep(0.02, 0.2, UV2.x) - 0.22 - ragged;
	if (abs(x) < 31.0 && over < 0.0) {
		discard;
	}
	float much = noise(vec2(x * 0.06 + 3.0, s * 0.016 + TIME * 0.05)) * 0.5 + noise(vec2(x * 0.15, s * 0.045 - TIME * 0.07)) * 0.32 + noise(vec2(x * 0.4 - TIME * 0.05, s * 0.12)) * 0.18;
	ALBEDO = COLOR.rgb * mix(deep, bright, smoothstep(0.3, 0.62, much));
	// Not on the foam at its edges, nor on the banks.
	ALPHA = cover * there * step(0.5, COLOR.a) * (1.0 - smoothstep(22.0, 30.0, abs(x))) * smoothstep(0.0, 0.07, over);
}
