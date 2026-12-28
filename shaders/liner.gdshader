shader_type spatial;
render_mode cull_disabled;
// Everything inside the cruise liner (Liner). It stands on the inside of a drum, so every spot
// has an up of its own, and its light comes from the lamps along the drum's middle.
// UV.x says what a face is: 1 painted, 0.9 decks with balconies, 0.8 a film, 0.7 a crowd seen
// from afar, 0.75 water, 0.5 wooden deck, 0.35 a window to the stars,
// 0.25 glows softly, 0 glows. 0.97 is the drum's own floor, which has openings in it.
// UV2 is where on it, in metres. Boxes of any size leave it out (UV.y 0) and count from their middle.

uniform float radius = 800.0;
// People jump this high (m), and what hangs from a pivot swings this far (radians).
uniform float hops = 0.0;
uniform float swing = 0.0;
// Wheels turn (radians a second), and pistons go up and down this far (m).
uniform float spins = 0.0;
uniform float pumps = 0.0;
// The openings in the floor: the middle of each, and half its length as the way it runs.
uniform int opening_count = 0;
uniform vec4 openings[24];
// Half as wide as each of them is.
uniform float opening_wide[24];
varying vec3 lamp;
varying vec3 metres;
varying vec3 face;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	metres = VERTEX * size;
	face = NORMAL;
	float mine = INSTANCE_CUSTOM.x;
	if (hops > 0.0) {
		VERTEX.y += hops * max(sin(TIME * (4.0 + 3.0 * fract(mine * 7.3)) + mine * 60.0), 0.0) / size.y;
	}
	if (swing > 0.0) {
		float a = swing * sin(TIME * 2.1 + mine * 40.0);
		VERTEX.yz = vec2(VERTEX.y * cos(a) - VERTEX.z * sin(a), VERTEX.y * sin(a) + VERTEX.z * cos(a));
	}
	if (spins != 0.0) {
		float a = spins * TIME + mine;
		VERTEX.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.yz;
		NORMAL.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.yz;
	}
	if (pumps > 0.0) {
		VERTEX.y += pumps * sin(TIME * 5.0 + mine * 40.0) / size.y;
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 up = normalize(vec3(-world.x, radius - world.y, 0.0) + vec3(0.0, 0.0001, 0.0));
	lamp = (VIEW_MATRIX * vec4(normalize(up + vec3(0.0, 0.0, -0.45)), 0.0)).xyz;
}

vec3 film(vec2 at) {
	// Two suns set behind hills that roll by, and a small red ship races along them.
	vec3 look = mix(vec3(1.0, 0.55, 0.25), vec3(0.18, 0.12, 0.42), at.y);
	look = mix(look, vec3(1.0, 0.9, 0.6), step(length((at - vec2(0.68, 0.46)) * vec2(2.2, 1.0)), 0.17));
	look = mix(look, vec3(1.0, 0.5, 0.4), step(length((at - vec2(0.36, 0.66)) * vec2(2.2, 1.0)), 0.07));
	for (int i = 0; i < 3; i++) {
		float d = float(i);
		float x = at.x * (3.0 + d * 1.5) + TIME * (0.12 + 0.22 * d) + d * 7.0;
		float high = 0.44 - d * 0.13 + 0.09 * abs(fract(x) - 0.5) * 2.0 + 0.05 * abs(fract(x * 2.3 + 0.2) - 0.5);
		look = mix(look, mix(vec3(0.5, 0.2, 0.4), vec3(0.08, 0.05, 0.16), d * 0.5), step(at.y, high));
	}
	vec2 ship = (at - vec2(0.42 + 0.12 * sin(TIME * 0.6), 0.3 + 0.03 * sin(TIME * 1.7))) * vec2(2.2, 1.0);
	look = mix(look, vec3(1.0, 0.16, 0.12), step(abs(ship.y), 0.028 * clamp(1.0 - ship.x / 0.13, 0.0, 1.0)) * step(-0.13, ship.x));
	look = mix(look, vec3(0.5, 0.95, 1.0), step(abs(ship.y), 0.012) * step(ship.x, -0.13) * step(-0.24 - 0.04 * sin(TIME * 31.0), ship.x));
	return look * step(abs(at.y - 0.5), 0.45);
}

