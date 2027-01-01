shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// The burst cooling tower of the weather "Meltdown", see Reactor. COLOR.r: how hot it is, COLOR.g:
// how light the facet is, COLOR.b: how high, COLOR.a: 1 on the inside.
#include "res://shaders/far_depth.gdshaderinc"
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.16, 0.14, 0.16);
uniform vec3 wall : source_color = vec3(0.075, 0.085, 0.09);
uniform vec3 pale : source_color = vec3(0.2, 0.3, 0.31);
uniform vec3 rim : source_color = vec3(0.34, 0.11, 0.1);
uniform vec3 glow : source_color = vec3(0.25, 0.72, 0.69);
uniform vec3 hot : source_color = vec3(0.78, 0.96, 1.0);

void vertex() {
	POSITION = far_position(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	// Outside, the light of the cloud over it falls on its upper half.
	vec3 color = mix(wall, pale, smoothstep(0.35, 1.05, COLOR.b) * 0.8);
	// A red band round its top, as on the towers beside the road.
	color = mix(color, rim, step(0.952, COLOR.b) * (1.0 - COLOR.a)) * (0.75 + 0.5 * COLOR.g);
	float heat = clamp(COLOR.r + (COLOR.g - 0.5) * 0.25 * COLOR.a, 0.0, 1.0);
	vec3 burning = mix(glow, hot, smoothstep(0.35, 0.8, heat)) * (0.35 + 1.25 * smoothstep(0.2, 1.0, heat));
	color = mix(color, burning, smoothstep(0.0, 0.5, heat));
	// Its foot stands in the haze.
	float deep = exp(-COLOR.b * 9.0) * 0.8 * (1.0 - 0.6 * COLOR.a);
	ALBEDO = mix(mist, mix(color, mist, deep), there);
}
