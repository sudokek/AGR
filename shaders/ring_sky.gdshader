shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The sky of the ring world (RingWorld): its star, the galaxy from edge to edge, and stars. It
// hangs still, and the road turns under it. The planet is a globe of its own, see RingPlanet.

uniform vec3 star = vec3(0.55, 0.58, -0.6);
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
	ALBEDO = look;
}
