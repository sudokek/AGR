shader_type spatial;
render_mode cull_disabled;
// Where the road fades out into sand, snow, ash or shallow water, and its banks.
// UV.x: metres right of the middle. UV.y: metres along the track. UV2.x: how much of the
// built road is gone, 0 to 1. COLOR.rgb: the ground. COLOR.a: 1 for liquid, 0 for dry.
uniform float glow = 0.0;
varying vec3 world;
varying vec4 ground;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground = COLOR;
}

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

void fragment() {
	float x = UV.x;
	float s = UV.y;
	// Tongues of ground that reach over the road, longer the nearer the sides.
	float ragged = noise(vec2(x * 0.16, s * 0.035)) * 0.6 + noise(vec2(x * 0.6, s * 0.12)) * 0.3 + noise(vec2(x * 1.7, s * 0.6)) * 0.1;
	float there = UV2.x * 1.5 + smoothstep(8.0, 30.0, abs(x)) * 0.3 * smoothstep(0.02, 0.2, UV2.x) - 0.22;
	if (abs(x) < 31.0 && ragged > there) {
		discard;
	}
	float rim = smoothstep(0.0, 0.07, there - ragged);
	float flat_part = 1.0 - smoothstep(29.0, 32.0, abs(x));
	float liquid = ground.a * flat_part;
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(facet, VIEW) < 0.0 ? -facet : facet;
	vec3 base = ground.rgb;
	float far = fwidth(s);

	// Dry: soft patches of light and dark, and low ripples across.
	float patches = noise(vec2(x * 0.09, s * 0.022));
	float ripple = sin(s * 0.9 + noise(vec2(x * 0.12, s * 0.05)) * 14.0) * 0.5 + 0.5;
	vec3 dry = base * mix(0.74, 1.2, patches);
	dry *= 1.0 + 0.22 * (ripple - 0.5) * (1.0 - smoothstep(1.5, 5.0, far));

	// Liquid: calm, without lines of light on it, and with foam where it meets the banks.
	float foam = smoothstep(26.0, 30.5, abs(x) + noise(vec2(x * 0.5, s * 0.08 + TIME * 0.2)) * 5.0 - 2.0) * 0.55 + (1.0 - rim) * 0.7;
	vec3 water = base * mix(0.6, 1.15, patches);
	// Deeper and shallower water.
	float deep = smoothstep(0.35, 0.7, noise(vec2(x * 0.05 + 7.0, s * 0.012)));
	water *= mix(0.55, 1.1, deep);
	water = mix(water, vec3(0.85, 0.92, 0.95) * mix(vec3(1.0), normalize(base + 0.02) * 1.6, 0.4), clamp(foam, 0.0, 1.0) * 0.7);

	ALBEDO = mix(dry * mix(0.6, 1.0, rim), water, liquid);
	EMISSION = base * glow * liquid * 0.65;
	ROUGHNESS = mix(0.95, 0.12 + 0.2 * patches, liquid);
	SPECULAR = mix(0.15, 0.7, liquid);
}
