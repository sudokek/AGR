shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Fireworks. Every copy is one spark of a burst. Its transform is where the burst is.
// INSTANCE_CUSTOM: xyz which way it flies (0.5 is not at all), w which burst it is of.
uniform float loud = 1.0;
varying vec3 paint;
varying float fade;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	float burst = floor(INSTANCE_CUSTOM.w * 64.0 + 0.5);
	float every = 3.4;
	float now = TIME / every + hash(burst) * 7.0;
	float turn = floor(now);
	float t = fract(now) * every;
	vec3 way = (INSTANCE_CUSTOM.xyz - 0.5) * 2.0;
	float size = mix(90.0, 170.0, hash(burst + turn * 3.1));
	vec3 off = vec3(hash(turn + burst * 1.7) - 0.5, (hash(turn * 2.3 + burst) - 0.5) * 0.5, hash(turn * 1.3 + burst * 5.0) - 0.5) * 190.0;
	float open = 1.0 - exp(-t * 2.6);
	vec3 at = off + way * size * open + vec3(0.0, -9.0 * t * t, 0.0);
	float before = 1.0 - exp(-max(t - 0.16, 0.0) * 2.6);
	vec3 tail = off + way * size * before + vec3(0.0, -9.0 * max(t - 0.16, 0.0) * max(t - 0.16, 0.0), 0.0);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 along = at - tail;
	vec3 look = normalize(CAMERA_POSITION_WORLD - (base + at));
	vec3 side = normalize(cross(along + vec3(0.001), look));
	vec3 world = base + mix(tail, at, VERTEX.y + 0.5) + side * VERTEX.x * 2.2;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
	float hue = hash(turn * 7.7 + burst * 2.9);
	paint = 0.55 + 0.45 * cos(TAU * (hue + vec3(0.0, 0.33, 0.67)));
	fade = loud * (1.0 - smoothstep(1.1, 2.5, t)) * smoothstep(0.0, 0.05, t) * (0.7 + 0.3 * sin(TIME * 40.0 + INSTANCE_CUSTOM.x * 90.0));
}

void fragment() {
	ALBEDO = paint * 3.0 * fade * (1.0 - abs(UV.x - 0.5) * 2.0) * smoothstep(0.0, 1.0, 1.0 - UV.y);
}
