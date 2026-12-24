shader_type canvas_item;
uniform float strength = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.78, 1.0);
	float lane = floor(atan(p.y, p.x) * 34.0);
	float across = abs(fract(atan(p.y, p.x) * 34.0) - 0.5);
	float r = length(p);
	float streak = fract(r * 0.9 - TIME * (2.5 + hash(lane) * 2.5) + hash(lane + 7.0));
	float shape = smoothstep(0.72, 0.98, streak) * smoothstep(0.5, 0.1, across) * step(0.55, hash(lane + 3.0));
	COLOR = vec4(0.8, 0.93, 1.0, shape * smoothstep(0.42, 0.95, r) * strength);
}
