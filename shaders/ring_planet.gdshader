shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The planet in the middle of a ring that goes all the way round it (RingPlanet). Its colors are
// the globe's own, from corner to corner; this adds what shows from close by: coasts, clouds with
// their shadows, the star's glint on the sea, towns at night and the thin air at the edge.
// UV.x: 1 is plain ground, 0 shines by itself.

// Direction to the star, and which way the ring's middle line stands: a pole of the planet.
uniform vec3 star = vec3(0.0, 0.0, 1.0);
uniform vec3 pole = vec3(1.0, 0.0, 0.0);
uniform vec3 air : source_color = vec3(0.45, 0.75, 1.0);
uniform vec3 night : source_color = vec3(0.012, 0.03, 0.06);
// The light of the ring's own lamps on the ground below it.
uniform vec3 lamps : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 towns : source_color = vec3(1.0, 0.72, 0.38);
varying vec3 spot;
varying vec3 facing;
varying vec3 eye;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float cloudy(vec3 p, int rounds) {
	float sum = 0.0;
	float part = 0.5;
	for (int i = 0; i < rounds; i++) {
		sum += part * noise(p);
		p = p * 2.07 + 3.1;
		part *= 0.5;
	}
	return sum;
}

// How much cloud there is: long streaks along the way the planet turns, broken up.
float cover(vec3 p, float wind) {
	float swirl = noise(p * 2.6 + 5.0);
	return smoothstep(0.5, 0.68, cloudy(p * vec3(4.2, 8.5, 4.2) + swirl * 1.7 + vec3(wind, 0.0, wind * 0.6), 5));
}

float lights(vec3 p, float size, float share) {
	vec3 on = p * size;
	vec3 cell = floor(on);
	// Off the middle of its cell, so that they don't stand in rows.
	vec3 aside = (vec3(hash(cell + 5.0), hash(cell + 11.0), hash(cell + 17.0)) - 0.5) * 0.55;
	return step(1.0 - share, hash(cell)) * smoothstep(0.34, 0.08, length(fract(on) - 0.5 - aside)) * (0.25 + 0.75 * hash(cell + 3.0));
}

void vertex() {
	spot = normalize(VERTEX);
	facing = normalize(mat3(MODEL_MATRIX) * spot);
	eye = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 on = normalize(spot);
	vec3 up = normalize(facing);
	vec3 to_star = normalize(star);
	vec3 look = normalize(eye);
	float high = dot(up, to_star);
	float day = smoothstep(-0.12, 0.35, high);
	// Its own colors, with the coasts and the woods broken up a little.
	float rough = cloudy(on * 22.0, 4) - 0.47;
	float sea = smoothstep(-0.06, 0.06, COLOR.b - COLOR.g * 0.92 + rough * 0.22);
	float ice = smoothstep(0.5, 0.75, min(COLOR.r, COLOR.b));
	vec3 land = mix(COLOR.rgb, vec3(COLOR.g * 0.45, COLOR.g * 0.95, COLOR.g * 0.22), 0.45 * sea * step(COLOR.b, COLOR.g)) * (1.0 + rough * 1.1);
	vec3 water = vec3(0.02, 0.13, 0.27) * (1.0 + rough * 0.35) + vec3(0.0, 0.10, 0.11) * smoothstep(0.75, 0.0, sea);
	vec3 ground = mix(mix(land, water, sea * (1.0 - ice)), vec3(0.82, 0.87, 0.92), ice);
	vec3 color = ground * (0.06 + 1.05 * max(high, 0.0));
	color += vec3(1.0, 0.92, 0.75) * sea * (1.0 - ice) * pow(max(dot(reflect(look, up), to_star), 0.0), 60.0) * 0.9;
	// At night: a trace of blue, the ring's light below the ring, and towns on dry land.
	float dark = 1.0 - day;
	float below = exp(-pow(dot(up, normalize(pole)) / 0.34, 2.0));
	color += dark * (night + ground * lamps * 0.16 * below);
	// Bright towns here and there, and a few lights between them.
	float town = smoothstep(0.58, 0.74, noise(on * 15.0 + 4.0) * 0.7 + noise(on * 41.0) * 0.3);
	float lived = (0.05 + 0.95 * town) * (1.0 - sea) * (1.0 - ice);
	float shine = lights(on, 170.0, 0.6 * lived) + 0.8 * lights(on.yzx, 340.0, 0.8 * lived);
	// Clouds with their shadows, over the towns too.
	float wind = TIME * 0.004;
	float cloud = cover(on, wind);
	float shade = cover(normalize(on + vec3(0.012, 0.006, 0.0)), wind);
	color *= 1.0 - 0.4 * shade * day;
	color += dark * towns * shine * 1.5 * (1.0 - cloud * 0.85);
	color = mix(color, vec3(1.0, 0.99, 0.97) * (0.05 + 0.95 * day * (0.45 + 0.55 * max(high, 0.0))) + dark * lamps * 0.05 * below, cloud * 0.9);
	// Thin air, brightest at the edge on the day side.
	float edge = pow(clamp(1.0 + dot(up, look), 0.0, 1.0), 3.0);
	color = mix(color, air, edge * (0.12 + 0.75 * day));
	ALBEDO = color;
}
