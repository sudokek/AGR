shader_type spatial;
render_mode cull_disabled;
// Rides, tents, trains and the coaster's rail, painted on their faces. UV.x says what a face is:
// 1 painted, 0.9 cloth of a ghost, 0.8 an arm that waves, 0.7 painted and lit by lamps of its own, 0.5 bulbs that run along UV.y,
// 0.25 a window that flickers a little, 0 lit. COLOR is its color, times the copy's own one
// where UV2.x is 1.
// INSTANCE_CUSTOM.z says how a copy moves: 0 not at all, 1 it turns round its own up, 2 round
// its own forward, 3 it is carried round that, `w` meters out, and stays the right way up,
// 4 it swings like a ship on a rope, 5 it goes up and drops `w` meters, 6 it drifts about, 7 everybody in it
// walks to and fro, each with an own UV.y.
// x is where in that it starts, from 0 to 1, and y how fast it is (radians a second).
varying vec3 paint;
varying float mine;

vec3 round_y(vec3 v, float a) {
	return vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a));
}

vec3 round_z(vec3 v, float a) {
	return vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z);
}

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	paint = COLOR.rgb;
	mine = INSTANCE_CUSTOM.x;
	float way = INSTANCE_CUSTOM.z;
	float a = INSTANCE_CUSTOM.x * TAU + TIME * INSTANCE_CUSTOM.y;
	if (UV.x > 0.75 && UV.x < 0.85) {
		// Arms up in the air. UV.y is how far up on the arm it is.
		VERTEX.x += UV.y * 0.22 * sin(TIME * 9.0 + VERTEX.z * 3.0 + VERTEX.x * 5.0);
		VERTEX.z += UV.y * 0.16 * sin(TIME * 7.0 + VERTEX.x * 9.0);
	}
	if (way > 6.5) {
		float who = UV.y * 40.0 + mine * 20.0;
		float stroll = TIME * (0.16 + 0.1 * fract(UV.y * 7.3));
		VERTEX.xz += vec2(sin(stroll + who), cos(stroll * 0.8 + who * 1.7)) * 3.2;
		VERTEX.y += 0.05 * abs(sin(TIME * 5.0 + who));
	} else if (way > 5.5) {
		VERTEX.x += sin(a) * INSTANCE_CUSTOM.w + 0.12 * sin(VERTEX.y * 1.4 + TIME * 4.0 + mine * 30.0) * step(VERTEX.y, 0.0);
		VERTEX.y += sin(a * 1.7) * INSTANCE_CUSTOM.w * 0.35;
		VERTEX = round_y(VERTEX, 0.0);
	} else if (way > 4.5) {
		float t = fract(mine + TIME * INSTANCE_CUSTOM.y);
		float up = t < 0.6 ? smoothstep(0.0, 0.5, t) : 1.0 - pow(clamp((t - 0.6) / 0.09, 0.0, 1.0), 2.0);
		VERTEX.y += up * INSTANCE_CUSTOM.w;
	} else if (way > 3.5) {
		float swing = 1.15 * sin(a);
		VERTEX = round_z(VERTEX, swing);
		NORMAL = round_z(NORMAL, swing);
	} else if (way > 2.5) {
		VERTEX += vec3(cos(a), sin(a), 0.0) * INSTANCE_CUSTOM.w;
	} else if (way > 1.5) {
		VERTEX = round_z(VERTEX, a);
		NORMAL = round_z(NORMAL, a);
	} else if (way > 0.5) {
		VERTEX = round_y(VERTEX, a);
		NORMAL = round_y(NORMAL, a);
	}
}

void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 0.5;
	SPECULAR = 0.35;
	if (UV.x < 0.1) {
		ALBEDO = paint * 0.3;
		EMISSION = paint * 2.4;
	} else if (UV.x < 0.4) {
		EMISSION = paint * (1.1 + 0.25 * sin(TIME * 7.0 + mine * 40.0 + UV.y * 3.0));
	} else if (UV.x < 0.6) {
		// Bulbs: three in a row take turns.
		float bulb = floor(UV.y);
		float on = 0.35 + 0.65 * step(0.5, fract((bulb - floor(TIME * 9.0)) / 3.0 + 0.1));
		float dot_at = 1.0 - smoothstep(0.25, 0.42, abs(fract(UV.y) - 0.5));
		float far = smoothstep(0.3, 1.2, fwidth(UV.y));
		ALBEDO = paint * 0.15;
		EMISSION = paint * mix(on * dot_at * 4.0, 1.3, far);
	} else if (UV.x < 0.86) {
		// The trains, seen from far off at night. Arms too.
		EMISSION = paint * 0.55;
	} else if (UV.x < 0.95) {
		EMISSION = paint * (0.35 + 1.1 * pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5));
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
