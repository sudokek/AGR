shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
// The haze a lamp lights up on its way down. It is modelled as a cone from the origin along
// -z, 1 m long and 1 m wide at its end. UV.y is how far along it a point is.
instance uniform vec3 color : source_color = vec3(1.0, 0.95, 0.85);
instance uniform float strength = 0.2;
// Stage lights swing: how far (radians), how fast, and where in it they start.
instance uniform vec3 swing = vec3(0.0);
// Less where the air is really hazy, see PlaceHall.
uniform float share = 1.0;
varying float along;

void vertex() {
	along = UV.y;
	float turn = sin(TIME * swing.y + swing.z) * swing.x;
	float tilt = sin(TIME * swing.y * 0.73 + swing.z * 2.0) * swing.x * 0.4;
	vec3 lamp = MODEL_MATRIX[3].xyz;
	mat3 around = mat3(vec3(cos(turn), sin(turn), 0.0), vec3(-sin(turn), cos(turn), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 over = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(tilt), sin(tilt)), vec3(0.0, -sin(tilt), cos(tilt)));
	VERTEX = over * around * (VERTEX - lamp) + lamp;
	NORMAL = over * around * NORMAL;
}

void fragment() {
	// Brightest through its middle, and gone at its end and right at the camera.
	float edge = abs(dot(normalize(NORMAL), VIEW));
	float near = smoothstep(0.5, 5.0, -VERTEX.z);
	ALBEDO = color * strength * share * edge * edge * pow(clamp(1.0 - along, 0.0, 1.0), 1.7) * near;
	ALPHA = 1.0;
}
