shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// Two rows of trees at the end of the land, see MotherTree: flat shapes that come up out of the
// haze. They stay as far from the camera as they are. COLOR.r: 1 for the nearer row.
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.53, 0.78, 0.76);
// The sky's own colors, overhead and at the horizon.
uniform vec3 sky_top : source_color = vec3(0.08, 0.52, 0.64);
uniform vec3 sky_low : source_color = vec3(0.87, 0.97, 0.93);
uniform float curve = 0.14;
// The sky behind it that way, just as the engine paints it, so what fades away fades into that.
vec3 air(vec3 way) {
	float high = clamp(asin(clamp(way.y, 0.0, 1.0)) / (PI * 0.5), 0.0, 1.0);
	return mix(mix(sky_low, sky_top, 1.0 - pow(1.0 - high, 1.0 / curve)), mist, 0.45);
}
uniform vec3 behind : source_color = vec3(0.68, 0.84, 0.82);
uniform vec3 front : source_color = vec3(0.36, 0.63, 0.66);
varying vec3 way;
varying float shown;
varying vec3 paint;
#include "res://shaders/far_depth.gdshaderinc"

void vertex() {
	paint = mix(behind, front, COLOR.r);
	shown = smoothstep(0.02, 0.4, COLOR.g) * mix(0.45, 0.7, COLOR.r);
	vec3 world = VERTEX + vec3(CAMERA_POSITION_WORLD.x, CAMERA_POSITION_WORLD.y * 0.9, CAMERA_POSITION_WORLD.z);
	way = world - CAMERA_POSITION_WORLD;
	// In front of the foot of the mother tree.
	POSITION = far_position(PROJECTION_MATRIX, VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	ALBEDO = mix(air(normalize(way)), paint, there * shown);
}
