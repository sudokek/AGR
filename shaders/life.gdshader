shader_type spatial;
render_mode cull_disabled;
// Everything alive beside the track, moved here so that it costs the processor nothing.
// UV.x says what a face is: 1 painted, 0.9 dark glass, 0.8 a screen, 0.7 a camera flash,
// 0.5 a warm lantern, 0.3 a blue light, 0.2 a head light, 0.1 a tail light.

// 1: every copy goes round an oval. INSTANCE_CUSTOM is where on it (0 to 1), rounds per
// second, and how wide the oval is both ways. 0: it stays, and only the first counts.
uniform float circles = 1.0;
uniform float bob = 0.0;
uniform float bob_speed = 1.0;
// Crowds jump: up only.
uniform float hops = 0.0;
uniform float flap = 0.0;
// How high it leaps out of the water, and how deep it goes.
uniform float leap = 0.0;
uniform float glow = 1.0;
instance uniform float scare = 0.0;
varying float mine;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	mine = INSTANCE_CUSTOM.x;
	vec3 v = VERTEX;
	float lift = 0.0;
	if (flap > 0.0) {
		v.y += abs(v.x) * flap * sin(TIME * mix(9.0, 22.0, step(0.01, scare)) + mine * 40.0);
	}
	if (UV.x > 0.65 && UV.x < 0.75) {
		// One flash in a while, for a tenth of a second.
		v *= step(0.985, hash(floor(TIME * 9.0) + floor(mine * 5000.0)));
	}
	float pitch = 0.0;
	if (leap > 0.0) {
		float t = fract(TIME / 15.0 + mine) / 0.3;
		lift = t < 1.0 ? sin(t * PI) * leap * 2.0 - leap : -leap * 2.0;
		pitch = t < 1.0 ? cos(t * PI) * 0.9 : 0.0;
	}
	float wave = sin(TIME * bob_speed * (0.8 + 0.4 * hash(mine)) + mine * 60.0);
	lift += bob * mix(wave, max(wave, 0.0), hops);
	if (circles > 0.5) {
		float a = TAU * fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y);
		vec2 wide = INSTANCE_CUSTOM.zw * (1.0 + scare * 5.0);
		vec3 ahead = normalize(vec3(-sin(a) * wide.x, 0.0, cos(a) * wide.y)) * sign(INSTANCE_CUSTOM.y);
		vec3 up = vec3(0.0, 1.0, 0.0);
		vec3 right = cross(ahead, up);
		vec3 nose = ahead * cos(pitch) + up * sin(pitch);
		vec3 top = cross(right, nose);
		VERTEX = vec3(cos(a) * wide.x, 0.0, sin(a) * wide.y) + right * v.x + top * v.y - nose * v.z;
		NORMAL = right * NORMAL.x + top * NORMAL.y - nose * NORMAL.z;
	} else {
		VERTEX = v;
	}
	VERTEX.y += lift + scare * 55.0;
}

void fragment() {
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	ALBEDO = vec3(0.02);
	if (UV.x > 0.95) {
		ALBEDO = COLOR.rgb;
	} else if (UV.x > 0.85) {
		ROUGHNESS = 0.15;
	} else if (UV.x > 0.75) {
		// A picture that keeps changing: bars, rings and arrows in two colors.
		float show = floor(TIME * 0.25 + mine * 9.0);
		vec2 at = vec2(fract(UV2.x + TIME * 0.12), UV2.y);
		float kind = floor(hash(show) * 3.0);
		float on = kind < 0.5 ? step(0.5, fract(at.x * 6.0 + at.y)) : kind < 1.5 ? step(0.5, fract(length((UV2 - 0.5) * vec2(2.0, 1.0)) * 4.0 - TIME)) : step(abs(at.y - 0.5), 0.5 - abs(fract(at.x * 3.0) - 0.5));
		vec3 one = 0.5 + 0.5 * cos(TAU * (hash(show + 3.0) + vec3(0.0, 0.33, 0.67)));
		EMISSION = mix(one * 0.25, one.bgr + 0.2, on) * 1.3 * glow;
	} else if (UV.x > 0.65) {
		EMISSION = vec3(6.0);
	} else if (UV.x > 0.4) {
		EMISSION = COLOR.rgb * (1.6 + 0.5 * sin(TIME * 3.0 + mine * 50.0)) * glow;
	} else if (UV.x > 0.25) {
		EMISSION = vec3(0.15, 0.7, 1.0) * 2.0 * glow;
	} else if (UV.x > 0.15) {
		EMISSION = vec3(1.0, 0.93, 0.75) * 3.5 * glow;
	} else {
		EMISSION = vec3(1.0, 0.07, 0.03) * 3.0 * glow;
	}
}
