shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The sky of the hurricane, see GreatWaves: clouds that race over from the horizon, nearly black, and
// one narrow tear in them low down, where the light gets in.
uniform vec3 tear = vec3(0.7, 0.3, 0.6);
uniform float there = 1.0;
uniform float flash = 0.0;
// How much of the sky is gone in the fog, when there is a bank of it on the road.
uniform float veil = 0.0;
uniform vec3 mist : source_color = vec3(0.1, 0.25, 0.26);
uniform vec3 top : source_color = vec3(0.04, 0.06, 0.11);
uniform vec3 horizon : source_color = vec3(0.18, 0.37, 0.37);
uniform vec3 land : source_color = vec3(0.1, 0.2, 0.2);
uniform vec3 cloud : source_color = vec3(0.1, 0.17, 0.21);
uniform vec3 gold : source_color = vec3(0.95, 0.77, 0.42);
uniform vec3 heart : source_color = vec3(1.0, 0.87, 0.6);
uniform vec3 ember : source_color = vec3(0.56, 0.38, 0.25);
varying vec3 way;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + 1.0), at.x), at.y);
}

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

void fragment() {
	vec3 to = normalize(way);
	float up = 1.0 - pow(1.0 - clamp(to.y, 0.0, 1.0), 5.0);
	vec3 plain = mix(horizon, top, up);

	// The clouds lie on a ceiling, so they run together toward the tear.
	vec2 ahead = normalize(tear.xz);
	vec2 flat_way = vec2(dot(to.xz, vec2(-ahead.y, ahead.x)), dot(to.xz, ahead));
	vec2 at = flat_way / (max(to.y, 0.0) + 0.16);
	vec2 drawn = vec2(at.x * 1.5 + 0.9 * noise(at * 1.1 + vec2(0.0, TIME * 0.05)), at.y * 0.95 + TIME * 0.06);
	float torn = noise(drawn) * 0.62 + noise(drawn * vec2(2.3, 2.1) + 7.0) * 0.38;
	float steps = torn * 5.0;
	torn = (floor(steps) + smoothstep(0.75, 1.0, fract(steps))) / 5.0;
	vec3 color = mix(plain, cloud, smoothstep(0.3, 0.85, torn) * smoothstep(0.02, 0.25, to.y) * 0.8);

	// The tear: a strip along the horizon that opens up into the hollow of the wave. The clouds lie
	// across it in long, flat layers, and those next to it catch its light.
	float front = dot(to, normalize(tear));
	float side = degrees(atan(flat_way.x, flat_way.y));
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	// Each layer ends somewhere else.
	float here = side + (noise(vec2(high * 0.5, 1.7)) - 0.5) * 20.0;
	float edge = 0.1 + (6.5 + 17.5 * exp(-pow(abs(here - 13.0) / 19.0, 4.0))) * (1.0 - smoothstep(16.0, 44.0, abs(here - 4.0)));
	float layers = noise(vec2(side * 0.028, high * 0.38 - side * 0.02 + 3.0)) * 0.72 + noise(vec2(side * 0.07, high * 1.0 - side * 0.04)) * 0.28;
	float open = 1.0 - high / edge + (layers - 0.5) * 1.5 * (1.0 - 0.6 * smoothstep(0.8, 1.2, high / edge));
	float glow = pow(clamp(front, 0.0, 1.0), 11.0) * (1.0 - smoothstep(12.0, 50.0, high));
	color = mix(color, ember, 0.6 * glow * (0.45 + 0.55 * torn));
	color = mix(color, ember * 1.15, smoothstep(-0.2, -0.17, open) * step(1.0, edge));
	vec3 light = mix(heart, gold, smoothstep(1.0, 11.0, high));
	light = mix(gold * 0.82, light, smoothstep(0.24, 0.27, open));
	float day = smoothstep(-0.015, 0.015, open) * step(1.0, edge);
	color = mix(color, light, day);

	plain = mix(plain, mist, veil);
	color = mix(plain, color, there);
	// Lightning lights up the clouds, and not the light behind them.
	color *= 1.0 + flash * 5.0 * (1.0 - 0.95 * day * there);
	color = to.y < 0.0 ? mix(plain, land, smoothstep(0.0, -0.05, to.y)) : color;
	ALBEDO = color;
}
