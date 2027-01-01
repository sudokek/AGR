// A sky in two halves: fire in the east, ice in the west, and a seam that runs from north to south
// right overhead. The weather "Split sky", see SplitSky. The sky, the clouds in its seam and the haze
// over the land all take their colors from here, so that the land runs into the sky on both sides.
// Each half from the horizon up.
// ff5a20, e03a18, a01f16, 5a1018, 2a0812
const vec3 FIRE[5] = {vec3(1.0, 0.102, 0.014), vec3(0.745, 0.042, 0.009), vec3(0.352, 0.014, 0.008), vec3(0.102, 0.005, 0.009), vec3(0.023, 0.002, 0.006)};
// 82d6f6, 2f9fd0, 1a62a8, 0f3478, 071a44
const vec3 ICE[5] = {vec3(0.223, 0.672, 0.922), vec3(0.028, 0.347, 0.631), vec3(0.010, 0.122, 0.392), vec3(0.005, 0.034, 0.188), vec3(0.002, 0.010, 0.058)};
// How high up each of them is (degrees).
const float STEPS[5] = {0.0, 10.0, 21.0, 37.0, 60.0};
// Where the two meet.
const vec3 SEAM = vec3(0.030, 0.014, 0.045);

vec3 half_sky(vec3 colors[5], float high) {
	vec3 color = colors[0];
	for (int i = 0; i < 4; i++) {
		color = mix(color, colors[i + 1], smoothstep(STEPS[i], STEPS[i + 1], high));
	}
	return color;
}

// How far off the seam a way leads, in degrees: -90 is the middle of the ice, 90 of the fire. The
// seam swings to and fro on its way up.
float off_seam(vec3 to, float high) {
	return degrees(asin(clamp(to.x, -1.0, 1.0))) + (4.0 * sin(high * 0.11 + to.z * 2.0) + 2.0 * sin(high * 0.31)) * smoothstep(4.0, 20.0, high);
}

// The color of the horizon that way, dark where the halves meet.
vec3 split_low(float off) {
	return mix(SEAM, off > 0.0 ? FIRE[0] : ICE[0], smoothstep(1.0, 34.0, abs(off)));
}

// The haze over the land is deeper, so that what is far off stands dark before a bright horizon.
// a02414, 2c74b8
vec3 split_haze(float off) {
	return mix(SEAM, off > 0.0 ? vec3(0.352, 0.018, 0.007) : vec3(0.025, 0.174, 0.479), smoothstep(0.0, 26.0, abs(off)));
}

// The same below the horizon, where it gets as deep as the haze. Worlds without land show a lot of it.
vec3 split_foot(float off, float high) {
	return mix(split_haze(off), split_low(off), smoothstep(-16.0, -2.0, high));
}
