shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// Two rows of trees at the end of the land, see MotherTree: flat shapes that come up out of the
// haze. They stay as far from the camera as they are. COLOR.r: 1 for the nearer row.
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.53, 0.78, 0.76);
uniform vec3 behind : source_color = vec3(0.68, 0.84, 0.82);
uniform vec3 front : source_color = vec3(0.36, 0.63, 0.66);
varying vec3 paint;
#include "res://shaders/far_depth.gdshaderinc"

void vertex() {
	paint = mix(mist, mix(behind, front, COLOR.r), smoothstep(0.02, 0.4, COLOR.g));
	vec3 world = VERTEX + vec3(CAMERA_POSITION_WORLD.x, CAMERA_POSITION_WORLD.y * 0.9, CAMERA_POSITION_WORLD.z);
	// In front of the foot of the mother tree.
	POSITION = far_position(PROJECTION_MATRIX, VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	ALBEDO = mix(mist, paint, there);
}
