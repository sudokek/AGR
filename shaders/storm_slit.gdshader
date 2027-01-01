shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Layers of dirty smog over a dull glow along the horizon, see StormSlit. All of it goes by the way a pixel
// looks, so it is as far away as the sky itself.
uniform vec3 sun = vec3(-0.4, 0.15, -0.9);
uniform float there = 1.0;
// The sky's own colors, which also light the land.
uniform vec3 top : source_color = vec3(0.16, 0.11, 0.34);
uniform vec3 horizon : source_color = vec3(0.43, 0.25, 0.47);
uniform vec3 land : source_color = vec3(0.2, 0.15, 0.4);
uniform vec3 mist : source_color = vec3(0.23, 0.16, 0.41);
uniform vec3 slit : source_color = vec3(0.831, 0.776, 0.251);
uniform vec3 ember : source_color = vec3(0.941, 0.541, 0.204);
// The layers from the far one to the one overhead.
uniform vec3 far_cloud : source_color = vec3(0.431, 0.416, 0.118);
uniform vec3 mid_cloud : source_color = vec3(0.235, 0.227, 0.094);
uniform vec3 near_cloud : source_color = vec3(0.133, 0.122, 0.090);
varying vec3 way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// A jagged line round the sky, from 0 to 1: straight from one corner to the next, `many` of them.
float jagged(float round, float many, float dice) {
	float at = round * many;
	float i = floor(at);
	return mix(hash(vec2(mod(i, many), dice)), hash(vec2(mod(i + 1.0, many), dice)), fract(at));
}

// One layer of cloud over what is behind it: where it ends (degrees), how ragged, and its color,
// with a lit strip along its lower edge.
vec3 cloud(vec3 behind, float round, float high, float low, float rough, float many, float dice, vec3 color, vec3 lit, float strip) {
	float edge = low + rough * (jagged(round, many, dice) * 0.72 + jagged(round, many * 3.0, dice + 5.0) * 0.28);
	float over = high - edge;
	if (over < 0.0) {
		return behind;
	}
	// The strip has facets too: it gets thinner and thicker.
	float deep = strip * (0.25 + 1.5 * jagged(round, many * 2.0, dice + 9.0));
	return over < deep ? lit : color;
}

void vertex() {
	way = VERTEX;
	// Behind everything else.
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	float up = 1.0 - pow(1.0 - clamp(high / 90.0, 0.0, 1.0), 6.667);
	vec3 plain = mix(horizon, top, up);
	float round = atan(to.x, -to.z) / TAU + 0.5;
	float near = clamp(dot(normalize(to.xz), normalize(sun.xz)) * 0.5 + 0.5, 0.0, 1.0);
	near = pow(near, 6.0);
	vec3 color = mix(slit, ember, clamp(high / 9.0, 0.0, 1.0) * 0.3 + near * 0.3);
	vec3 glows = mix(far_cloud, slit, 0.38 + 0.2 * near);
	color = cloud(color, round, high, 2.8, 2.9, 26.0, 1.0, far_cloud, glows, 1.1);
	color = cloud(color, round, high, 7.5, 6.5, 17.0, 2.0, mid_cloud, mix(mid_cloud, far_cloud, 0.55 + 0.3 * near), 1.8);
	color = cloud(color, round, high, 17.0, 13.0, 11.0, 3.0, near_cloud, mix(near_cloud, mid_cloud, 0.6), 3.0);
	color = cloud(color, round, high, 36.0, 20.0, 7.0, 4.0, top, mix(top, near_cloud, 0.5), 6.0);
	color = to.y < 0.0 ? mix(land, mist, there) : mix(plain, color, there);
	ALBEDO = color;
}
