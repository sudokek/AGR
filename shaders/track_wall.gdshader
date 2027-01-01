shader_type spatial;
render_mode cull_disabled;
// The walls and tunnels of the road: the model's own picture, with the light that comes back
// off the world on it.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
// How much of that light gets here.
uniform float let_in = 1.0;
// The thin line along the railing, lime in the picture, has the color of the lamps along the road.
uniform vec3 line : source_color = vec3(0.6, 0.8, 0.1);
#include "res://shaders/bounced.gdshaderinc"
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
	float lime = smoothstep(0.1, 0.25, ALBEDO.g - ALBEDO.b) * smoothstep(0.0, 0.05, ALBEDO.g - ALBEDO.r * 0.9);
	ALBEDO = mix(ALBEDO, line, lime);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * bounced(world, normalize(FRONT_FACING ? world_normal : -world_normal)) * let_in;
}
