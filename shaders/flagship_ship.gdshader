shader_type spatial;
render_mode fog_disabled;
// The touring ships outside the flagship's window, where the haze of the room doesn't reach.
// UV.x is as in scenery.gdshader: 1 plain, 0.25 glows softly, 0 glows. Faces with UV.y at the
// top take the color of whoever the ship belongs to.
instance uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec3 color = COLOR.rgb;
	if (UV.y < 0.5) {
		color *= tint.rgb;
	}
	ALBEDO = color;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	if (UV.x < 0.4) {
		EMISSION = color * (UV.x < 0.1 ? 2.2 : 0.9);
	}
}
