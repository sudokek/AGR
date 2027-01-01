shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_always;
// The cloud over the burst reactor, which the beam goes up through, see Reactor. It turns slowly as a
// whole. COLOR.r: how much light reaches a facet, COLOR.g: how thick it is, COLOR.b: how far out.
#include "res://shaders/far_depth.gdshaderinc"
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.16, 0.14, 0.16);
uniform vec3 dark : source_color = vec3(0.055, 0.055, 0.065);
uniform vec3 glow : source_color = vec3(0.3, 0.62, 0.61);
uniform vec3 hot : source_color = vec3(0.78, 0.96, 1.0);

void vertex() {
	float turn = TIME * 0.006;
	VERTEX.xz = vec2(VERTEX.x * cos(turn) - VERTEX.z * sin(turn), VERTEX.x * sin(turn) + VERTEX.z * cos(turn));
	POSITION = far_position(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec3 color = mix(dark, glow, smoothstep(0.0, 0.55, COLOR.r));
	color = mix(color, hot, smoothstep(0.45, 1.0, COLOR.r)) * (0.9 + 0.35 * COLOR.r);
	// The outer steps sink into the haze.
	ALBEDO = mix(color, mist, COLOR.b * 0.45);
	ALPHA = COLOR.g * there;
}
