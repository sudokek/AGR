shader_type spatial;
render_mode cull_disabled;
// The underside of the road, as Track draws it, with the same hole in it as the road's
// surface has. See track_surface.gdshader.
uniform vec3 color : source_color = vec3(0.09, 0.1, 0.14);
uniform vec4 hole = vec4(0.0);
uniform vec2 rim[16];
uniform bool gone = false;

void fragment() {
	if (gone && UV.x > hole.x && UV.x < hole.y && UV.y > hole.z && UV.y < hole.w) {
		bool inside = false;
		for (int i = 0; i < 16; i++) {
			vec2 a = rim[i];
			vec2 b = rim[(i + 1) % 16];
			if ((a.y > UV.y) != (b.y > UV.y) && UV.x < (b.x - a.x) * (UV.y - a.y) / (b.y - a.y) + a.x) {
				inside = !inside;
			}
		}
		if (inside) {
			discard;
		}
	}
	ALBEDO = color;
	METALLIC = 0.4;
	ROUGHNESS = 0.5;
}
