shader_type spatial;
uniform vec3 wall : source_color = vec3(0.2, 0.21, 0.3);
#include "res://shaders/bounced.gdshaderinc"
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float across = abs(world_normal.x) > 0.5 ? world.z : world.x;
	vec2 cell = vec2(across / 7.0, world.y / 5.0);
	vec2 inside = fract(cell);
	float window = step(0.2, inside.x) * step(inside.x, 0.8) * step(0.3, inside.y) * step(inside.y, 0.75);
	float seed = hash(floor(cell));
	float lit = window * step(0.72, seed) * step(abs(world_normal.y), 0.5);
	lit *= 1.0 - smoothstep(0.3, 0.9, max(fwidth(cell.x), fwidth(cell.y)));
	ALBEDO = wall;
	EMISSION = mix(vec3(1.0, 0.55, 0.25), vec3(0.3, 0.6, 1.0), step(0.86, seed)) * lit * 0.8 + wall * bounced(world, normalize(world_normal));
	ROUGHNESS = 0.7;
}
