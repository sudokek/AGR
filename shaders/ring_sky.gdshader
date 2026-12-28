shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The sky of the ring world (RingWorld): its star, the planet it circles, the galaxy from edge
// to edge, and stars. It hangs still, and the road turns under it.

uniform vec3 star = vec3(0.55, 0.58, -0.6);
uniform vec3 planet = vec3(-0.62, 0.25, -0.74);
// Half as wide as the planet looks (radians), and how its bands lie.
uniform float planet_wide = 0.52;
uniform vec3 pole = vec3(0.25, 0.93, 0.2);
// The galaxy: at a right angle to its band, and where its middle is.
uniform vec3 across = vec3(-0.425, -0.552, -0.515);
uniform vec3 heart = vec3(-0.55, 0.75, -0.35);
varying vec3 gaze;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float cloudy(vec3 p, int rounds) {
	float sum = 0.0;
	float part = 0.5;
	for (int i = 0; i < rounds; i++) {
		sum += part * noise(p);
		p = p * 2.07 + 3.1;
		part *= 0.5;
	}
	return sum;
}

void vertex() {
	gaze = VERTEX;
	// Round the camera, as far away as can be drawn.
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.000001;
}

vec3 stars(vec3 way, float size, float share, float power) {
	vec3 on = way * size;
	vec3 cell = floor(on);
	float who = hash(cell);
	float lit = step(1.0 - share, who) * smoothstep(0.32, 0.05, length(fract(on) - 0.5));
	return mix(vec3(1.0, 0.8, 0.62), vec3(0.72, 0.85, 1.0), hash(cell + 7.0)) * lit * power * (0.35 + 1.3 * hash(cell + 3.0));
}

void fragment() {
	vec3 way = normalize(gaze);
	vec3 side = normalize(across);
	float off = dot(way, side);
	vec3 middle = normalize(heart - side * dot(heart, side));
	float near = dot(way, middle);
	vec3 look = vec3(0.004, 0.006, 0.016);

	// Its band, broad and warm round the heart, with dust in front of it.
	float bulge = exp(-pow(acos(clamp(near, -1.0, 1.0)) / 0.42, 2.0));
	float wide = 0.12 + 0.1 * bulge + 0.03 * near;
	float ragged = cloudy(way * 5.0 + 2.0, 5);
	float band = exp(-pow((off + (ragged - 0.5) * 0.16) / wide, 2.0));
	float dust = smoothstep(0.42, 0.62, cloudy(way * vec3(7.0) + side * off * 26.0 + 9.0, 5)) * exp(-pow((off + (ragged - 0.5) * 0.1) / (wide * 0.55), 2.0));
	vec3 glow = mix(vec3(0.13, 0.22, 0.6), vec3(0.95, 0.52, 0.24), clamp(bulge * 1.15, 0.0, 1.0));
	glow = mix(glow, vec3(0.75, 0.22, 0.52), smoothstep(0.55, 0.75, cloudy(way * 9.0 - 4.0, 3)) * 0.65);
	float grain = 0.2 + 1.5 * ragged * ragged;
	look += glow * band * grain * (0.36 + 0.42 * bulge) * (1.0 - 0.9 * dust);
	look += stars(way, 150.0, 0.03 + 0.1 * band * (1.0 - dust), 1.0);
	look += stars(way, 300.0, 0.05 + 0.3 * band * (1.0 - dust), 0.7);

	// The star.
	float from_star = acos(clamp(dot(way, normalize(star)), -1.0, 1.0));
	look += vec3(1.0, 0.86, 0.62) * (0.012 / (from_star + 0.012) * 0.5 + 0.2 * exp(-from_star * 11.0));
	look = mix(look, vec3(7.0, 6.4, 5.2), smoothstep(0.036, 0.03, from_star));

	// The planet.
	vec3 to = normalize(planet);
	float from_planet = acos(clamp(dot(way, to), -1.0, 1.0));
	float apart = from_planet / planet_wide;
	if (apart < 1.0) {
		vec3 rim = normalize(way - to * dot(way, to) + 0.00001);
		vec3 face = normalize(rim * apart - to * sqrt(1.0 - apart * apart));
		vec3 axis = normalize(pole);
		float high = dot(face, axis);
		vec3 turned = face + axis * high * 2.4;
		float swirl = cloudy(turned * 3.4 + vec3(TIME * 0.004), 5);
		float belt = high * 11.0 + (swirl - 0.5) * 2.6;
		vec3 ground = mix(vec3(0.05, 0.3, 0.4), vec3(0.2, 0.62, 0.66), smoothstep(-0.5, 0.6, sin(belt)));
		ground = mix(ground, vec3(0.95, 0.9, 0.78), smoothstep(0.35, 0.95, sin(belt * 0.53 + 1.0 + swirl * 2.0)) * 0.85);
		ground = mix(ground, vec3(0.86, 0.45, 0.24), smoothstep(0.78, 0.98, sin(belt * 0.31 + 2.4)) * 0.75);
		// A storm as old as the planet.
		vec3 storm = normalize(-to + axis * -0.28 + cross(axis, to) * 0.33);
		float eye = length((face - storm) * vec3(1.0)) / 0.2 + (swirl - 0.5) * 0.5;
		ground = mix(ground, mix(vec3(0.97, 0.93, 0.85), vec3(0.9, 0.5, 0.3), 0.5 + 0.4 * sin(eye * 6.0 + swirl * 5.0)), smoothstep(1.05, 0.6, eye));
		float lit = smoothstep(-0.25, 0.85, dot(face, normalize(normalize(star) - to * 0.75)));
		vec3 seen = ground * lit * 1.05 + ground * 0.012;
		seen += vec3(0.3, 0.75, 0.95) * pow(apart, 7.0) * lit * 0.75;
		look = mix(seen, look, smoothstep(0.994, 1.0, apart));
	} else {
		float lit = clamp(dot(normalize(way - to * dot(way, to)), normalize(star)) + 0.35, 0.0, 1.0);
		look += vec3(0.2, 0.6, 0.9) * exp(-(from_planet - planet_wide) * 45.0) * 0.5 * lit;
	}
	ALBEDO = look;
}