bool is_open(vec2 at) {
	for (int i = 0; i < opening_count; i++) {
		vec2 off = at - openings[i].xy;
		float once = 6.2831853 * radius;
		off.x -= once * round(off.x / once);
		float half_long = length(openings[i].zw);
		vec2 way = openings[i].zw / half_long;
		if (abs(dot(off, way)) < half_long && abs(dot(off, vec2(-way.y, way.x))) < opening_wide[i]) {
			return true;
		}
	}
	return false;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float kind = UV.x;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	vec2 at = UV.y > 0.5 ? UV2 : vec2(abs(face.x) > 0.5 ? metres.z : metres.x, metres.y);
	if (kind > 0.95) {
		if (kind < 0.985 && is_open(UV2)) {
			discard;
		}
	} else if (kind > 0.85) {
		if (UV.y > 0.5 || abs(face.y) < 0.5) {
			// A deck every few metres: a pale rail and floor, then dark glass between thin walls.
			vec2 cell = at / vec2(4.4, 3.6);
			vec2 f = fract(cell);
			float far = smoothstep(0.3, 0.8, max(fwidth(cell.x), fwidth(cell.y)));
			float glass = step(0.42, f.y) * step(0.07, f.x);
			float seed = hash(floor(cell) + 3.0);
			float lit = step(0.93, seed) * glass;
			vec3 pane = mix(vec3(0.05, 0.17, 0.27), vec3(0.09, 0.27, 0.38), hash(floor(cell) + 9.0));
			base = mix(mix(base, pane, glass), base * 0.42 + vec3(0.03, 0.09, 0.13), far);
			EMISSION = vec3(1.0, 0.72, 0.4) * mix(lit * 0.6, 0.03, far);
			ROUGHNESS = mix(0.75, 0.25, glass * (1.0 - far));
		}
	} else if (kind > 0.78) {
		base = vec3(0.01);
		EMISSION = film(UV2) * 1.25;
	} else if (kind > 0.72) {
		float wave = sin(UV2.x * 0.35 + TIME) + sin(UV2.y * 0.41 - TIME * 0.8) + sin((UV2.x + UV2.y) * 0.23 + TIME * 1.3);
		base = mix(base, base * 0.6 + 0.4, smoothstep(1.6, 2.6, wave) * 0.35 * (1.0 - smoothstep(0.2, 0.9, fwidth(UV2.x * 0.35) + fwidth(UV2.y * 0.41))));
		EMISSION = base * 0.12;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
	} else if (kind > 0.6) {
		// Rows of people, one to a cell. Some seats are empty.
		vec2 cell = UV2 / vec2(0.9, 1.6);
		vec2 f = fract(cell);
		float who = hash(floor(cell));
		vec3 coat = 0.5 + 0.45 * cos(6.283 * (hash(floor(cell) + 5.0) + vec3(0.0, 0.33, 0.67)));
		float there = step(0.2, f.x) * step(f.x, 0.85) * step(0.12, f.y) * step(f.y, 0.8) * step(0.12, who);
		coat = mix(coat, vec3(0.85, 0.68, 0.55), step(0.62, f.y));
		float far = smoothstep(0.35, 0.9, max(fwidth(cell.x), fwidth(cell.y)));
		// From afar what is left of them is a pattern of blocks with their colors mixed.
		vec2 block = floor(UV2 / vec2(7.0, 6.0));
		vec3 mixed = mix(base, 0.45 + 0.3 * cos(6.283 * (hash(block) + vec3(0.0, 0.33, 0.67))), 0.5);
		base = mix(mix(base, coat, there), mixed, far);
	} else if (kind > 0.45) {
		vec2 plank = UV2 / vec2(0.7, 9.0);
		plank.y += hash(vec2(floor(plank.x), 1.0));
		float far = smoothstep(0.25, 0.8, fwidth(plank.x));
		base *= mix(0.86 + 0.24 * hash(floor(plank)) - 0.3 * step(fract(plank.x), 0.08), 0.96, far);
		ROUGHNESS = 0.6;
	} else if (kind > 0.3) {
		vec2 cell = UV2 / 9.0;
		float star = step(0.93, hash(floor(cell))) * smoothstep(0.24, 0.1, length(fract(cell) - 0.5));
		base = vec3(0.004, 0.006, 0.015);
		EMISSION = vec3(0.8, 0.9, 1.0) * star * 1.6 + vec3(0.03, 0.02, 0.07) * hash(floor(UV2 / 120.0));
		ROUGHNESS = 0.9;
		SPECULAR = 0.0;
	} else if (kind > 0.1) {
		EMISSION = base * 0.5;
	} else {
		EMISSION = base * 1.7;
	}
	ALBEDO = base;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		// The real light is only right for what stands near the camera: so are its shadows.
		vec3 to = normalize(lamp);
		float lit = clamp((dot(NORMAL, to) + 0.2) / 1.2, 0.0, 1.0);
		float shadow = mix(1.0, ATTENUATION, smoothstep(0.8, 0.95, dot(to, LIGHT)));
		DIFFUSE_LIGHT += lit * shadow * LIGHT_COLOR / PI;
		vec3 half_way = normalize(to + VIEW);
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, half_way), 0.0, 1.0), mix(140.0, 6.0, ROUGHNESS)) * (1.0 - ROUGHNESS) * shadow * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
