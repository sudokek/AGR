shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The sky of the weather "Split sky", see SplitSky. All of it goes by the way a pixel looks, so it is
// as far away as the sky itself.
#include "res://shaders/split_sky.gdshaderinc"
uniform float there = 1.0;
// The plain sky, as the engine paints it, for when it has to go.
uniform vec3 top : source_color = vec3(0.1, 0.06, 0.2);
uniform vec3 horizon : source_color = vec3(0.3, 0.3, 0.5);
uniform vec3 land : source_color = vec3(0.2, 0.2, 0.3);
uniform float curve = 0.15;
// How much of the sky is gone in the haze, when there is a bank of it on the road, and its color.
uniform float veil = 0.0;
uniform vec3 mist : source_color = vec3(0.2, 0.2, 0.3);
varying vec3 way;

void vertex() {
	way = VERTEX;
	// Behind everything else.
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	vec3 plain = high < 0.0 ? land : mix(horizon, top, 1.0 - pow(1.0 - clamp(high / 90.0, 0.0, 1.0), 1.0 / curve));
	float off = off_seam(to, high);
	// Wide and dark at the horizon, narrow overhead.
	float wide = mix(16.0, 7.0, smoothstep(0.0, 60.0, high));
	vec3 color = mix(SEAM, half_sky(FIRE, high), smoothstep(0.0, wide, off));
	color = mix(color, half_sky(ICE, high), smoothstep(0.0, wide, -off));
	color = mix(split_foot(off, high), color, smoothstep(0.0, 5.0, high));
	ALBEDO = mix(mix(plain, color, there), mist, veil);
}
