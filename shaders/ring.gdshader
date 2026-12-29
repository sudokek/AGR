shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, fog_disabled;
// Everything on the ring world (RingWorld). Its star shines from one side for good, so half of
// the ring lies in the night, and so does what lies in the shadow of the planet in its middle.
// Every spot goes by its own time of day, however far it is. The lamps along both walls light
// the land all the way round.
// UV.x says what a face is: 1 painted, 0.99 a cloud, 0.97 the land, 0.9 floors with windows, 0.75 water,
// 0.65 the plates of the ring's own walls, 0.5 a deck, 0.25 glows softly, 0 glows. The land and
// the water have openings in them. UV2 is where on it, in metres. Boxes of any size leave it
// out (UV.y 0) and count from their middle.

uniform float radius = 4030.0;
uniform vec3 star = vec3(0.55, 0.58, -0.6);
uniform vec3 star_color : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 sky_light : source_color = vec3(0.42, 0.55, 0.7);
uniform vec3 night_light : source_color = vec3(0.26, 0.33, 0.52);
// The ring's own lamps: what they give from all round, and straight from the walls.
uniform vec3 lamp_soft : source_color = vec3(0.45, 0.46, 0.54);
uniform vec3 lamps : source_color = vec3(1.0, 0.9, 0.7);
// Where the ring's middle line is, how far out the lamps stand, and how high.
uniform float middle = 0.0;
uniform float lamps_at = 1160.0;
uniform float lamps_high = 210.0;
// How wide the planet is, as a share of the ring.
uniform float planet = 0.6667;
uniform float hull = 64.0;
uniform float hops = 0.0;
uniform float spins = 0.0;
// Water that moves up and down beside a road, as high as COLOR.a says (m). UV.y counts from the road.
uniform float swell = 0.0;
uniform int opening_count = 0;
uniform vec4 openings[24];
uniform float opening_wide[24];
varying vec3 metres;
varying vec3 face;
varying vec3 place;
varying float day;
varying float inside;
varying flat vec3 plain;
varying float rise;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	metres = VERTEX * size;
	face = NORMAL;
	plain = COLOR.rgb;
	float mine = INSTANCE_CUSTOM.x;
	if (hops > 0.0) {
		VERTEX.y += hops * max(sin(TIME * (4.0 + 3.0 * fract(mine * 7.3)) + mine * 60.0), 0.0) / size.y;
	}
	if (spins != 0.0) {
		float a = spins * TIME + mine * 6.0;
		VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
		NORMAL.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.xy;
	}
	if (swell > 0.0) {
		vec2 on = UV2;
		float wave = sin(on.x * 0.071 + on.y * 0.035 + TIME * 1.1) * 0.5 + sin(on.y * 0.093 - on.x * 0.028 + TIME * 1.5) * 0.3 + sin(on.x * 0.19 - on.y * 0.13 - TIME * 2.1) * 0.2;
		rise = wave;
		VERTEX += normalize(vec3(0.0, radius - VERTEX.y, -VERTEX.z)) * wave * COLOR.a;
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 to = vec2(radius - place.y, -place.z);
	float far = length(to);
	float high = dot(to / max(far, 0.01), star.yz);
	// Under the ring it is the other way round.
	inside = far - radius > hull - 8.0 ? 0.0 : 1.0;
	day = smoothstep(-0.02, 0.16, inside > 0.5 ? high : -high);
	if (inside > 0.5 && high > 0.0) {
		// The planet stands between here and the star.
		vec3 out_here = vec3(place.x - middle, place.y - radius, place.z);
		float along = dot(out_here, star);
		day *= smoothstep(planet - 0.02, planet + 0.035, sqrt(max(dot(out_here, out_here) - along * along, 0.0)) / radius);
	}
}

