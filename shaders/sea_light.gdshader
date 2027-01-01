shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The surface of the sea, seen from far below, see SeaLight. Every pixel of the sky looks up where it
// meets the surface, so that goes by overhead like a real ceiling. It is laid out in flat triangles that
// tilt with slow waves. What one of them shows goes by its tilt: the light above, or the deep below
// where it is looked at too flat.
uniform float there = 1.0;
// How high the surface is (m).
uniform float level = 1750.0;
uniform vec3 sun = vec3(0.42, 0.55, -0.72);
// The sky's own colors, which also light the land.
uniform vec3 top : source_color = vec3(0.12, 0.62, 0.85);
uniform vec3 horizon : source_color = vec3(0.05, 0.25, 0.63);
uniform vec3 land : source_color = vec3(0.05, 0.25, 0.63);
uniform vec3 mist : source_color = vec3(0.05, 0.25, 0.63);
uniform float curve = 0.15;
uniform vec3 deep : source_color = vec3(0.035, 0.2, 0.55);
uniform vec3 blue : source_color = vec3(0.07, 0.42, 0.78);
uniform vec3 light : source_color = vec3(0.12, 0.62, 0.85);
uniform vec3 aqua : source_color = vec3(0.5, 0.94, 0.89);
// How wide a triangle is (m).
uniform float wide = 430.0;
varying vec3 way;

void vertex() {
	way = VERTEX;
	// Behind everything else.
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

// How high the waves are at a spot: long ones that cross each other, and short ones on them (m).
float swell(vec2 at) {
	float high = 72.0 * sin(dot(at, vec2(0.00175, 0.00087)) + TIME * 0.31);
	high += 54.0 * sin(dot(at, vec2(-0.00132, 0.00251)) - TIME * 0.37 + 1.7);
	high += 32.0 * sin(dot(at, vec2(0.00482, -0.00318)) + TIME * 0.52 + 4.0);
	return high + 21.0 * sin(dot(at, vec2(0.00358, 0.00713)) + TIME * 0.61);
}

// How much the triangle round a spot is tilted: how fast the surface rises each way. `middle` is
// where the middle of it is.
vec2 tilt(vec2 at, out vec2 middle) {
	// Turned 12 degrees, as rows that lie straight across the long straights look like stairs.
	const mat2 TO_GRID = mat2(vec2(0.85811, 0.240076), vec2(-0.772646, 1.129467));
	const mat2 FROM_GRID = mat2(vec2(0.978148, -0.207912), vec2(0.669131, 0.743145));
	vec2 grid = TO_GRID * (at / wide);
	vec2 cell = floor(grid);
	vec2 off = grid - cell;
	float half_of_it = step(1.0, off.x + off.y);
	vec2 a = cell + half_of_it;
	float side = 1.0 - 2.0 * half_of_it;
	float here = swell(FROM_GRID * a * wide);
	vec2 rise = vec2(swell(FROM_GRID * (a + vec2(side, 0.0)) * wide) - here, swell(FROM_GRID * (a + vec2(0.0, side)) * wide) - here) * side / wide;
	middle = FROM_GRID * (cell + (1.0 + half_of_it) / 3.0) * wide;
	return rise * TO_GRID;
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	vec3 plain = mix(horizon, top, 1.0 - pow(1.0 - clamp(high / 90.0, 0.0, 1.0), 1.0 / curve));
	if (high < 0.0) {
		plain = land;
	}
	vec3 color = mist;
	float up = level - CAMERA_POSITION_WORLD.y;
	if (high > 0.5 && up > 1.0) {
		float away = up / to.y;
		vec2 at = CAMERA_POSITION_WORLD.xz + to.xz * away;
		// How many metres of it one dot of the picture covers.
		float covers = away * length(fwidth(to)) / to.y;
		float fine = 1.0 - smoothstep(wide * 0.15, wide * 0.6, covers);
		vec2 middle;
		vec2 leans = tilt(at, middle) * fine;
		// Each is one flat color, and a tilted one shows what is above somewhere else.
		vec3 flat_to = normalize(mix(to, normalize(vec3(middle.x - CAMERA_POSITION_WORLD.x, up, middle.y - CAMERA_POSITION_WORLD.z)), fine));
		vec3 sees = normalize(flat_to + vec3(leans.x, 0.0, leans.y) * 0.9 - vec3(0.0, dot(flat_to.xz, leans) * 0.9, 0.0));
		float window = smoothstep(0.1, 0.75, sees.y);
		float near_sun = degrees(acos(clamp(dot(sees, sun), -1.0, 1.0)));
		float shines = 0.56 * window + 0.72 * exp(-near_sun * near_sun / 800.0) + 0.5 * exp(-near_sun * near_sun / 110.0);
		// Overhead all of them show light, so there a little shade tells them apart.
		shines *= 1.0 + dot(leans, vec2(1.3, 0.8));
		color = mix(deep, blue, smoothstep(0.0, 0.3, shines));
		color = mix(color, light, smoothstep(0.25, 0.62, shines));
		color = mix(color, aqua, smoothstep(0.6, 1.1, shines));
		color = mix(color, vec3(1.5, 1.6, 1.5), smoothstep(1.15, 1.6, shines));
		// Far off it is lost in the water.
		color = mix(mist, color, exp(-away * 0.0001));
	}
	ALBEDO = mix(plain, color, there);
}
