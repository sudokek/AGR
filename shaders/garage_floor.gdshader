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
