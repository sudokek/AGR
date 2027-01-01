shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_add;
// The light of the giant night flower in the air round it, see NightFlower: one flat picture that
// always looks at the camera, far behind all that stands on the land.
uniform vec3 middle = vec3(0.0, 2200.0, -4600.0);
// How far it reaches (m).
uniform float reach = 5200.0;
uniform float there = 1.0;
uniform vec3 tint : source_color = vec3(0.5, 0.27, 0.92);

void vertex() {
	UV = VERTEX.xy;
	vec3 to = middle - CAMERA_POSITION_WORLD;
	vec3 side = normalize(cross(to, vec3(0.0, 1.0, 0.0)));
	vec3 up = normalize(cross(side, to));
	vec3 at = middle + (side * VERTEX.x + up * VERTEX.y) * reach;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
	POSITION.z = POSITION.w * 0.0000001;
}

void fragment() {
	float away = clamp(1.0 - length(UV), 0.0, 1.0);
	ALBEDO = tint * 0.27 * away * away * away * there;
}
