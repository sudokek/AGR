shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// The mountains of acid pools, see AcidPools. They have a thinner air of their own, as the haze of
// the land would leave nothing of them. UV.x is 1 for acid that runs, 0.75 where it only hangs and 0
// for the mineral, and UV.y how far it has run down (m).
uniform vec3 sun = vec3(0.0, 0.3, -1.0);
uniform vec3 mist : source_color = vec3(0.25, 0.17, 0.4);
uniform float there = 1.0;
uniform float high = 1250.0;
// What the mineral is colored by in the light and in the shade, and how bright the acid is.
uniform vec3 warm : source_color = vec3(1.0, 0.95, 0.66);
uniform vec3 cold : source_color = vec3(0.42, 0.46, 0.3);
uniform float glow = 1.08;
// How thick the air is (1 / m).
uniform float air = 0.00006;
varying vec3 facing;
varying vec3 world;
varying float up;
varying float far;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float zigzag(float x) {
	return abs(fract(x) - 0.5) * 2.0;
}

// How thick the acid is in strands beside each other, each so wide and long and fast (m/s). They
// come down with a point in front and get thinner behind.
float strands(vec2 at, float wide, float long, float fast, float time) {
	float row = floor(at.x / wide);
	float dice = hash(vec2(row, wide));
	float aside = zigzag(at.x / wide);
	float run = (at.y - time * fast * (0.85 + 0.3 * dice)) / (long * (0.75 + 0.5 * fract(dice * 7.3))) + dice * 9.0 + aside * 0.12;
	return smoothstep(0.0, 0.8, fract(run)) * (0.5 + 0.5 * hash(vec2(floor(run), row)));
}

void vertex() {
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = VERTEX.y / high;
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec3 faces = normalize(facing);
	float light = clamp(dot(faces, sun) * 0.5 + 0.5, 0.0, 1.0);
	// The mineral grew in uneven layers. Far off they would only flicker, so they fade.
	float layer = (world.y + 12.0 * zigzag(world.x / 131.0) + 9.0 * zigzag(world.z / 97.0)) / 15.0;
	float near = 1.0 - smoothstep(0.2, 0.5, fwidth(layer));
	float tone = hash(vec2(floor(layer), 3.0));
	vec3 rock = COLOR.rgb * mix(cold, warm, light * light) * (1.0 + near * (tone - 0.55) * 0.42);
	// The acid comes down in strands, in a few flat tones. In a pool it lies still.
	float across = dot(world.xz, vec2(-faces.z, faces.x)) / max(length(faces.xz), 0.1);
	float time = TIME * step(0.9, UV.x);
	float thick = max(strands(vec2(across, UV.y), 10.0, 130.0, 20.0, time), strands(vec2(across + 7.0, UV.y), 23.0, 210.0, 28.0, time));
	thick = floor(thick * 4.0 + 0.5) / 4.0;
	float runs = (1.0 - smoothstep(0.2, 0.6, fwidth(across) / 10.0)) * step(abs(faces.y), 0.8);
	vec3 acid = COLOR.rgb * glow * mix(1.0, 0.66 + 0.42 * thick, runs);
	acid = mix(acid, vec3(1.0), runs * 0.13 * step(0.9, thick));
	vec3 color = mix(rock, acid, step(0.5, UV.x));
	float hidden = 1.0 - exp(-far * air);
	hidden = max(hidden, 0.55 * (1.0 - smoothstep(0.0, 0.16, up)) * smoothstep(900.0, 3000.0, far));
	ALBEDO = mix(mix(color, mist, hidden), mist, 1.0 - there);
}
