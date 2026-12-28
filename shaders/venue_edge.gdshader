shader_type spatial;
render_mode cull_disabled;
// The first metres of the strip beside a road (Track._build_strips), mown in the same bands as
// the rest of it, see venue.gdshader. UV is metres across the road and along it.

uniform vec3 ground_a : source_color = vec3(0.25, 0.48, 0.2);
uniform vec3 ground_b : source_color = vec3(0.3, 0.55, 0.25);
uniform float section = 48.0;

void fragment() {
	// A section on the right runs the other way.
	float along = fract(UV.y / section) * -sign(UV.x);
	ALBEDO = mix(ground_a, ground_b, step(0.5, fract(along * 2.0)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.25;
}
