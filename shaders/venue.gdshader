shader_type spatial;
render_mode cull_disabled;
// The strip beside the road, the wall and the stands. UV2.x is what a face is, in the order of
// Venue.Paint, and UV2.y how far up it a spot is.
#include "res://shaders/venue.gdshaderinc"

uniform vec3 lines : source_color = vec3(0.2, 0.8, 1.0);
uniform vec3 ground_a : source_color = vec3(0.25, 0.48, 0.2);
uniform vec3 ground_b : source_color = vec3(0.3, 0.55, 0.25);

varying flat float mine;
varying float along;
varying float high;
varying float across;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	vec4 ends = INSTANCE_CUSTOM;
	vec4 more = COLOR;
	mine = float(INSTANCE_ID);
	along = VERTEX.z;
	across = VERTEX.x;
	NORMAL = bent_way(ends, VERTEX.z, NORMAL);
	VERTEX = corner(VERTEX, UV, ends, more);
	high = VERTEX.y - ends.z * along;
}

void fragment() {
	int what = int(UV2.x + 0.5);
	float meters = along * 48.0;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	if (what == 0) {
		// Mown in bands.
		ALBEDO = mix(ground_a, ground_b, step(0.5, fract(along * 2.0)));
		ROUGHNESS = 1.0;
	} else if (what == 1) {
		// Pale panels, with a stripe of color low on every other section.
		float seam = step(0.03, fract(along * 4.0)) * step(fract(along * 4.0), 0.97);
		ALBEDO = mix(vec3(0.34, 0.36, 0.4), vec3(0.62, 0.65, 0.7), seam);
		if (UV2.y > 0.3 && UV2.y < 0.62) {
			ALBEDO = mix(ALBEDO, mix(vec3(0.05, 0.07, 0.12), lines * 0.55, step(0.5, fract(mine * 0.5 + 0.25))), 0.85);
		}
	} else if (what == 2) {
		// The steps, with a pale aisle.
		ALBEDO = meters < 2.7 ? vec3(0.5, 0.5, 0.47) : vec3(0.17, 0.19, 0.24);
	} else if (what == 3) {
		float block = floor(hash(mine + 3.0) * 3.0);
		ALBEDO = block < 0.5 ? lines * 0.35 + 0.03 : block < 1.5 ? vec3(0.5, 0.53, 0.58) : vec3(0.1, 0.14, 0.26);
	} else if (what == 4) {
		ALBEDO = vec3(0.13, 0.15, 0.2);
	} else if (what == 5) {
		ALBEDO = vec3(0.66, 0.7, 0.76);
		ROUGHNESS = 0.55;
	} else if (what == 6) {
		ALBEDO = vec3(0.0);
		EMISSION = lines * 2.2;
	} else if (what == 7) {
		ALBEDO = vec3(0.0);
		EMISSION = vec3(1.0, 0.93, 0.8) * 1.6;
	} else {
		// The back, with rows of windows.
		ALBEDO = vec3(0.3, 0.32, 0.37);
		vec2 grid = vec2(meters / 3.0, high / 5.0);
		vec2 cell = floor(grid);
		vec2 in_it = fract(grid);
		if (high < 19.0 && in_it.x > 0.16 && in_it.x < 0.84 && in_it.y > 0.35 && in_it.y < 0.72 && fract(grid.x / 4.0) > 0.12 && fract(grid.x / 4.0) < 0.88) {
			float lit = step(0.45, hash(cell.x * 3.1 + cell.y * 17.0 + mine * 7.7));
			ALBEDO = vec3(0.05, 0.06, 0.09);
			ROUGHNESS = 0.2;
			EMISSION = vec3(1.0, 0.82, 0.55) * 0.7 * lit;
		}
	}
}
