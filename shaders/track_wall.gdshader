shader_type spatial;
render_mode cull_disabled;
// The walls and tunnels of the road: the model's own picture, with the light that comes back
// off the world on it.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
// How much of that light gets here.
uniform float let_in = 1.0;
#include "res://shaders/bounced.gdshaderinc"
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * bounced(world, normalize(FRONT_FACING ? world_normal : -world_normal)) * let_in;
}
