shader_type spatial;
render_mode fog_disabled;
// Ships seen from the transport's window, where the haze of the hold doesn't reach. UV.x is as in
// scenery.gdshader: below 0.1 a face glows, below 0.4 softly. UV.y 0 takes the team's color.
instance uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec3 color = COLOR.rgb;
	if (UV.y < 0.5) {
		color *= tint.rgb;
	}
	ALBEDO = color;
	ROUGHNESS = 0.6;
	METALLIC = 0.1;
	if (UV.x < 0.1) {
		EMISSION = color * 2.2;
	} else if (UV.x < 0.4) {
		EMISSION = color * 0.9;
	}
}
