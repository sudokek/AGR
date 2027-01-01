shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The sky of a bitter cold day, its air full of ice crystals, see HaloSky: a low sun with a giant
// ring of light round it, a mock sun on each side, a pillar through it, and a pale band that goes all
// the way round the sky at the height of the sun. All of it goes by the way a pixel looks, so it is
// as far away as the sky itself.
uniform vec3 sun = vec3(0.14, 0.26, 0.95);
uniform float there = 1.0;
// The sky's own colors, which also light the land.
uniform vec3 top : source_color = vec3(0.3, 0.53, 0.7);
uniform vec3 horizon : source_color = vec3(0.95, 0.97, 0.98);
uniform vec3 land : source_color = vec3(0.7, 0.8, 0.9);
uniform vec3 mist : source_color = vec3(0.72, 0.82, 0.91);
uniform float curve = 0.15;
// How much of the plain sky the fog covers.
uniform float veil = 0.0;
// What is seen: near the horizon, right outside the ring, overhead, and inside the ring, where the air
// is darker than outside, as with real ones.
uniform vec3 pale : source_color = vec3(0.62, 0.8, 0.95);
uniform vec3 glow : source_color = vec3(0.72, 0.86, 0.98);
uniform vec3 heaven : source_color = vec3(0.2, 0.43, 0.64);
uniform vec3 deep : source_color = vec3(0.19, 0.4, 0.59);
uniform vec3 light : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 cold : source_color = vec3(0.88, 0.94, 1.0);
uniform vec3 gold : source_color = vec3(1.0, 0.87, 0.62);
// How far the ring is from the sun and how wide it is, and how far the faint one outside it is (degrees).
uniform float ring = 36.0;
uniform float wide = 4.2;
uniform float outer = 66.0;
varying vec3 way;

void vertex() {
	way = VERTEX;
	// Behind everything else.
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

// A soft round light: 1 in its middle.
float spot(vec2 off, float size) {
	return exp(-dot(off, off) / size);
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	float sun_high = degrees(asin(sun.y));
	float off = degrees(acos(clamp(dot(to, sun), -1.0, 1.0)));
	// How far round the sky from the sun, -180 to 180.
	float round_it = degrees(atan(to.x * sun.z - to.z * sun.x, to.x * sun.x + to.z * sun.z));

	// The plain sky, just as the engine paints it from the same two colors, and the fog over it.
	vec3 plain = mix(horizon, top, 1.0 - pow(1.0 - clamp(high / 90.0, 0.0, 1.0), 1.0 / curve));
	plain = mix(plain, mist, veil);
	vec3 color = mix(horizon, pale, smoothstep(1.0, 15.0, high));
	color = mix(color, heaven, smoothstep(8.0, 62.0, high));

	// Inside the ring it is darker, and right outside it the lightest. It gets lighter toward the sun
	// and the land, or the inside would look like a planet and not like sky.
	float inside = 1.0 - smoothstep(ring - 0.35, ring + 0.15, off);
	color = mix(color, deep, inside * 0.85 * smoothstep(-4.0, 34.0, high));
	color = mix(color, glow, 0.75 * inside * exp(-off * off / 420.0));
	color = mix(color, glow, 0.6 * (1.0 - inside) * (1.0 - smoothstep(ring, ring + 26.0, off)));

	// The band round the whole sky, with a bright spot to each side and one across from the sun.
	float from_band = high - sun_high;
	float far_round = abs(round_it);
	color = mix(color, cold, 0.55 * exp(-from_band * from_band / 1.1) * smoothstep(3.0, 12.0, far_round) * mix(1.0, 0.7, smoothstep(40.0, 90.0, far_round)));
	color = mix(color, light, 0.85 * spot(vec2(far_round - 120.0, from_band * 1.4), 12.0));
	color = mix(color, light, 0.85 * spot(vec2(far_round - 180.0, from_band), 22.0));

	// The ring: a sharp inner edge, and to the outside it gets fainter bit by bit, as light does. The
	// faint one outside it is made the same way.
	float across = (off - ring) / wide;
	float band = smoothstep(-0.08, 0.02, across) * exp(-pow(max(across - 0.3, 0.0), 1.5) * 1.5);
	color = mix(color, mix(mix(gold, light, smoothstep(0.0, 0.4, across)), cold, smoothstep(0.45, 1.0, across)) * 1.08, 0.95 * band);
	across = (off - outer) / 3.0;
	color = mix(color, cold, 0.36 * smoothstep(-0.25, 0.15, across) * exp(-pow(max(across - 0.15, 0.0), 1.5) * 1.2));

	// The pillar, and the glow round the sun.
	float beside = far_round * cos(radians(high));
	color = mix(color, light, 0.8 * (1.0 - smoothstep(0.4, 2.2, beside)) * (1.0 - smoothstep(4.0, 30.0, abs(from_band))));
	color = mix(color, gold, 0.5 * exp(-off * off / 150.0));
	color = mix(color, light * 1.1, 0.9 * exp(-off * off / 40.0));
	color = mix(color, vec3(1.9, 1.85, 1.7), 1.0 - smoothstep(3.2, 3.5, off));

	// The mock suns: on the ring, each with a tail away from the sun.
	vec2 mock = vec2(far_round * cos(radians(sun_high)) - ring - 1.4, from_band);
	color = mix(color, light, 0.85 * step(0.0, mock.x) * exp(-mock.x * mock.x / 150.0 - mock.y * mock.y / (1.5 + 0.25 * max(mock.x, 0.0))));
	color = mix(color, gold, 0.8 * spot(mock, 18.0));
	color = mix(color, vec3(1.7, 1.6, 1.4), spot(mock * vec2(1.0, 0.75), 2.6));

	// It all stands in the haze over the land.
	color = mix(color, horizon, 1.0 - smoothstep(-1.0, 7.0, high));
	ALBEDO = mix(plain, color, there);
	if (high < -1.0) {
		ALBEDO = mix(mix(land, mist, veil), mix(horizon, mist, 1.0 - smoothstep(-7.0, -1.0, high)), there);
	}
}
