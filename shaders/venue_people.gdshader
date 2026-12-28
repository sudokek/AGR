shader_type spatial;
render_mode cull_disabled;
// The people of one section of the stands, bent to the road like the stands themselves. UV.x
// says what a face is, as in life.gdshader, UV.y whose it is, and UV2 where on the section that
// one stands: how far along, and how far out.
#include "res://shaders/venue.gdshaderinc"

instance uniform vec4 ends = vec4(0.0, 48.0, 0.0, 0.0);
instance uniform vec2 lift = vec2(0.0);

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	vec3 v = VERTEX;
	float id = UV.y;
	if (UV.x > 0.65 && UV.x < 0.75) {
		// A camera flash now and then.
		v.xz *= step(0.985, hash(floor(TIME * 9.0) + floor(id * 5000.0)));
	}
	float wave = sin(TIME * 8.0 * (0.8 + 0.4 * hash(id)) + id * 60.0);
	float up = v.y + 0.45 * max(wave, 0.0);
	vec3 foot = bent(ends, UV2.x, strip_at(lift, UV2.x) + UV2.y, up + mix(lift.x, lift.y, UV2.x));
	VERTEX = foot + bent_way(ends, UV2.x, vec3(1.0, 0.0, 0.0)) * v.x + bent_way(ends, UV2.x, vec3(0.0, 0.0, 1.0)) * v.z;
	NORMAL = bent_way(ends, UV2.x, NORMAL);
}

void fragment() {
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	ALBEDO = vec3(0.02);
	if (UV.x > 0.95) {
		ALBEDO = COLOR.rgb;
	} else if (UV.x > 0.85) {
		ROUGHNESS = 0.15;
	} else if (UV.x > 0.65) {
		EMISSION = vec3(6.0);
	} else if (UV.x > 0.4) {
		EMISSION = COLOR.rgb * (1.6 + 0.5 * sin(TIME * 3.0 + UV.y * 50.0));
	} else {
		EMISSION = vec3(0.15, 0.7, 1.0) * 2.0;
	}
}
