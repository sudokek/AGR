// The two halves of the sky "Split sky" on the land, see SplitSky. Used by scenery.gdshader, and only
// where `split` is above 0. Dark rock takes the light of the fire on its side, snow stays cold.
#include "res://shaders/split_sky.gdshaderinc"
// How much of it there is, 0 to 1, and the engine's own haze: its color, and how thick it is.
uniform float split = 0.0;
uniform vec4 split_air = vec4(0.0);

// The ice of this land is as blue as its sky, not green.
vec3 split_paint(vec3 base) {
	float green = clamp((base.g - base.r * 1.35) * 4.0, 0.0, 1.0) * step(base.r, base.b + 0.02);
	return mix(base, vec3(base.r * 1.4 + 0.04, base.g * 0.85, max(base.b, base.g) * 1.1), green);
}

// How much darker the rock is under the fire, so that the glow on it shows.
float under_fire(vec3 place, vec3 base) {
	return 1.0 - 0.5 * split * smoothstep(-900.0, 500.0, place.x) * (1.0 - smoothstep(0.25, 0.5, dot(base, vec3(0.3, 0.59, 0.11))));
}

vec3 from_split(vec3 place, vec3 facing, vec3 base) {
	float light = dot(base, vec3(0.3, 0.59, 0.11));
	// The seam lies over the line that the lap starts on.
	float east = smoothstep(-900.0, 500.0, place.x);
	float rock = 1.0 - smoothstep(0.25, 0.5, light);
	float to_fire = 0.5 + 0.5 * dot(facing, normalize(vec3(1.0, 0.1, 0.25)));
	float to_ice = 0.5 + 0.5 * dot(facing, normalize(vec3(-1.0, 0.25, 0.25)));
	vec3 all = vec3(1.0, 0.17, 0.02) * to_fire * to_fire * east * rock * (0.05 + 1.8 * base);
	all += vec3(0.10, 0.38, 0.80) * to_ice * to_ice * (1.0 - 0.75 * east) * (0.03 + mix(0.22, 0.9, rock) * base);
	return all * split;
}

// What has to be added so that the land fades into the sky behind it, and not into the one color that
// the engine's haze has.
vec3 split_air_to(vec3 eye, vec3 place) {
	vec3 way = place - eye;
	float away = length(way);
	float haze = min(1.0 - exp(-away * split_air.w), 0.93);
	float off = degrees(asin(clamp(way.x / max(away, 0.01), -1.0, 1.0)));
	return (split_haze(off) - split_air.rgb) * haze / (1.0 - haze) * split;
}
