shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The fire out of an engine. All ships share this one, and each flame says for itself
// what color it has and how hard its engine works. UV.y goes from 0 at the engine to 1
// at the tip. Below 0 it is the glow around the engine's mouth, down to -1 at its rim.

instance uniform vec3 color : source_color = vec3(0.3, 0.75, 1.0);
// 0 is letting go, 1 full throttle and 2 a boost.
instance uniform float power = 1.0;
// So that no two flicker together.
instance uniform float phase = 0.0;
// 1 for a wide slot, whose fire is a flat sheet that keeps its width.
instance uniform float wide = 0.0;
// How long it is next to the others: less for a small burner.
instance uniform float reach = 1.0;

// How much the flame is seen end on, 0 to 1, as it is from behind the ship.
varying float end_on;

void vertex() {
	vec3 back = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 there = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).xyz);
	end_on = smoothstep(0.75, 1.0, abs(dot(back, there)));
	float t = UV.y;
	if (t >= 0.0) {
		float r = pow(clamp(1.0 - t, 0.0, 1.0), 0.7) * (1.0 + 0.2 * power * sin(min(t * 2.8, 1.0) * PI));
		r *= 1.0 + 0.16 * t * sin(t * 15.0 - TIME * 47.0 + phase);
		r *= 1.0 + 0.14 * t * sin(UV.x * TAU * 3.0 + TIME * 29.0 + phase * 3.0);
		// The sheet has square corners, gets thinner, and ends in tongues, longest in the middle.
		vec2 box = sign(VERTEX.xz) * pow(abs(VERTEX.xz), vec2(0.3, 0.6));
		float tongues = 0.5 + 0.3 * sin(box.x * 8.0 + TIME * 13.0 + phase) + 0.2 * sin(box.x * 17.0 - TIME * 31.0 + phase * 2.0);
		vec3 sheet = vec3(box.x * (1.0 - 0.1 * t), VERTEX.y * (1.0 - 0.22 * tongues - 0.25 * box.x * box.x), box.y * pow(clamp(1.0 - t, 0.0, 1.0), 0.8));
		VERTEX.xz *= r;
		VERTEX = mix(VERTEX, sheet, wide);
		VERTEX.y *= reach;
		NORMAL = mix(NORMAL, vec3(0.0, 0.0, sign(NORMAL.z)), wide);
	}
}

void fragment() {
	float boost = smoothstep(1.0, 2.0, power);
	float push = min(power, 1.0);
	vec3 hot = mix(color, vec3(1.0), 0.45 + 0.35 * boost);
	if (UV.y < 0.0) {
		float near = clamp(1.0 + UV.y, 0.0, 1.0);
		ALBEDO = color * pow(near, 1.8) * (0.3 + 0.9 * push + 0.8 * boost) + hot * pow(near, 6.0) * (0.3 + 0.8 * push + 1.0 * boost);
	} else {
		float t = clamp(UV.y, 0.0, 1.0);
		float middle = smoothstep(0.0, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
		middle = mix(middle, 1.0, 0.6 * wide);
		float outer = (0.3 + 0.7 * middle) * pow(1.0 - t, 1.1);
		float core = middle * smoothstep(0.3 + 0.3 * boost, 0.0, t);
		// End on, the tip is in the middle, and there is the most fire to look through.
		outer = mix(outer, 0.35 + 0.65 * t, end_on * (1.0 - wide));
		core = mix(core, smoothstep(0.55, 1.0, t), end_on * (1.0 - wide));
		// Shock waves standing in the jet.
		float rings = pow(clamp(0.5 + 0.5 * cos(t * TAU * 5.0 - 1.2), 0.0, 1.0), 5.0) * boost * middle * (1.0 - t);
		ALBEDO = color * outer * (0.5 + 1.1 * push + 0.6 * boost) + hot * (core * (0.1 + 0.5 * push + 0.7 * boost) + rings * 1.3);
		// In a boost the camera comes in so close that the fire would fill the picture.
		ALBEDO *= mix(1.0, smoothstep(1.3, 4.2, -VERTEX.z), boost);
	}
}
