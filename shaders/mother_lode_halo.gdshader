shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled;
// The light round the mother lode, see MotherLode: one flat picture that always faces the camera,
// brightest in the middle, with a few wide and soft beams that turn very slowly.
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.28);
uniform vec3 outside : source_color = vec3(0.62, 0.44, 0.2);
uniform float wide = 3200.0;
uniform float strong = 0.75;
// It only lies on what is this far behind the middle of the lode (m), more and more: so the crystals
// and all in front of them stay clear, and no wall cuts it off.
uniform vec2 behind = vec2(-300.0, 900.0);
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
// How much thicker than usual the air is, as in a fog bank.
uniform float mist = 0.0;
varying flat float away;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 way = normalize(middle - CAMERA_POSITION_WORLD);
	vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	away = distance(middle, CAMERA_POSITION_WORLD);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(middle + (side * VERTEX.x + cross(side, way) * VERTEX.y) * wide, 1.0)).xyz;
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float out_at = length(at);
	float turn = atan(at.y, at.x);
	float beams = 0.5 + 0.28 * sin(turn * 5.0 + TIME * 0.05 + 1.0) + 0.22 * sin(turn * 8.0 - TIME * 0.035);
	float glow = exp(-out_at * 3.4) + 0.16 * beams * exp(-out_at * 1.6);
	ALBEDO = mix(outside, gold, clamp(glow * 1.3, 0.0, 1.0));
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float rock = length(there.xyz / max(there.w, 0.000001));
	ALPHA = min(glow * strong, 0.8) * smoothstep(1.0, 0.55, out_at) * smoothstep(behind.x, behind.y, rock - away) * exp(-away * mist);
}
