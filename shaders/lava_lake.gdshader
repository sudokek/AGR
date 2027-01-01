shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The lake of lava, see LavaLake. It stays round the camera. Dark plates of crust drift on it, with
// bright seams between them, and long currents of open lava wind through them.
uniform float level = -12.0;
// How much of it is to be seen in the air there, 0 to 1. The color it fades into far off, and that
// of the air where it is thick.
uniform float there = 1.0;
uniform vec3 horizon : source_color = vec3(0.6, 0.2, 0.1);
uniform vec3 mist : source_color = vec3(0.2, 0.08, 0.07);
uniform vec3 crust : source_color = vec3(0.075, 0.06, 0.09);
uniform vec3 red : source_color = vec3(0.6, 0.1, 0.03);
uniform vec3 orange : source_color = vec3(1.0, 0.39, 0.06);
uniform vec3 white : source_color = vec3(1.0, 0.9, 0.55);
// How wide a plate is (m).
uniform float plate = 210.0;
// And a raft of crust on the open lava.
uniform float raft = 52.0;
varying vec3 world;

vec2 dice(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i).x, dice(i + vec2(1.0, 0.0)).x, f.x), mix(dice(i + vec2(0.0, 1.0)).x, dice(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// The middle of the plate in a square, which moves about slowly.
vec2 middle(vec2 cell) {
	vec2 own = dice(cell);
	return 0.5 + 0.36 * sin(TIME * 0.06 * (0.6 + own.yx) + own * 6.283);
}

// How far a place is from the nearest seam, in widths of that seam, one through how wide that is,
// and a number of its own for each face of a plate. `wide` is in plates.
vec3 plates(vec2 at, float wide) {
	vec2 cell = floor(at);
	vec2 inside = at - cell;
	vec2 best = vec2(0.0);
	vec2 to_best = vec2(0.0);
	float nearest = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 by = vec2(float(x), float(y));
			vec2 to = by + middle(cell + by) - inside;
			float away = dot(to, to);
			if (away < nearest) {
				nearest = away;
				best = by;
				to_best = to;
			}
		}
	}
	vec3 found = vec3(1000.0, 1.0, 0.0);
	float edge = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 by = vec2(float(x), float(y));
			vec2 to = by + middle(cell + by) - inside;
			vec2 between = to - to_best;
			if (dot(between, between) < 0.0001) {
				continue;
			}
			float off = dot(0.5 * (to + to_best), normalize(between));
			float own = dice(cell + cell + by + best + 0.5).x;
			// Some seams have closed, so that not every plate looks like the next one.
			float seam = wide * (own < 0.3 ? 0.12 : mix(0.6, 1.4, own));
			if (off / seam < found.x) {
				found.xy = vec2(off / seam, 1.0 / seam);
			}
			if (off < edge) {
				edge = off;
				found.z = dice(cell + best + by * 3.7 + 11.0).x;
			}
		}
	}
	return found;
}

void vertex() {
	VERTEX.xz += CAMERA_POSITION_WORLD.xz;
	VERTEX.y += level;
	world = VERTEX;
}

void fragment() {
	vec2 at = world.xz;
	float away = length(world - CAMERA_POSITION_WORLD);
	// How many metres of it one dot of the picture covers, along the view.
	float covers = max(length(dFdx(at)), length(dFdy(at)));
	// The currents: long bands that wind.
	vec2 bent = at / 1500.0 + vec2(noise(at / 700.0 + 3.0), noise(at / 700.0 + 41.0)) * 0.45 + TIME * 0.0012;
	float current = 1.0 - smoothstep(0.0, 0.13, abs(noise(bent) - 0.5));
	// Seen flat over the walls of the road, the crust hides less of the glow between it: there it is a
	// bright sea behind black rock, and from above dark plates.
	float low = 1.0 - smoothstep(0.03, 0.22, (CAMERA_POSITION_WORLD.y - world.y) / away);
	float wide = mix(6.0, 62.0, current * current) * (1.0 + 1.6 * low * smoothstep(150.0, 900.0, away));
	vec3 on = plates((at + TIME * vec2(1.6, 0.9)) / plate, wide / plate);
	float soft = max(covers * 0.7, 0.4) * on.y / plate;
	// Crust in flat faces, each a little lighter or darker, and red where it is hot near a seam.
	vec3 color = crust * mix(0.45, 1.5, floor(on.z * 5.0) / 4.0);
	// That is never more than a narrow rim, or a wide seam would turn a whole plate red.
	float seam = plate / on.y;
	float rim = min(seam * 1.2, 15.0);
	color = mix(color, red, floor((1.0 - smoothstep(-0.2 * rim, rim, (on.x - 1.0) * seam)) * 3.0 + 0.5) / 3.0 * 0.7);
	// Open lava is in flat faces too. Only a narrow line in the middle of a seam is nearly white.
	vec3 open = orange * mix(0.7, 1.35, floor(fract(on.z * 7.0) * 3.0) / 2.0);
	// Right beside the road a seam fills a good part of the picture, so there its faces are smaller.
	float near = 1.0 - smoothstep(0.6, 2.4, covers);
	if (near > 0.0 && on.x < 1.0) {
		vec3 face = plates((at + TIME * vec2(2.4, 1.4)) / 19.0, 0.05);
		open = mix(open, mix(red * 1.3, orange * 1.45, floor(fract(face.z * 5.0) * 4.0) / 3.0), near);
	}
	// Where it is wide and near, small rafts of crust drift on it, so that it is no flat bright area.
	float rafts = smoothstep(12.0, 20.0, seam) * (1.0 - smoothstep(raft * 0.12, raft * 0.4, covers));
	if (rafts > 0.0 && on.x < 1.0) {
		// Close together here, with pools of open lava between them there.
		vec2 drift = at + TIME * vec2(2.4, 1.4);
		vec3 small = plates(drift / raft, mix(2.5, 9.0, smoothstep(0.35, 0.75, noise(drift / 110.0))) / raft);
		float fine = max(covers * 0.7, 0.3) * small.y / raft;
		vec3 skin = mix(crust * mix(0.6, 1.4, fract(small.z * 9.0)), red, 0.55 * (1.0 - step(1.7, small.x)) + 0.12);
		open = mix(open, skin, rafts * smoothstep(1.0 - fine, 1.0 + fine, small.x));
	}
	color = mix(color, open, 1.0 - smoothstep(1.0 - soft, 1.0 + soft, on.x));
	float hot = min(0.36, 5.0 / plate * on.y);
	color = mix(color, white * 1.7, 1.0 - smoothstep(hot - soft, hot + soft, on.x));
	// Too far off to tell the plates apart.
	vec3 even = mix(crust * 1.1 + red * 0.08, orange * 1.2, mix(mix(0.05, 0.34, low), 0.9, current));
	color = mix(color, even, smoothstep(plate * 0.12, plate * 0.7, covers));
	float clear = exp(-away * mix(0.004, 0.00016, there));
	ALBEDO = mix(mix(mist, horizon * 0.6, there), color, clear);
}
