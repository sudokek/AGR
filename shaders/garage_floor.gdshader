shader_type spatial;
// The floor of the garage: one calm color, smooth enough to mirror the lights.
uniform vec3 tint : source_color = vec3(0.35, 0.36, 0.38);
uniform float rough = 0.42;

#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/gloss.gdshaderinc"
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	ALBEDO = tint;
	EMISSION = tint * bounced(world, normalize(world_normal));
	ROUGHNESS = gloss.w > 0.0 ? rough * 0.45 : rough;
	METALLIC = 0.1;
	SPECULAR = gloss.w > 0.0 ? 0.9 : 0.5;
}

// The lamps shine on it as softly as ever, however well it mirrors. They would be bright spots on
// it otherwise. This is what the engine does by itself (GGX), with the roughness from before the
// shine.
void light() {
	float across = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float seen_from = max(dot(NORMAL, VIEW), 0.0001);
	DIFFUSE_LIGHT += across * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_way = normalize(VIEW + LIGHT);
	float a = rough * rough;
	float to_half = clamp(dot(NORMAL, half_way), 0.0, 1.0);
	float spread = a / (1.0 + (a * a - 1.0) * to_half * to_half);
	float seen = 0.5 / max(mix(2.0 * across * seen_from, across + seen_from, a), 0.0001);
	float slant = pow(1.0 - clamp(dot(LIGHT, half_way), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += across * spread * spread / PI * seen * mix(0.04, 1.0, slant) * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
