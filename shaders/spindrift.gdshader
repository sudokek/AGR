shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Snow blown low across the land, see Spindrift. Each wisp is a long, flat ribbon that runs with the
// wind, comes up, and sinks down again further on.
uniform vec2 wind = vec2(0.944, 0.33);
uniform float much = 1.0;
// How fast they run, 1 as in a blizzard.
uniform float fast = 1.0;
uniform vec3 snow : source_color = vec3(0.93, 0.97, 1.0);
varying float there;
varying flat float seed;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Soft lumps, drawn out along the ribbon.
float lumps(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	float a = hash(i.x + i.y * 57.0);
	float b = hash(i.x + 1.0 + i.y * 57.0);
	float c = hash(i.x + (i.y + 1.0) * 57.0);
	float d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	seed = hash(float(INSTANCE_ID) + 1.0);
	float more = hash(seed * 91.0);
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 way = vec3(wind.x, 0.0, wind.y);
	float trip = fract(TIME * fast * (0.28 + 0.16 * more) + seed);
	float large = 0.7 + 0.8 * more;
	vec3 middle = root + way * (trip - 0.5) * 170.0;
	vec3 eye = CAMERA_POSITION_WORLD;
	float away = distance(middle, eye);
	// Seen from the front or from behind it would be a thin line, so it turns toward whoever looks.
	vec3 right = normalize(cross(middle - eye, vec3(0.0, 1.0, 0.0)) + vec3(0.001, 0.0, 0.0));
	float sideways = dot(way, right) < 0.0 ? -1.0 : 1.0;
	vec3 along = normalize(way + right * sideways * 0.9);
	float wave = sin(UV.x * 7.0 + TIME * 3.0 + seed * 40.0) * 2.0;
	vec3 world = middle + along * (UV.x - 0.5) * 125.0 * large + vec3(0.0, (0.5 - UV.y) * 40.0 * large + 15.0 + wave, 0.0);
	// The gusts travel over the land with the wind.
	float gust = smoothstep(-0.55, 0.8, sin(TIME * 1.1 - dot(root.xz, wind) * 0.0045) + 0.3 * sin(TIME * 0.37 + root.x * 0.002));
	there = sin(trip * PI) * mix(0.35, 1.0, gust) * smoothstep(70.0, 220.0, away) * (1.0 - smoothstep(600.0, 1300.0, away)) * much;
	VERTEX = (VIEW_MATRIX * vec4(there > 0.01 ? world : vec3(0.0, -99999.0, 0.0), 1.0)).xyz;
}

void fragment() {
	vec2 at = clamp(UV, 0.0, 1.0);
	float ends = smoothstep(0.0, 0.3, at.x) * (1.0 - smoothstep(0.55, 1.0, at.x));
	// Thick at its foot, and torn at the top.
	float up = 1.0 - at.y;
	float torn = lumps(vec2(at.x * 7.0 - TIME * 1.6, up * 3.0) + seed * 37.0);
	float body = smoothstep(0.0, 0.18, up) * (1.0 - smoothstep(0.15, 0.95, up + 0.5 * (torn - 0.3)));
	ALBEDO = snow * 1.5;
	ALPHA = clamp(1.3 * there * ends * body * smoothstep(0.1, 0.8, torn), 0.0, 0.7);
}
