shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// The same panes as glass.gdshader, bent to the road.
#include "res://shaders/venue.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.55, 0.85, 1.0);
varying float along;

void vertex() {
	along = VERTEX.z;
	NORMAL = bent_way(INSTANCE_CUSTOM, VERTEX.z, NORMAL);
	VERTEX = corner(VERTEX, UV, INSTANCE_CUSTOM, COLOR);
}

void fragment() {
	float slant = pow(clamp(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = tint;
	ALPHA = mix(0.1, 0.6, slant);
	EMISSION = tint * mix(0.02, 0.22, slant);
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	// A frame every 6 m or so.
	float beam = fract(along * 8.0);
	if (beam < 0.04 || beam > 0.96) {
		ALBEDO = vec3(0.75, 0.8, 0.86);
		ALPHA = 1.0;
		EMISSION = vec3(0.0);
	}
}
