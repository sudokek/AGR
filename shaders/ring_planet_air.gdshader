shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_front, blend_add, depth_draw_never;
// The glow of a planet's air outside its edge (RingPlanet), on the far side of a ball a little
// bigger than the planet: brightest where a line of sight just misses the ground.
uniform vec3 star = vec3(0.0, 0.0, 1.0);
uniform vec3 air : source_color = vec3(0.45, 0.75, 1.0);
// How wide the planet and this ball are (m).
uniform float ground = 1.0;
uniform float top = 1.04;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	vec3 to = NODE_POSITION_WORLD - CAMERA_POSITION_WORLD;
	vec3 miss = look * dot(to, look) - to;
	float high = clamp((length(miss) - ground) / (top - ground), 0.0, 1.0);
	float day = smoothstep(-0.35, 0.45, dot(normalize(miss), normalize(star)));
	ALBEDO = air * pow(1.0 - high, 3.0) * (0.06 + 0.7 * day);
}
