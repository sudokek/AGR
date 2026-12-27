shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A beam of light that sweeps round slowly. It is modelled as a cone from the origin along
// -z. UV.y is how far along it a point is. INSTANCE_CUSTOM: where in its round it starts,
// how fast it goes round (radians per second), how far it swings (radians, 0 all the way),
// and how steeply it looks up (radians).
uniform vec3 color : source_color = vec3(1.0, 0.94, 0.78);
uniform float strength = 0.3;
varying float along;
varying vec3 out_there;

void vertex() {
	float turn = INSTANCE_CUSTOM.x * TAU;
	turn = INSTANCE_CUSTOM.z > 0.0 ? sin(TIME * INSTANCE_CUSTOM.y + turn) * INSTANCE_CUSTOM.z : turn + TIME * INSTANCE_CUSTOM.y;
	float tilt = INSTANCE_CUSTOM.w + 0.05 * sin(TIME * 0.31 + INSTANCE_CUSTOM.x * 40.0);
	mat3 up = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(tilt), sin(tilt)), vec3(0.0, -sin(tilt), cos(tilt)));
	mat3 around = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
	VERTEX = around * up * VERTEX;
	NORMAL = around * up * NORMAL;
	along = UV.y;
	out_there = NORMAL;
}

void fragment() {
	// Brightest through the middle, and gone at its end.
	float edge = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = color * strength * edge * edge * pow(clamp(1.0 - along, 0.0, 1.0), 1.6);
	ALPHA = 1.0;
}
