shader_type spatial;
// The floor of the garage: one calm color, smooth enough to mirror the lights.
uniform vec3 tint : source_color = vec3(0.35, 0.36, 0.38);
uniform float rough = 0.42;

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = rough;
	METALLIC = 0.1;
	SPECULAR = 0.5;
}
