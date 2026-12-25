shader_type spatial;
// Land, plants, rocks and buildings beside the track, painted on their faces.
// UV.x says what a face does: 1 plain, 0.75 water, 0.5 lit windows, 0.25 glows
// softly, 0 glows. UV.y is how much a point of the sea moves with the waves.
uniform float wet = 0.0;
uniform float snow = 0.0;
uniform float heat = 0.0;
// How much it sways in the wind, for trees. More in bad weather.
uniform float sway = 0.0;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (sway > 0.0) {
		vec2 root = MODEL_MATRIX[3].xz;
		float gust = TIME * 1.2 + root.x * 0.013 + root.y * 0.017;
		float lean = (sin(gust) + 0.4 * sin(gust * 2.7 + root.x)) * max(VERTEX.y, 0.0) * 0.022 * sway * (1.0 + wet);
		VERTEX.xz += vec2(lean, lean * 0.6 * sin(gust * 0.4));
	}
	if (UV.x > 0.6) {
		VERTEX.y += UV.y * (sin(world.x * 0.021 + TIME * 1.1) + sin(world.z * 0.027 - TIME * 0.9 + world.x * 0.008)) * (2.0 + 2.5 * wet);
	}
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec3 base = COLOR.rgb;
	ROUGHNESS = mix(0.85, 0.45, wet);
	SPECULAR = 0.3;
	if (UV.x > 0.6 && UV.x < 0.9) {
		// Flat facets that tilt with the waves.
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(facet, VIEW) < 0.0 ? -facet : facet;
		ROUGHNESS = 0.22;
		SPECULAR = 0.6;
	} else if (UV.x > 0.4 && UV.x < 0.6) {
		float across = abs(world_normal.x) > 0.5 ? world.z : world.x;
		vec2 cell = vec2(across / 6.0, world.y / 5.0);
		vec2 inside = fract(cell);
		float window = step(0.15, inside.x) * step(inside.x, 0.85) * step(0.3, inside.y) * step(inside.y, 0.75);
		float seed = hash(floor(cell));
		float lit = window * step(0.6, seed) * step(abs(world_normal.y), 0.5);
		lit *= 1.0 - smoothstep(0.3, 0.9, max(fwidth(cell.x), fwidth(cell.y)));
		EMISSION = mix(vec3(0.25, 0.75, 1.0), vec3(1.0, 0.35, 0.75), step(0.82, seed)) * lit * 0.8;
	} else if (UV.x < 0.1) {
		EMISSION = base * 1.7;
	} else if (UV.x < 0.4) {
		EMISSION = base * (0.35 + 0.5 * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0));
		ROUGHNESS = 0.25;
	}
	if (UV.x > 0.9) {
		base = mix(base, vec3(0.7, 0.76, 0.88), snow * smoothstep(0.35, 0.6, world_normal.y));
		base *= 1.0 - 0.25 * wet;
	}
	ALBEDO = base;
}
