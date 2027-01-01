shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// A dust devil, see DustDevils. UV.x goes round it and UV.y up. UV2.x is what it is: 0 to 2 a skin
// of sand, 3 a puff at its foot, 4 something it has picked up.
uniform vec3 sun = vec3(0.4, 0.5, 0.75);
uniform vec3 lit : source_color = vec3(1.0, 0.76, 0.46);
uniform vec3 dark : source_color = vec3(0.5, 0.24, 0.13);
instance uniform float phase = 0.0;
varying vec3 facing;
varying vec3 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// Noise that closes up after `round` steps along x.
float noise(vec2 p, float round) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, round);
	float b = mod(i.x + 1.0, round);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float clock = TIME + phase;
	if (UV2.x > 2.5) {
		// Round and round, the faster the closer in.
		float turn = clock * (UV2.x > 3.5 ? 2.6 : 0.5 / (0.25 + UV2.y));
		mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX.xz = spin * VERTEX.xz;
		NORMAL.xz = spin * NORMAL.xz;
	}
	// The whole column leans and sways, most at the top.
	float up = VERTEX.y;
	VERTEX.x += (sin(up * 4.2 + clock * 0.55) - sin(clock * 0.55)) * 0.34 * up;
	VERTEX.z += (cos(up * 3.4 + clock * 0.43) - cos(clock * 0.43)) * 0.34 * up;
	place = VERTEX;
	facing = normalize(mat3(MODEL_MATRIX) * (NORMAL * vec3(1.0, 0.16 * 0.16, 1.0)));
}

void fragment() {
	float clock = TIME + phase;
	float light = clamp(dot(normalize(facing), normalize(sun)) * 0.6 + 0.5, 0.0, 1.0);
	if (UV2.x > 3.5) {
		ALBEDO = dark * mix(0.35, 0.8, light);
		ALPHA = 1.0;
	} else if (UV2.x > 2.5) {
		ALBEDO = mix(dark, lit, 0.25 + 0.75 * floor(light * 4.0 + 0.5) / 4.0);
		ALPHA = 0.7;
	} else {
		// Bands that wind up round it, in a few flat shades like everything else here.
		float fast = 1.5 - UV2.x * 0.35;
		vec2 at = vec2(UV.x * 6.0 + UV.y * 7.0 - clock * fast, UV.y * 15.0 - UV.x * 3.0 - clock * 0.9);
		float sand = noise(vec2(UV.x * 6.0 + UV.y * 9.0 - clock * fast * 1.6, UV.y * 11.0 - clock * 0.7), 6.0) * 0.62;
		sand += noise(vec2(UV.x * 12.0 + UV.y * 26.0 - clock * fast * 3.2, UV.y * 34.0 - clock * 1.5), 12.0) * 0.38;
		float body = smoothstep(0.2 + UV2.x * 0.11, 0.32 + UV2.x * 0.13, sand);
		float shade = clamp(light * 0.75 + (sand - 0.45) * 0.9, 0.0, 1.0);
		ALBEDO = mix(dark, lit, floor(shade * 5.0 + 0.5) / 5.0);
		ALPHA = body * (0.96 - UV2.x * 0.2) * smoothstep(1.0, 0.72, UV.y);
	}
}
