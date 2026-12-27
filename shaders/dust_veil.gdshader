shader_type canvas_item;
// Somebody else's dust, right behind them: soft patches that stream past the camera.
// Thickest in the middle, where they are, and never so thick that nothing shows.
uniform float strength = 0.0;
uniform vec3 dust : source_color = vec3(0.86, 0.74, 0.52);

vec2 lean(vec2 cell) {
	float turn = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453) * TAU;
	return vec2(cos(turn), sin(turn));
}

// By slopes instead of heights, as those show the squares they are made of.
float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 e = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float top = mix(dot(lean(cell), f), dot(lean(cell + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), e.x);
	float low = mix(dot(lean(cell + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)), dot(lean(cell + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), e.x);
	return clamp(mix(top, low, e.y) * 0.8 + 0.5, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.52)) * vec2(1.78, 1.0);
	float r = length(p);
	vec2 way = p / max(r, 0.001);
	// Outwards, as it comes at the camera: two layers, each fading out before it starts over.
	float thick = 0.0;
	for (int i = 0; i < 2; i++) {
		float run = fract(TIME * 1.3 + float(i) * 0.5);
		vec2 at = p / (0.35 + run * 1.5) * 3.2 + way * 0.3 + float(i) * 17.0;
		at = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at;
		float puff = noise(at) * 0.65 + noise(at.yx * 2.1 + 5.0) * 0.35;
		thick += smoothstep(0.34, 0.7, puff) * sin(run * PI);
	}
	float body = mix(1.0, 0.45, smoothstep(0.1, 0.9, r));
	COLOR = vec4(dust, clamp((0.22 + thick * 0.5) * body, 0.0, 0.62) * strength);
}
