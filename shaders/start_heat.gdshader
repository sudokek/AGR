shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The heat behind the engines at the start of a race, see RaceStart: it bends what is seen
// through it. Without air there is none, and it is gone.

uniform float now = -3.0;
uniform bool airless = false;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;

varying float much;
varying float own;

void vertex() {
	own = INSTANCE_CUSTOM.w * 20.0;
	much = airless ? 0.0 : smoothstep(-2.4, -0.2, now) * (1.0 - smoothstep(0.5, 1.6, now));
	vec4 middle = MODELVIEW_MATRIX * vec4(0.0, 1.5, 5.5, 1.0);
	much *= smoothstep(3.0, 9.0, -middle.z);
	middle.xy += VERTEX.xy * vec2(3.2, 2.1) * step(0.01, much);
	VERTEX = middle.xyz;
	POSITION = PROJECTION_MATRIX * middle;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float mask = smoothstep(1.0, 0.35, length(p)) * much;
	if (mask < 0.02) {
		discard;
	}
	vec2 q = p * vec2(5.0, 7.0) + own;
	vec2 bend = vec2(sin(q.y + now * 13.0) + sin(q.y * 2.3 - now * 19.0 + q.x), cos(q.x * 1.7 + q.y + now * 16.0));
	vec2 uv = SCREEN_UV + bend * vec2(0.075, 0.095) / max(-VERTEX.z, 4.0) * mask * 0.45;
	// What stands before it stays as it is.
	vec4 there = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depth, uv).r, 1.0);
	if (there.z / there.w > VERTEX.z) {
		uv = SCREEN_UV;
	}
	ALBEDO = textureLod(screen, uv, 0.0).rgb;
}
