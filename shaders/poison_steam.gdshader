shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What rises from the banks of a road through acid, see PoisonGas: soft, torn sheets that stand
// upright, turn to whoever looks, and rise and thin out. None is right before the eye.
// INSTANCE_CUSTOM: two numbers of its own.
uniform vec3 color : source_color = vec3(0.52, 0.6, 0.13);
uniform float there = 1.0;
uniform float much = 0.9;
varying float seen;
varying flat vec2 dice;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	dice = INSTANCE_CUSTOM.rg;
	vec3 root = MODEL_MATRIX[3].xyz;
	float away = distance(root, CAMERA_POSITION_WORLD);
	vec3 right = normalize(cross(root - CAMERA_POSITION_WORLD, vec3(0.0, 1.0, 0.0)) + vec3(0.001, 0.0, 0.0));
	float wide = mix(40.0, 80.0, dice.x);
	float high = mix(30.0, 62.0, dice.y);
	vec3 world = root + right * (UV.x - 0.5) * wide + vec3(0.0, (1.0 - UV.y) * high - 1.5, 0.0);
	seen = smoothstep(35.0, 110.0, away) * (1.0 - smoothstep(500.0, 1100.0, away)) * there * much;
	VERTEX = (VIEW_MATRIX * vec4(seen > 0.01 ? world : vec3(0.0, -99999.0, 0.0), 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y;
	float torn = noise(vec2(UV.x * 3.0 + dice.x * 19.0, up * 2.0 - TIME * 0.35 + dice.y * 31.0)) * 0.65 + noise(vec2(UV.x * 7.0 - dice.y * 23.0, up * 4.5 - TIME * 0.6)) * 0.35;
	float side = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	float body = smoothstep(0.0, 0.12, up) * (1.0 - smoothstep(0.1, 1.0, up + 0.6 * (0.5 - torn)));
	ALBEDO = color * mix(0.75, 1.35, torn);
	ALPHA = seen * side * body * smoothstep(0.2, 0.62, torn);
}
