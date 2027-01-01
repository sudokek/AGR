shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// What the shower of the weather "Rainbow" leaves on a road that is bare ground (ground_road.gdshader),
// laid over it: wet, darker earth, and puddles with the gold of the low sky in them. UV and UV2 are
// as there.
uniform float there = 1.0;
uniform vec3 sun = vec3(0.0, 0.25, -1.0);
uniform vec3 horizon : source_color = vec3(1.0, 0.83, 0.5);
uniform vec3 heaven : source_color = vec3(0.1, 0.48, 0.54);
varying vec3 world;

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
}

void fragment() {
	float x = UV.x;
	float s = UV.y;
	// The ground has the same gaps, with the road in them.
	float ragged = noise(vec2(x * 0.16, s * 0.035)) * 0.6 + noise(vec2(x * 0.6, s * 0.12)) * 0.3 + noise(vec2(x * 1.7, s * 0.6)) * 0.1;
	if (abs(x) < 31.0 && ragged > UV2.x * 1.5 + smoothstep(8.0, 30.0, abs(x)) * 0.3 * smoothstep(0.02, 0.2, UV2.x) - 0.22) {
		discard;
	}
	float flat_part = 1.0 - smoothstep(26.0, 31.0, abs(x));
	float low = noise(vec2(x * 0.17 + 3.0, s * 0.05)) * 0.65 + noise(vec2(x * 0.42, s * 0.13)) * 0.35;
	float puddle = smoothstep(0.57, 0.62, low) * flat_part;
	// What a flat puddle mirrors: gold low down, and a little blue where one looks into it.
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 up = vec3(look.x, abs(look.y), look.z);
	vec3 sky = mix(horizon, heaven, smoothstep(0.08, 0.6, up.y));
	sky += horizon * 0.5 * pow(clamp(dot(up, sun), 0.0, 1.0), 12.0);
	float mirrors = mix(0.05, 0.8, pow(1.0 - up.y, 5.0));
	ALBEDO = (mix(vec3(0.012, 0.008, 0.004), sky * mirrors, puddle)) * there;
	ALPHA = mix(0.45, 0.8, puddle) * there;
}
