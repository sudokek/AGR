shader_type spatial;
// Land, plants, rocks and buildings beside the track, painted on their faces.
// UV.x says what a face does: 1 plain, 0.75 water, 0.5 lit windows, 0.25 glows
// softly, 0 glows, 0.94 rock with veins of ore in it. On the land and the sea, UV.y is how
// much a point moves with the waves.
uniform float wet = 0.0;
uniform float snow = 0.0;
uniform float heat = 0.0;
// How much it sways in the wind, for trees. More in bad weather.
uniform float sway = 0.0;
// How much rougher than usual the sea is. Above 1.5 long waves with sharp tops roll through it.
uniform float rough = 1.0;
// What the waves do: 0 nothing, as for all that stands on the ground, 1 move each point of the
// land and the sea by its UV.y, 2 carry the whole thing, for what floats.
uniform int waves = 0;
// The ore in the rock of a cave.
uniform vec3 ore : source_color = vec3(0.1, 0.9, 0.7);
// The mother lode, where there is one (see MotherLode): where it stands, and how far round it the
// ore turns into gold. 0 is none.
uniform vec4 lode = vec4(0.0);
const vec3 LODE_GOLD = vec3(1.0, 0.45, 0.045);
// How strongly what glows does.
uniform float lamps = 1.0;
// 1 in a cave, where the brown rocks of the mines are as blue as the rock round them.
uniform float cool = 0.0;
#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/moonlit.gdshaderinc"
#include "res://shaders/sunlit_sea.gdshaderinc"
#include "res://shaders/lava_light.gdshaderinc"
#include "res://shaders/shaft_light.gdshaderinc"
#include "res://shaders/split_light.gdshaderinc"
#include "res://shaders/flower_light.gdshaderinc"
varying float crest;
varying vec3 world;
varying vec3 world_normal;

// How sharp the long waves of a storm are at a spot, from 0 to 1.
float rolling(vec2 spot) {
	float roll = 1.0 - abs(sin(spot.x * 0.0072 + spot.y * 0.0051 + TIME * 0.42 + 0.35 * sin(spot.y * 0.011)));
	return roll * roll;
}

// How high the sea is over a spot, from its middle height.
float swell(vec2 spot) {
	float high = sin(spot.x * 0.021 + TIME * 1.1) + sin(spot.y * 0.027 - TIME * 0.9 + spot.x * 0.008);
	return high * (2.0 + 2.5 * wet) * min(rough, 1.6) + (rolling(spot) * 17.0 - 5.0) * max(rough - 1.0, 0.0);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (sway > 0.0) {
		vec2 root = MODEL_MATRIX[3].xz;
		float gust = TIME * 1.2 + root.x * 0.013 + root.y * 0.017;
		float lean = (sin(gust) + 0.4 * sin(gust * 2.7 + root.x)) * max(VERTEX.y, 0.0) * 0.022 * sway * (1.0 + wet);
		VERTEX.xz += vec2(lean, lean * 0.6 * sin(gust * 0.4));
	}
	if (waves == 1 && UV.x > 0.6) {
		VERTEX.y += UV.y * swell(world.xz);
		crest = rolling(world.xz) * max(rough - 1.0, 0.0);
	} else if (waves == 2) {
		// It rocks a little round its own foot, and all of it goes up and down together.
		vec2 root = MODEL_MATRIX[3].xz;
		vec2 lean = vec2(sin(TIME * 0.9 + root.x), sin(TIME * 0.7 + root.y)) * 0.045 * min(rough, 1.6);
		VERTEX += vec3(-lean.x * VERTEX.y, lean.x * VERTEX.x + lean.y * VERTEX.z, -lean.y * VERTEX.y);
		VERTEX.y += swell(root) / length(MODEL_MATRIX[1].xyz);
	}
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + 1.0), at.x), at.y);
}

// White water where the long waves of a storm break: whole along their tops, and behind those it
// runs out in torn tongues.
float breaking(vec2 spot) {
	float turn = (spot.x * 0.0072 + spot.y * 0.0051 + TIME * 0.42 + 0.35 * sin(spot.y * 0.011)) / PI;
	// How far behind the top of the nearest wave it is, and how far along that (m).
	float behind = (turn - round(turn)) * 356.0;
	if (behind < -16.0 || behind > 76.0) {
		return 0.0;
	}
	float along = spot.y * 0.816 - spot.x * 0.578;
	float pixel = length(fwidth(spot));
	// Far away the tongues are finer than a pixel, and only the line of the top is left.
	vec2 at = vec2(along, behind * 0.35 + round(turn) * 90.0);
	float torn = mix(soft(at / 15.0) * 0.6 + soft(at / 5.0) * 0.4, 0.5, smoothstep(3.0, 12.0, pixel));
	float from = -4.0 - 10.0 * (1.0 - torn);
	float to = 4.0 + 66.0 * torn * torn * torn;
	return smoothstep(from, from + 1.0 + pixel, behind) * (1.0 - smoothstep(to - 1.0 - pixel, to, behind));
}

