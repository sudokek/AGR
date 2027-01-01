shader_type spatial;
// A soft edge of light round a part that isn't on the ship yet.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.78, 0.3);
// How much of it lies on the whole part too, as on flat panels no edge shows.
uniform float fill = 0.0;

void fragment() {
	float edge = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	ALBEDO = color * (edge * 0.55 + fill) * (0.8 + 0.2 * sin(TIME * 3.0));
}
