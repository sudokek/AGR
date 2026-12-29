shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The ring round the planet (RingArch), as its maps have it in their sky and as it lies round the
// planet's globe. UV is where on the picture of its land, COLOR what is painted plain: UV2.x is 1
// there. It has its own lamps, so it is as bright at night.

uniform sampler2D land : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 1: it hangs round whoever looks, its corners given from there, in planet radii.
uniform float in_sky = 1.0;
uniform vec3 sky_top : source_color = vec3(0.2, 0.4, 0.7);
uniform vec3 sky_low : source_color = vec3(0.7, 0.8, 0.8);
// 0 in a clear sky, 1 when the weather has closed it.
uniform float hidden = 0.0;
uniform float bright = 1.0;
// How much of it the planet's air hides, just over the horizon and high up.
uniform float air_low = 0.94;
uniform float air_high = 0.82;
// How much the air blurs what is small on it, in halvings of the picture.
uniform float soft = 3.5;
varying vec3 way;

void vertex() {
	if (in_sky > 0.5) {
		way = VERTEX;
		// Behind everything else, but its own parts in order.
		POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
		POSITION.z = POSITION.w * 0.000002 / max(length(VERTEX), 0.1);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	vec3 color = UV2.x > 0.5 ? COLOR.rgb : texture(land, UV, in_sky * soft).rgb;
	color *= bright;
	if (in_sky > 0.5) {
		float up = normalize(way).y;
		// The planet's own air, thicker lower down. It ends in it at the horizon.
		vec3 air = mix(sky_low, sky_top, smoothstep(0.0, 0.5, up));
		float thick = mix(air_low, air_high, smoothstep(0.03, 0.55, up));
		thick = mix(1.0, thick, smoothstep(-0.02, 0.07, up));
		// Mixed as the eye sees it, or it would shine through a dark sky far more than through a bright one.
		color = mix(sqrt(max(color, 0.0)), sqrt(max(air, 0.0)), 1.0 - (1.0 - thick) * (1.0 - hidden));
		color *= color;
	}
	ALBEDO = color;
}