float zigzag(float x) {
	return abs(fract(x) - 0.5) * 2.0;
}

// How steep the zigzag is there.
float up_down(float x) {
	return fract(x) < 0.5 ? -2.0 : 2.0;
}

// How much of the ore is gold at a place, 0 to 1.
float golden(vec3 at) {
	return lode.w > 0.0 ? smoothstep(lode.w * 0.85, lode.w * 0.6, distance(at, lode.xyz)) : 0.0;
}

// From a color to gold. Half way it is darker, or it would be nearly white there.
vec3 to_gold(vec3 from, float gold) {
	return mix(from, LODE_GOLD, gold) * (1.0 - 1.6 * gold * (1.0 - gold));
}

// How much ore there is in a seam at a place, 0 to 1: it swells and runs out again.
float swells(vec2 at) {
	vec2 cell = floor(at);
	vec2 off = at - cell;
	off *= off * (3.0 - 2.0 * off);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), off.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), off.x), off.y);
}

// How much light of the mother lode a face has, 0 to 1: a lot on those that look at it, next to
// nothing on the others, so that its hall is seen to be a hall.
float by_lode(vec3 at, vec3 facing) {
	vec3 to = lode.xyz + vec3(0.0, 620.0, 0.0) - at;
	float away = length(to);
	float side = max(dot(facing, to / away), 0.0);
	return clamp((0.04 + 1.7 * side * sqrt(side)) * smoothstep(4400.0, 900.0, away) / (1.0 + away * away * 0.0000006), 0.0, 1.0);
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (lode.w > 0.0 && UV.x < 0.4 && base.g > base.r * 1.5) {
		base = to_gold(base, golden(world));
	}
	if (cool > 0.0 && UV.x > 0.9 && base.r < 0.3 && base.g < base.r * 0.48) {
		base = dot(base, vec3(0.6, 0.3, 0.3)) * vec3(0.5, 0.62, 1.8);
	}
	float lit = lode.w > 0.0 && UV.x > 0.9 ? by_lode(world, normalize(world_normal)) : 0.0;
	if (lit > 0.0) {
		base = mix(base, dot(base, vec3(0.35, 0.4, 0.25)) * vec3(1.9, 1.08, 0.26), lit);
	}
	if (moonlit > 0.0) {
		base = UV.x < 0.4 ? mix(base, glow_at(world.xz) * 0.27, moonlit) : by_moon(base);
	}
	if (split > 0.0) {
		base = mix(base, split_paint(base), split);
	}
	if (flowered > 0.0 && UV.x < 0.4) {
		base = calmer(base, distance(world, CAMERA_POSITION_WORLD));
	}
	ROUGHNESS = mix(0.85, 0.45, wet);
	SPECULAR = 0.3;
	if (UV.x > 0.6 && UV.x < 0.9) {
		// Flat facets that tilt with the waves.
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(facet, VIEW) < 0.0 ? -facet : facet;
		ROUGHNESS = 0.22;
		SPECULAR = 0.6;
		// Streaks of foam that drift over the open sea, so it's seen to be one.
		vec2 swell = vec2(world.x * 0.8 + world.z * 0.6, world.z * 0.8 - world.x * 0.6 + TIME * 4.0) / vec2(46.0, 9.0);
		swell.x += hash(vec2(floor(swell.y), 3.0)) * 9.0;
		vec2 streak = floor(swell);
		vec2 from_middle = abs(fract(swell) - 0.5);
		float long = 0.12 + 0.36 * hash(streak + 9.0);
		// In a storm they run out to a point at both ends.
		float ends = rough > 1.5 ? 1.0 - from_middle.x * from_middle.x / (long * long) : 1.0;
		float foam = step(0.66, hash(streak)) * step(from_middle.y, (0.05 + 0.09 * hash(streak + 5.0)) * ends) * step(from_middle.x, long);
		foam *= 1.0 - smoothstep(0.25, 0.8, max(fwidth(swell.x), fwidth(swell.y)));
		foam *= UV.y;
		if (rough > 1.5) {
			foam = max(foam, breaking(world.xz) * max(UV.y, 0.75) * 0.8);
		}
		base = mix(base, base * 0.5 + 0.42, foam);
		EMISSION = vec3(0.2, 0.3, 0.34) * foam;
		if (sunlit > 0.0) {
			vec3 glints;
			base = mix(base, sea_by_day(COLOR.rgb, world, CAMERA_POSITION_WORLD, glints), sunlit);
			EMISSION = mix(EMISSION, glints, sunlit);
			SPECULAR *= 1.0 - sunlit;
			ROUGHNESS = mix(ROUGHNESS, 0.6, sunlit);
		}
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
		EMISSION = base * 1.7 * lamps;
	} else if (UV.x < 0.4) {
		EMISSION = base * (0.35 + 0.5 * pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0));
		ROUGHNESS = 0.25;
	}
	if (UV.x > 0.9 && UV.x < 0.97) {
		// A few thick seams of ore, which run along the walls as the layers of the rock do.
		vec3 facing = normalize(world_normal);
		float along = world.x / 520.0 + 0.12 * zigzag(world.z / 310.0);
		float seam = world.y / 210.0 + 0.36 * zigzag(along) + 0.36 * zigzag(world.z / 480.0 + 0.2) + 0.02 * zigzag((world.x + world.z) / 83.0);
		// How fast that grows, so that a seam is as wide everywhere, in metres, however the rock lies.
		float turn = 0.36 * up_down(along);
		float kinks = 0.02 / 83.0 * up_down((world.x + world.z) / 83.0);
		vec3 rise = vec3(turn / 520.0 + kinks, 1.0 / 210.0, turn * 0.12 / 310.0 * up_down(world.z / 310.0) + 0.36 / 480.0 * up_down(world.z / 480.0 + 0.2) + kinks);
		float steep = max(length(rise - facing * dot(rise, facing)), 0.0015);
		float side = fract(seam) - 0.5;
		float off = abs(side) / steep;
		float gold = golden(world);
		// On level ground they would be as wide as a road.
		float there = smoothstep(mix(0.27, 0.36, gold), mix(0.6, 0.72, gold), swells(world.xz / 290.0 + floor(seam) * 17.0)) * smoothstep(0.93, 0.8, abs(facing.y));
		// Those of gold are thicker and far fewer, as the hall they are in is so much larger.
		there *= mix(1.0, step(fract(floor(seam) * 0.4), 0.3), gold) * smoothstep(2600.0, 1400.0, distance(world, CAMERA_POSITION_WORLD));
		float wide = there * (2.6 + 10.0 * gold) * (0.6 + 0.8 * zigzag((world.x - world.z) / 61.0));
		float line = (1.0 - smoothstep(wide, wide + max(fwidth(seam) / steep, 0.3), off)) * smoothstep(0.0, 0.1, there);
		// Like cut stone: pale above its middle, deep below, and no two pieces the same.
		float piece = hash(vec2(floor((world.x + world.z + side * 300.0) / 19.0), floor(seam) + step(0.0, side) * 9.0));
		vec3 seam_color = to_gold(ore, gold);
		base = mix(base, seam_color, line);
		EMISSION = seam_color * line * (0.35 + 0.5 * step(0.0, side) + 0.45 * piece);
		// The rock next to it takes its light.
		EMISSION += seam_color * (0.012 + base * 2.2) * there * (1.0 - line) * exp(-max(off - wide, 0.0) / (13.0 + 20.0 * gold));
	}
	if (UV.x > 0.9) {
		base = mix(base, vec3(0.7, 0.76, 0.88), snow * smoothstep(0.35, 0.6, world_normal.y));
		base *= 1.0 - 0.25 * wet;
	}
	ALBEDO = base;
	vec3 shine = bounced(world, normalize(world_normal));
	EMISSION += min(base, 0.25) * vec3(2.2, 1.55, 0.4) * lit;
	if (lava > 0.0) {
		shine *= by_height(world.y);
		EMISSION += from_lava(world, normalize(world_normal), base);
	}
	if (flowered > 0.0) {
		EMISSION += from_flower(world, normalize(world_normal), base);
	}
	EMISSION += base * (moonlit > 0.0 ? by_moon(shine) : shine);
	if (shafts > 0.0) {
		EMISSION += from_shafts(world, normalize(world_normal), base);
		ALBEDO = in_shade(ALBEDO);
	}
	if (moonlit > 0.0) {
		float water = UV.x > 0.6 && UV.x < 0.9 ? moonlit : waves == 1 ? flooded(world) : 0.0;
		if (water > 0.0) {
			ALBEDO *= 1.0 - water;
			SPECULAR *= 1.0 - water;
			EMISSION = mix(EMISSION, still_water(CAMERA_POSITION_WORLD, world), water);
		} else {
			EMISSION += from_below(world);
		}
		vec4 mist = mist_to(CAMERA_POSITION_WORLD, world);
		ALBEDO *= 1.0 - mist.a;
		EMISSION = mix(EMISSION, mist.rgb, mist.a);
	}
	if (split > 0.0) {
		ALBEDO *= under_fire(world, base);
		EMISSION += from_split(world, normalize(world_normal), base) + split_air_to(CAMERA_POSITION_WORLD, world);
	}
}
