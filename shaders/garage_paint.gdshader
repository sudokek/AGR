shader_type spatial;
// Everything in the garage that isn't a ship or alive: one calm color to a face. UV.x: 1 is
// painted, 0 glows, 0.8 is painted and 0.5 glows in the color of whoever the place belongs to.
// UV.y: how smooth it is, or how brightly it glows. See GarageKit.
uniform vec3 tint : source_color = vec3(1.0, 0.55, 0.12);

#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/gloss.gdshaderinc"
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	if (UV.x > 0.25 && UV.x < 0.9) {
		color *= tint;
	}
	if (UV.x < 0.65) {
		ALBEDO = color * 0.4;
		EMISSION = color * UV.y;
	} else {
		ALBEDO = color;
		EMISSION = color * bounced(world, normalize(world_normal));
		ROUGHNESS = 0.92 - UV.y * 0.62;
		METALLIC = UV.y * 0.55;
		SPECULAR = 0.4;
		// What one could stand on, like the platform under the ship, is as smooth as the floor.
		if (gloss.w > 0.0 && world_normal.y > 0.9 && world.y > -0.5 && world.y < 1.6) {
			ROUGHNESS = min(ROUGHNESS, 0.24);
			SPECULAR = 0.8;
		}
	}
}
