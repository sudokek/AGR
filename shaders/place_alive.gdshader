shader_type spatial;
// Everything in a hall that lives or moves, moved here so that it costs the processor
// nothing. COLOR is the color of an instance's suit, and CUSTOM0 what its faces are painted
// with, see PlaceKit.live_mesh(). INSTANCE_CUSTOM: x how far it goes straight ahead (m, 0
// stays), y how fast (m/s), z where it is on its way (0 to 1), and w what it does: 0 stands or
// walks there and back, 1 cheers, 2 goes one way and starts over, -1 doesn't move at all.
// UV.x: 1 as painted, 0.75 in the suit's color, 0 glows, 0.25 glows in the suit's color, both
// UV.y bright. The alpha of the suit's color dims what glows.
// UV2: which leg or arm it is (-1 or 1), and how much of it swings.
varying vec3 paint;
varying float bright;
#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/gloss.gdshaderinc"
varying float still;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	paint = pow(CUSTOM0.rgb, vec3(2.2));
	if (UV.x > 0.6 && UV.x < 0.9) {
		paint *= pow(COLOR.rgb, vec3(2.0)) * 2.0;
	} else if (UV.x > 0.1 && UV.x < 0.4) {
		paint = pow(COLOR.rgb, vec3(2.2));
	}
	bright = UV.x < 0.5 ? UV.y * COLOR.a : 0.0;
	float own = MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 5.1;
	vec3 v = VERTEX;
	float far = INSTANCE_CUSTOM.x;
	if (far > 0.0) {
		float way = INSTANCE_CUSTOM.y * TIME / far;
		if (INSTANCE_CUSTOM.w > 1.5) {
			v.z -= fract(way + INSTANCE_CUSTOM.z) * far;
		} else {
			float at = fract(way * 0.5 + INSTANCE_CUSTOM.z) * 2.0;
			v.z += UV2.x * UV2.y * sin(TIME * 5.4 * INSTANCE_CUSTOM.y + own * 0.1) * 0.55;
			if (at > 1.0) {
				v.xz = -v.xz;
				NORMAL.xz = -NORMAL.xz;
			}
			v.z -= (at > 1.0 ? 2.0 - at : at) * far;
		}
	} else {
		v.x += 0.03 * v.y * sin(TIME * 0.7 + own) * step(-0.5, INSTANCE_CUSTOM.w);
		v.y += step(0.5, INSTANCE_CUSTOM.w) * max(0.0, sin(TIME * (5.0 + fract(own) * 2.0) + own)) * 0.22;
	}
	VERTEX = v;
	still = step(INSTANCE_CUSTOM.w, -0.5);
	world = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	ALBEDO = paint;
	EMISSION = paint * (bright + bounced(world, normalize(world_normal)));
	ROUGHNESS = 0.8;
	// The tops of the pads mirror the ships over them.
	if (gloss.w > 0.0 && still > 0.5 && bright <= 0.0 && normalize(world_normal).y > 0.9) {
		ROUGHNESS = 0.12;
		SPECULAR = 1.0;
	}
}
