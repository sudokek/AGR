shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The water of the great falls, see GreatFalls. So high up it seems to come down slowly, in
// plumes with pointed heads. UV is in metres, across and down its way, UV2 goes from 0 to 1.
#include "res://shaders/gloss.gdshaderinc"
uniform vec3 foam : source_color = vec3(0.97, 0.965, 0.98);
uniform vec3 thin : source_color = vec3(0.62, 0.83, 0.93);
uniform vec3 deep : source_color = vec3(0.38, 0.55, 0.8);
varying vec3 facing;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// How thick the water is in strands beside each other, each so wide and long and fast (m/s). They
// come down with a point in front and get thinner behind.
float strands(vec2 at, float wide, float high, float fast) {
	float row = floor(at.x / wide);
	float dice = hash(vec2(row, wide));
	float aside = abs(fract(at.x / wide) - 0.5) * 2.0;
	float run = (at.y - TIME * fast * (0.85 + 0.3 * dice)) / (high * (0.75 + 0.5 * fract(dice * 7.3))) + dice * 9.0 + aside * aside * 0.16;
	float along = fract(run);
	return smoothstep(0.0, 0.7, along) * (0.45 + 0.55 * hash(vec2(floor(run), row)));
}

void vertex() {
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float thick = max(strands(UV, 13.0, 430.0, 64.0), strands(UV + vec2(11.0, 70.0), 29.0, 760.0, 78.0));
	thick = max(thick, strands(UV + vec2(5.0, 30.0), 7.0, 300.0, 56.0) * 0.8);
	thick = mix(0.2, 1.0, thick);
	// It is ragged at its sides, and the further down the more the rock shows between the plumes.
	float edge = (1.0 - abs(UV2.x * 2.0 - 1.0));
	float there = thick + smoothstep(0.0, 0.28, edge) - 0.62;
	there = min(there, thick + 0.36 - 0.25 * smoothstep(0.35, 0.9, UV2.y));
	ALPHA = step(0.3, there);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float light = clamp(dot(normalize(facing), gloss.xyz) * 0.5 + 0.55, 0.0, 1.0);
	float shade = clamp(thick * 0.8 + (light - 0.5) * 0.55, 0.0, 1.0);
	shade = floor(shade * 6.0 + 0.5) / 6.0;
	vec3 color = mix(deep, thin, smoothstep(0.0, 0.45, shade));
	color = mix(color, foam, smoothstep(0.35, 0.95, shade));
	// At the bottom it turns to spray.
	ALBEDO = mix(color, foam, smoothstep(0.72, 1.0, UV2.y) * 0.6) * mix(vec3(0.66, 0.69, 0.9), vec3(1.0, 0.98, 0.97), light);
}
