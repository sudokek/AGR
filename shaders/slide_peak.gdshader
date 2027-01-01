shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// The giant peak with the avalanche, see SnowSlide. Flat faces, lit by the last sun. It is further
// away than the camera draws, so it is moved closer where that counts, but stays behind the land.
// COLOR.r: how much snow lies on a face, g: how much sun gets there, b: a little chance, a: 0 for
// the track of the avalanche.
uniform vec3 sun = vec3(-0.84, 0.24, -0.48);
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.53, 0.7, 0.9);
uniform vec3 snow_lit : source_color = vec3(1.0, 0.96, 0.92);
uniform vec3 glow : source_color = vec3(1.0, 0.78, 0.52);
uniform vec3 snow_dark : source_color = vec3(0.28, 0.4, 0.74);
uniform vec3 fresh : source_color = vec3(0.8, 0.88, 1.0);
uniform vec3 rock_lit : source_color = vec3(0.62, 0.52, 0.5);
uniform vec3 rock_dark : source_color = vec3(0.16, 0.24, 0.46);
// From where to where the haze over the land gives way to it (m).
uniform vec2 foot = vec2(-300.0, 900.0);
uniform float tall = 7300.0;
varying flat vec3 paint;
varying float high;
#include "res://shaders/far_depth.gdshaderinc"

void vertex() {
	high = VERTEX.y;
	// The last light is hard: a face is in the sun or in the shade.
	float light = smoothstep(0.6, 0.9, dot(NORMAL, sun)) * COLOR.g;
	light = mix(light, floor(light * 5.0 + 0.5) / 5.0, 0.5);
	// What faces up gets more of the sky.
	vec3 shade = mix(rock_dark, snow_dark * (0.72 + 0.4 * NORMAL.y + 0.16 * COLOR.b), COLOR.r);
	// The top glows the most.
	vec3 lit = mix(rock_lit, mix(snow_lit, glow, smoothstep(0.62, 0.9, VERTEX.y / tall)), COLOR.r);
	paint = mix(mix(snow_dark, fresh, COLOR.b * 0.35) * 0.78, mix(shade, lit, light), COLOR.a);
	POSITION = far_position(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	ALBEDO = mix(mist, paint, there * 0.94 * smoothstep(foot.x, foot.y, high));
}
