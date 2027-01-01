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
#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/moonlit.gdshaderinc"
#include "res://shaders/lava_light.gdshaderinc"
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

float zigzag(float x) {
	return abs(fract(x) - 0.5) * 2.0;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (moonlit > 0.0) {
		base = UV.x < 0.4 ? mix(base, glow_at(world.xz) * 0.27, moonlit) : by_moon(base);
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
		float foam = step(0.66, hash(streak)) * step(from_middle.y, 0.05 + 0.09 * hash(streak + 5.0)) * step(from_middle.x, 0.12 + 0.36 * hash(streak + 9.0));
		foam *= 1.0 - smoothstep(0.25, 0.8, max(fwidth(swell.x), fwidth(swell.y)));
		foam = max(foam, smoothstep(0.72, 0.95, crest) * step(0.45, hash(floor(world.xz / vec2(7.0, 5.0)))) * 0.8);
		base = mix(base, base * 0.5 + 0.42, foam * UV.y);
		EMISSION = vec3(0.2, 0.3, 0.34) * foam * UV.y;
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
		EMISSION = base * (0.35 + 0.5 * pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0));
		ROUGHNESS = 0.25;
	}
	if (UV.x > 0.9 && UV.x < 0.97) {
		// Seams that run along the walls in a zigzag, with gaps.
		float seam = world.y / 74.0 + zigzag(world.x / 210.0 + 0.3 * zigzag(world.z / 90.0)) * 1.3 + zigzag(world.z / 190.0 + 0.2) * 1.1 + 0.12 * zigzag((world.x + world.z) / 31.0);
		float off = abs(fract(seam) - 0.5);
		float there = step(0.42, hash(floor(world.xz / 130.0) + floor(seam) * 7.0));
		float wide = 0.012 + 0.022 * hash(floor(world.xz / 43.0));
		float line = there * (1.0 - smoothstep(wide, wide + max(fwidth(seam), 0.004), off));
		base = mix(base, ore, line);
		EMISSION = ore * (line * 0.9 + there * 0.05 * (1.0 - smoothstep(0.0, 0.16, off)));
	}
	if (UV.x > 0.9) {
		base = mix(base, vec3(0.7, 0.76, 0.88), snow * smoothstep(0.35, 0.6, world_normal.y));
		base *= 1.0 - 0.25 * wet;
	}
	ALBEDO = base;
	vec3 shine = bounced(world, normalize(world_normal));
	if (lava > 0.0) {
		shine *= by_height(world.y);
		EMISSION += from_lava(world, normalize(world_normal), base);
	}
	EMISSION += base * (moonlit > 0.0 ? by_moon(shine) : shine);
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
}
