// A swamp under a big low moon: the weather "Moonrise". Used by scenery.gdshader, and only where
// `moonlit` is above 0. What is green turns into the blue of the night, what glows is teal or
// violet, the still water mirrors the sky and the moon, and a low mist lies on it.
#include "res://shaders/gloss.gdshaderinc"
// How much of it there is, 0 to 1.
uniform float moonlit = 0.0;
// How high the still water stands (m), for land that has some.
uniform float pond = -100000.0;

const vec3 NIGHT_TOP = vec3(0.005, 0.009, 0.045);
const vec3 NIGHT_LOW = vec3(0.045, 0.235, 0.27);
const vec3 NIGHT_MIST = vec3(0.075, 0.25, 0.27);
const vec3 MOON = vec3(1.0, 0.72, 0.42);
const vec3 TEAL = vec3(0.02, 0.72, 0.6);
const vec3 VIOLET = vec3(0.26, 0.12, 0.9);
// How high the mist is over the water (m), and how thick.
const float MIST_HIGH = 10.0;
const float MIST_THICK = 0.004;

float moon_hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float moon_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(moon_hash(i), moon_hash(i + vec2(1.0, 0.0)), f.x), mix(moon_hash(i + vec2(0.0, 1.0)), moon_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// What glows is teal in one part of the swamp and violet in the next.
vec3 glow_at(vec2 at) {
	return mix(TEAL, VIOLET, smoothstep(0.47, 0.63, moon_noise(at / 520.0 + 3.7)));
}

// Life in the water: wide, slow ribbons of light. 0 to 1, in a few flat steps.
float life_at(vec2 at) {
	vec2 q = at / 170.0;
	q += vec2(moon_noise(q * 0.9 + TIME * 0.012), moon_noise(q * 0.9 + 17.0 - TIME * 0.01)) * 1.5;
	float wave = moon_noise(q) * 0.7 + moon_noise(q * 2.3 + 5.0) * 0.3;
	float ribbon = 1.0 - smoothstep(0.0, 0.13, abs(wave - 0.5));
	ribbon *= smoothstep(0.38, 0.62, moon_noise(at / 410.0 + 11.0));
	return floor(ribbon * 4.0 + 0.5) / 4.0;
}

// Land this little above the water (m) is under it too: mud as flat as that passes for water, and
// nothing that stands on it has to drown.
const float FLOOD = 2.3;

float flooded(vec3 at) {
	float high = at.y - pond - FLOOD + (moon_noise(at.xz / 23.0) - 0.5) * 1.6;
	return smoothstep(0.12, -0.12, high) * moonlit;
}

// Paint by moonlight. Shapes stay as light or dark as they are, and some of their color is left.
vec3 by_moon(vec3 base) {
	float light = dot(base, vec3(0.3, 0.59, 0.11));
	return mix(base, mix(base, light * vec3(0.34, 0.72, 0.86), 0.78), moonlit);
}

// The light the water throws on what stands in it.
vec3 from_below(vec3 at) {
	float high = at.y - pond;
	if (high > 60.0 || high < -2.0) {
		return vec3(0.0);
	}
	return glow_at(at.xz) * (life_at(at.xz) * 0.8 + 0.07) * exp(-max(high, 0.0) / 15.0) * moonlit;
}

// How much mist lies between the eye and a place, and its color there.
vec4 mist_to(vec3 eye, vec3 at) {
	vec3 way = at - eye;
	float from = max(eye.y - pond, 0.0) / MIST_HIGH;
	float to = max(at.y - pond, 0.0) / MIST_HIGH;
	float apart = to - from;
	float thick = abs(apart) < 0.01 ? exp(-from) : (exp(-from) - exp(-to)) / apart;
	thick *= 0.55 + 0.9 * moon_noise(at.xz / 130.0 + vec2(TIME * 0.02, 0.0));
	float toward = max(dot(normalize(way), gloss.xyz), 0.0);
	vec3 color = mix(NIGHT_MIST, MOON * 0.55, 0.6 * pow(toward, 10.0));
	return vec4(color, (1.0 - exp(-length(way) * MIST_THICK * thick)) * moonlit);
}

// Still water: the sky upside down, the far trees as a dark rim, the moon's path, and the life in it.
vec3 still_water(vec3 eye, vec3 at) {
	vec3 look = normalize(at - eye);
	float far = length(at - eye);
	// Long, flat ripples, so calm that only the moon shows them.
	float ripple = (moon_noise(vec2(at.x + at.z * 0.3, at.z - at.x * 0.3) / vec2(19.0, 7.0) + TIME * 0.12) - 0.5) * 0.05;
	vec3 back = normalize(reflect(look, normalize(vec3(ripple, 1.0, ripple * 0.7))));
	float up = clamp(back.y, 0.0, 1.0);
	vec3 color = mix(NIGHT_LOW, NIGHT_TOP, pow(clamp(up * 1.5, 0.0, 1.0), 0.55));
	float bearing = atan(back.x, back.z) * 6.0;
	float trees = 0.03 + 0.17 * moon_noise(vec2(bearing, 2.0)) + 0.06 * moon_noise(vec2(bearing * 4.1, 8.0));
	color = mix(vec3(0.006, 0.02, 0.028), color, smoothstep(trees - 0.012, trees + 0.012, up));
	// The moon's path runs from under it to the eye.
	vec2 flat_back = normalize(back.xz);
	vec2 flat_moon = normalize(gloss.xz);
	float aside = acos(clamp(dot(flat_back, flat_moon), -1.0, 1.0));
	float broken = moon_noise(vec2(dot(at.xz, vec2(-flat_moon.y, flat_moon.x)) / 26.0, dot(at.xz, flat_moon) / 5.0 + TIME * 0.4));
	float path = smoothstep(0.2, 0.05, aside + (broken - 0.5) * 0.22);
	color += MOON * path * 0.75;
	float life = life_at(at.xz);
	// Light from under the water, so it is fainter the flatter one looks at it.
	color = mix(color, glow_at(at.xz) * 0.85, life * mix(0.55, 0.9, clamp(-look.y * 2.5, 0.0, 1.0)));
	return color;
}
