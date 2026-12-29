shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The air that a very fast ship pushes aside: a thin veil off its nose, torn into streaks that
// fly back past the camera. UV.x goes round the ship and UV.y from its nose to the back.
uniform float strength = 0.0;
// How far the streaks have come, so that they never jump when the speed changes.
uniform float flown = 0.0;
// 0 to 1: from white vapor to air that glows from the heat.
uniform float hot = 0.0;
// How much of the middle of the picture is kept free: from and to, 1 being its edge.
uniform vec2 clear = vec2(0.1, 0.5);

varying float over;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	over = VERTEX.y / max(length(VERTEX.xy), 0.01);
}

void fragment() {
	float lanes = UV.x * 150.0;
	float lane = floor(lanes);
	float across = abs(fract(lanes) - 0.5);
	float wide = 0.2 + 0.3 * hash(lane + 11.0);
	float run = fract(UV.y * 2.6 - flown * (0.75 + 0.5 * hash(lane)) + hash(lane + 5.0));
	float streak = smoothstep(0.62, 0.94, run) * smoothstep(1.0, 0.95, run) * smoothstep(wide, 0.03, across) * step(0.62, hash(lane + 3.0));
	float veil = exp(-UV.y * 7.0) * pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.5);
	float ends = smoothstep(0.0, 0.04, UV.y) * smoothstep(1.0, 0.55, UV.y);
	// Not where it would go into the road, nor right in front of the lens.
	float there = ends * smoothstep(-0.25, 0.25, over) * smoothstep(0.8, 4.0, -VERTEX.z);
	float r = length((SCREEN_UV - 0.5) * 2.0);
	ALBEDO = mix(vec3(0.86, 0.95, 1.0), vec3(1.0, 0.62, 0.36), hot * exp(-UV.y * 3.0));
	ALPHA = clamp((streak * 0.5 + veil * 0.5) * there * smoothstep(clear.x, clear.y, r) * strength, 0.0, 0.6);
}
