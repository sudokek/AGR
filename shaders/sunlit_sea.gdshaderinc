// Open sea on a bright, windy day: the weather "Bright gale". Used by scenery.gdshader, and only where
// `sunlit` is above 0. The sea gets darker toward the viewer, short white crests run with the wind, and
// a wide path of flat glints lies toward the sun. `gloss` comes with moonlit.gdshaderinc.
// How much of it there is, 0 to 1.
uniform float sunlit = 0.0;

const vec3 SEA_DEEP = vec3(0.0, 0.17, 0.155);
const vec3 SEA_FAR = vec3(0.02, 0.36, 0.32);
const vec3 SEA_CREST = vec3(0.62, 0.93, 0.86);
const vec3 SEA_GLINT = vec3(1.3, 1.08, 0.72);
// How rough it is: the wider the path to the sun.
const float SEA_ROUGH = 0.2;

float sea_hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Crests: short bows across the wind, which grow and go again. 0 to 1.
float crests(vec2 at) {
	const vec2 WIND = vec2(0.943, 0.333);
	vec2 q = vec2(dot(at, WIND) - TIME * 5.0, dot(at, vec2(-WIND.y, WIND.x))) / vec2(34.0, 62.0);
	q.y += sea_hash(vec2(floor(q.x), 7.0)) * 5.0;
	vec2 cell = floor(q);
	vec2 off = (q - cell - 0.5) * 2.0;
	float dice = sea_hash(cell);
	float life = sin(fract(dice * 9.0 + TIME * 0.11) * 3.1416);
	float side = off.y / (0.45 + 0.45 * sea_hash(cell + 3.0));
	float bow = off.x + 0.09 * side * side - 0.03;
	float thick = 0.24 * max(1.0 - side * side, 0.0) * life;
	float crest = step(0.0, bow) * step(bow, thick) * step(0.62, dice);
	return crest * (1.0 - smoothstep(0.1, 0.45, max(fwidth(q.x), fwidth(q.y))));
}

// How much of the sea mirrors the sun at a place (x), and how much of a glint there is (y). The glints
// lie by where they are seen and not by where they are, or they would flicker at speed.
vec2 sun_path(vec3 to_eye) {
	vec3 sun = gloss.xyz;
	vec3 between = normalize(normalize(to_eye) + sun);
	float slope = dot(between.xz, between.xz) / (between.y * between.y);
	float path = exp(-slope / (2.0 * SEA_ROUGH * SEA_ROUGH));
	vec2 way = -normalize(to_eye.xz);
	vec2 to_sun = normalize(sun.xz);
	float aside = atan(way.x * to_sun.y - way.y * to_sun.x, dot(way, to_sun));
	float down = to_eye.y / length(to_eye.xz);
	float row = sqrt(down) * 40.0 + TIME * 0.35;
	float line = floor(row);
	float across = aside / (0.008 * max(line - floor(TIME * 0.35), 1.0)) + sea_hash(vec2(line, 1.0)) * 31.0;
	vec2 cell = vec2(floor(across), line);
	vec2 off = abs(vec2(across - cell.x, row - line) - 0.5) * 2.0;
	float dice = sea_hash(cell);
	float life = 0.55 + 0.45 * sin(TIME * (0.6 + dice) + dice * 40.0);
	float large = path * 1.5 - dice;
	float glint = step(off.x + off.y, clamp(large * 1.6, 0.0, 1.0) * life);
	return vec2(path, glint * (1.0 - smoothstep(0.35, 0.9, fwidth(row))));
}

// The color of the sea, and what it gives off in `glow`.
vec3 sea_by_day(vec3 base, vec3 at, vec3 eye, out vec3 glow) {
	vec3 to_eye = eye - at;
	float down = to_eye.y / max(length(to_eye.xz), 0.1);
	vec3 color = mix(SEA_FAR, mix(SEA_DEEP, base, 0.45), smoothstep(0.0, 0.3, down));
	float crest = crests(at.xz);
	vec2 path = sun_path(to_eye);
	color = mix(color, SEA_CREST, crest * 0.85);
	glow = SEA_GLINT * (path.x * path.x * 0.28 + path.y * 0.9) + SEA_CREST * crest * 0.12;
	return color;
}
