shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// The beam of the burst reactor and the light round it, see Reactor: one picture through the middle
// of the tower, so that its wall stands in front of it. It turns to the camera, but never leans.
#include "res://shaders/far_depth.gdshaderinc"
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.16, 0.14, 0.16);
uniform vec3 glow : source_color = vec3(0.25, 0.72, 0.69);
uniform vec3 hot : source_color = vec3(0.78, 0.96, 1.0);
varying vec2 at;

void vertex() {
	at = VERTEX.xy;
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 way = normalize(CAMERA_POSITION_WORLD.xz - foot.xz);
	vec3 world = foot + vec3(way.y, 0.0, -way.x) * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = far_position(PROJECTION_MATRIX, VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	float side = abs(at.x);
	// It gets a little wider and weaker on its way up.
	float wide = 115.0 + max(at.y, 0.0) * 0.008;
	float soft = max(fwidth(at.x), 14.0);
	float beam = 1.0 - smoothstep(wide - soft, wide + soft, side);
	float up = 1.0 - smoothstep(6000.0, 21000.0, at.y);
	vec3 light = hot * beam * 1.5 * up;
	light += mix(glow, hot, 0.4) * exp(-side / 400.0) * 0.4 * up;
	// The light round the tower, widest low down.
	float round_it = length(vec2(at.x, (at.y - 1900.0) * 0.8));
	light += glow * (exp(-round_it / 2100.0) * 0.45) * (1.0 - smoothstep(3300.0, 6400.0, round_it));
	// Too little to be seen, but it keeps the dark from showing in steps.
	float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	ALBEDO = max(light + dither / 255.0, vec3(0.0)) * there;
}