bool is_open(vec2 at) {
	for (int i = 0; i < opening_count; i++) {
		vec2 off = at - openings[i].xy;
		float once = 6.2831853 * radius;
		off.x -= once * round(off.x / once);
		float half_long = length(openings[i].zw);
		vec2 way = openings[i].zw / half_long;
		if (abs(dot(off, way)) < half_long && abs(dot(off, vec2(-way.y, way.x))) < opening_wide[i]) {
			return true;
		}
	}
	return false;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float kind = UV.x;
	float glow = 0.0;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	vec3 shine = vec3(0.0);
	float night = 1.0 - day;
	vec2 at = UV.y > 0.5 ? UV2 : vec2(abs(face.x) > 0.5 ? metres.z : metres.x, metres.y);
	if (kind > 0.95) {
		if (kind < 0.985) {
			if (is_open(UV2)) {
				discard;
			}
			// Flat faces, each in one color, with a little life in it from nearby.
			base = plain;
			NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			NORMAL *= sign(dot(NORMAL, VIEW));
			float near = 1.0 - smoothstep(200.0, 1400.0, -VERTEX.z);
			base *= 1.0 + (noise(UV2 * 0.11) - 0.5) * 0.28 * near;
		}
	} else if (kind > 0.85) {
		if (UV.y > 0.5 || abs(face.y) < 0.5) {
			vec2 cell = at / vec2(4.4, 3.8);
			vec2 f = fract(cell);
			float far = smoothstep(0.3, 0.8, max(fwidth(cell.x), fwidth(cell.y)));
			float glass = step(0.4, f.y) * step(0.12, f.x);
			float seed = hash(floor(cell) + 3.0);
			float lit = step(mix(0.96, 0.6, night), seed) * glass;
			vec3 pane = mix(vec3(0.05, 0.15, 0.24), vec3(0.1, 0.26, 0.36), hash(floor(cell) + 9.0));
			base = mix(mix(base, pane, glass), base * 0.5 + vec3(0.03, 0.08, 0.11), far);
			vec3 warm = mix(vec3(1.0, 0.66, 0.32), vec3(0.7, 0.86, 1.0), step(0.8, hash(floor(cell) + 21.0)));
			// From afar the windows are blocks of light, so that a town still sparkles.
			float block = pow(hash(floor(at / vec2(17.6, 15.2)) + 5.0), 3.0);
			shine = mix(warm * lit, vec3(1.0, 0.72, 0.42) * block * 0.5 * night, far) * mix(0.5, 1.5, night);
			ROUGHNESS = mix(0.8, 0.25, glass * (1.0 - far));
		}
	} else if (kind > 0.7) {
		if (is_open(UV2)) {
			discard;
		}
		float near = 1.0 - smoothstep(300.0, 2200.0, -VERTEX.z);
		float wave = noise(UV2 * 0.045 + TIME * vec2(0.5, 0.3)) + noise(UV2 * 0.11 - TIME * vec2(0.4, 0.7)) * 0.6;
		base = mix(base, base * 1.35 + 0.05, smoothstep(0.75, 1.3, wave) * near);
		base = mix(base, vec3(0.9, 0.96, 1.0), smoothstep(1.28, 1.36, wave) * 0.7 * near);
		if (swell > 0.0) {
			// Its slopes, white crests, and foam where it meets the road.
			NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			NORMAL *= sign(dot(NORMAL, VIEW));
			float beside = (UV.y - 1.0) * 100.0;
			float torn = noise(UV2 * 0.35 + TIME * vec2(0.6, -0.4)) + noise(UV2 * 0.9 - TIME * 0.5) * 0.5;
			base *= 0.86 + 0.3 * smoothstep(-0.6, 0.9, rise);
			float foam = smoothstep(0.5, 0.75, rise + (torn - 0.75) * 0.6) * smoothstep(0.5, 1.0, COLOR.a);
			foam = max(foam, smoothstep(0.55, 0.8, torn + 0.55 - beside / 9.0));
			base = mix(base, vec3(0.88, 0.95, 0.98), foam * 0.85);
		}
		ROUGHNESS = 0.16;
		SPECULAR = 0.7;
	} else if (kind > 0.6) {
		// Great plates with seams between them, and rows of small lights.
		vec2 cell = at / vec2(46.0, 23.0);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 f = fract(cell);
		vec2 thin = max(fwidth(cell), vec2(0.0001));
		float far = smoothstep(0.1, 0.5, max(thin.x, thin.y));
		base *= mix(0.88 + 0.2 * hash(floor(cell)), 0.98, far);
		base *= mix(1.0 - 0.45 * max(step(f.x, 0.02), step(f.y, 0.04)), 0.98, far);
		vec2 bead = fract(at / vec2(11.5, 46.0)) - 0.5;
		shine = vec3(1.0, 0.78, 0.5) * step(abs(bead.x), 0.1) * step(abs(bead.y), 0.02) * (1.0 - far) * night * 1.6;
	} else if (kind > 0.45) {
		vec2 plank = UV2 / vec2(3.0, 12.0);
		float far = smoothstep(0.25, 0.8, fwidth(plank.x));
		base *= mix(0.9 + 0.16 * hash(floor(plank)) - 0.2 * step(fract(plank.x), 0.05), 0.97, far);
	} else if (kind > 0.1) {
		shine = base * mix(0.25, 0.9, night);
	} else {
		shine = base * 1.9;
	}
	// The air of the ring: bright by day, nearly none by night.
	float far = length(VERTEX);
	float air = (1.0 - exp(-far / (radius * 2.233))) * 0.72;
	vec3 haze = mix(vec3(0.05, 0.065, 0.1), vec3(0.5, 0.66, 0.84), day);
	vec3 around = mix(mix(night_light, lamp_soft, inside), sky_light, day);
	if (inside > 0.5) {
		// From the lamps on both walls, weaker where the star shines.
		vec3 normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 up = vec2(radius - place.y, -place.z);
		float high = radius - length(up);
		up /= length(up);
		float over = dot(normal.yz, up);
		for (float side = -1.0; side < 2.0; side += 2.0) {
			vec2 to = vec2(side * lamps_at - (place.x - middle), lamps_high - high);
			float away = length(to);
			around += lamps * max((normal.x * to.x + over * to.y) / away * 0.7 + 0.3, 0.0) * (1.0 - 0.8 * day) * 0.42 / (1.0 + away * away / 640000.0);
		}
	}
	if (kind > 0.985 && kind < 0.995) {
		// A cloud, dim at night.
		around = mix(vec3(0.045, 0.05, 0.075), vec3(0.62, 0.7, 0.8), day);
	}
	ALBEDO = base * (1.0 - air);
	EMISSION = (base * around + shine) * (1.0 - air) + haze * air;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		// The real light fades as the camera goes into the night. What is lit elsewhere stays lit.
		float lit = clamp(dot(NORMAL, normalize((VIEW_MATRIX * vec4(star, 0.0)).xyz)), 0.0, 1.0);
		DIFFUSE_LIGHT += lit * ATTENUATION * star_color * day * 1.05;
		vec3 half_way = normalize(normalize((VIEW_MATRIX * vec4(star, 0.0)).xyz) + VIEW);
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, half_way), 0.0, 1.0), mix(160.0, 6.0, ROUGHNESS)) * (1.0 - ROUGHNESS) * ATTENUATION * star_color * day * SPECULAR_AMOUNT;
	} else {
		DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
