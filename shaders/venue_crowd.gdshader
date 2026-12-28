shader_type spatial;
render_mode cull_disabled;
// Rows of people far off: each row is one flat face, and who sits on which seat comes from a
// small picture. Close to the camera they make room for the real ones, see scripts/venue.gd.
#include "res://shaders/venue.gdshaderinc"

uniform sampler2D who : filter_nearest, source_color;
uniform float near = 190.0;
uniform float seats = 35.0;
varying flat float set_of;
varying flat float mine;
varying float shade;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	mine = float(INSTANCE_ID);
	set_of = COLOR.z;
	// Darker under a roof, towards the back.
	shade = 1.0 - COLOR.w * 0.25 * UV2.x / 8.0;
	float t = VERTEX.z;
	NORMAL = bent_way(INSTANCE_CUSTOM, t, NORMAL);
	VERTEX = corner(VERTEX, UV, INSTANCE_CUSTOM, vec4(COLOR.xy, 0.0, 0.0));
	UV = vec2(t, UV2.y);
	if (distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) < near) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float row = floor(UV2.x + 0.5);
	float seat = UV.x * seats;
	float cell = floor(seat);
	// How many seats one point of the screen covers.
	float spread = fwidth(UV.x) * seats;
	vec4 one = texelFetch(who, ivec2(int(cell), int(row + set_of * 9.0)), 0);
	int kind = int(one.a / 0.15 + 0.5) - 1;
	float id = (cell + row * 35.0 + 1.0) / 317.0;
	vec3 color = one.rgb;
	if (spread > 0.8) {
		// Too far off to tell them apart: patches of color that don't flicker.
		float patch = exp2(ceil(log2(spread)) + 1.0);
		vec4 other = texelFetch(who, ivec2(int(mod(floor(seat / patch) * 7.0 + row * 3.0, 33.0)) + 2, int(row + set_of * 9.0)), 0);
		if (UV.y > 0.72) {
			discard;
		}
		color = mix(other.rgb, vec3(0.3, 0.3, 0.33), 0.45) * 0.8;
	} else {
		if (kind < 0) {
			discard;
		}
		// Half as wide as the body, how high it goes, the same for the head.
		vec4 size = kind == 0 ? vec4(0.38, 1.3, 0.21, 0.48) : kind == 1 ? vec4(0.28, 1.95, 0.21, 0.88) : kind == 2 ? vec4(0.8, 1.2, 0.31, 0.36) : kind == 3 ? vec4(0.35, 1.4, 0.2, 0.75) : vec4(0.36, 1.35, 0.23, 0.38);
		vec3 skin = kind == 0 ? vec3(1.0, 0.6, 0.38) : kind == 1 ? vec3(0.34, 0.71, 0.48) : kind == 2 ? vec3(0.48, 0.21, 0.71) : kind == 3 ? vec3(1.0, 0.57, 0.1) : vec3(0.52, 0.6, 0.75);
		float wave = sin(TIME * 8.0 * (0.8 + 0.4 * hash(id)) + id * 60.0);
		float up = UV.y * 3.0 - 0.45 * max(wave, 0.0);
		float aside = abs(fract(seat) - 0.5) * 1.37;
		if (up < 0.0 || up > size.y + size.w || aside > (up < size.y ? size.x : size.z)) {
			discard;
		}
		color = up < size.y ? color : skin;
	}
	ALBEDO = color * shade;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	// Cameras going off all over the stands.
	float flash = step(0.9985, hash(floor(TIME * 9.0) * 0.37 + cell * 1.7 + row * 31.0 + mine * 5.3));
	EMISSION = vec3(4.0) * flash;
}
