shader_type canvas_item;
uniform float strength = 0.0;
// How far past the speed of sound, 0 to 1 and a little over: the lines get longer, but not
// down where the road is.
uniform float beyond = 0.0;
// How far they have flown, so that they never jump when the speed changes.
uniform float flown = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.78, 1.0);
	float lane = floor(atan(p.y, p.x) * 34.0);
	float across = abs(fract(atan(p.y, p.x) * 34.0) - 0.5);
	float r = length(p);
	float more = beyond * (1.0 - smoothstep(-0.12, 0.08, sin((lane + 0.5) / 34.0)));
	float streak = fract(r * mix(0.9, 0.75, clamp(more, 0.0, 1.0)) - flown * (1.0 + hash(lane)) + hash(lane + 7.0));
	float shape = smoothstep(0.72 - 0.14 * more, 0.98, streak) * smoothstep(0.5, 0.1, across) * step(0.55, hash(lane + 3.0));
	COLOR = vec4(0.8, 0.93, 1.0, shape * smoothstep(0.42, 0.95, r) * strength);
}
