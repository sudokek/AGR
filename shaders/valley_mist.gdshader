shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// The top of the mist down in the valleys, see GreatFalls.mist_over(): soft banks that drift along
// slowly, with the low sun on one side of each and shade between them.
#include "res://shaders/gloss.gdshaderinc"
uniform vec3 lit : source_color = vec3(1.0, 0.9, 0.91);
uniform vec3 dark : source_color = vec3(0.54, 0.5, 0.82);
// What the air far away turns it to, and how thick that is.
uniform vec3 air : source_color = vec3(0.97, 0.84, 0.91);
uniform float thick = 0.00014;
varying vec3 place;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Round on top, and narrow in between.
float bank(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float even = mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
	return sqrt(even * even + 0.012);
}

float high(vec2 at) {
	float drift = TIME * 0.035;
	return bank(at / 150.0 + vec2(drift, 0.0)) * 46.0 + bank(at / 62.0 - vec2(0.0, drift * 1.7)) * 17.0 + bank(at / 27.0 + drift * 2.6) * 3.0;
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float here = high(place.xz);
	vec2 slope = vec2(high(place.xz + vec2(3.0, 0.0)) - here, high(place.xz + vec2(0.0, 3.0)) - here) / 3.0;
	float light = clamp(dot(normalize(vec3(-slope.x, 1.0, -slope.y)), normalize(gloss.xyz)) * 0.85 + 0.12, 0.0, 1.0);
	// Between the banks it goes down into the shade.
	light *= 0.5 + 0.6 * smoothstep(2.0, 34.0, here);
	// Too far off to tell them apart, it is all one color.
	float coarse = max(length(dFdx(place.xz)), length(dFdy(place.xz)));
	light = mix(clamp(light, 0.0, 1.0), 0.6, smoothstep(14.0, 60.0, coarse));
	ALBEDO = mix(mix(dark, lit, light), air, 1.0 - exp(-length(VERTEX) * thick));
}
