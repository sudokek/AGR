shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// The low sun of the weather "Rainbow" in the wet road (track_surface.gdshader), laid over it: a soft
// streak of gold toward the sun. Its own spot would be a hard white one on the puddles. It never
// gets brighter than this gold, so that the lines and the ships on it can always be seen.
uniform float there = 1.0;
uniform vec3 sun = vec3(0.0, 0.25, -1.0);
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.27);
varying vec3 world;
varying vec3 facing;
varying float open_sky;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
	// 0 under a roof.
	open_sky = COLOR.a;
}

void fragment() {
	vec3 up = reflect(normalize(world - CAMERA_POSITION_WORLD), normalize(facing));
	// How far off the sun it mirrors, round and up. Wet asphalt draws it out a long way toward you.
	float round_it = dot(normalize(up.xz), vec2(-sun.z, sun.x) / length(sun.xz)) / 0.13;
	float over = (up.y - sun.y) / 0.3;
	float streak = exp(-round_it * round_it - over * over) * step(0.0, dot(up.xz, sun.xz)) * open_sky;
	// The same puddles as the road has.
	float patches = noise(vec2(UV.x * 0.35, UV.y * 0.045)) * 0.65 + noise(vec2(UV.x * 0.9, UV.y * 0.14)) * 0.35;
	streak *= mix(0.5, 1.0, smoothstep(0.4, 0.62, patches)) * there;
	ALBEDO = gold * streak * 0.62;
	ALPHA = streak * 0.5;
}
