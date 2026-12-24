shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Bends whatever is far away, as hot air over a road does. Close things, the ship
// above all, stay sharp.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform float strength = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float metres(vec2 uv, mat4 inv_projection) {
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	return -view.z / view.w;
}

void fragment() {
	float away = metres(SCREEN_UV, INV_PROJECTION_MATRIX);
	float much = smoothstep(35.0, 220.0, away) * (1.0 - 0.6 * smoothstep(900.0, 3000.0, away)) * strength;
	if (much < 0.01) {
		discard;
	}
	vec2 p = SCREEN_UV * vec2(38.0, 90.0);
	vec2 bend = vec2(sin(p.y + TIME * 7.0) + sin(p.y * 2.3 - TIME * 11.0 + p.x), cos(p.x * 1.7 + p.y + TIME * 9.0));
	vec2 uv = SCREEN_UV + bend * vec2(0.0007, 0.0011) * much;
	// Don't smear the ship into the background next to it.
	if (metres(uv, INV_PROJECTION_MATRIX) < 35.0) {
		uv = SCREEN_UV;
	}
	ALBEDO = texture(screen, uv).rgb;
}
