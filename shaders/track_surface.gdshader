shader_type spatial;
render_mode cull_disabled;
// UV.x: metres right of centre. UV.y: metres along the track.
// COLOR.r / COLOR.g: energy strip on the left / right. COLOR.b: curve, 0.5 = straight.
// COLOR.a: 0 under a roof, where no weather reaches.
uniform float track_length = 1000.0;
// How much wider the road is than the 30.56 m these markings are laid out for.
uniform float widen = 1.0;
// Where an energy strip starts and ends, from the middle, before widening.
uniform vec2 energy = vec2(2.58, 13.02);
// Weather, 0 to 1.
// The color of the lines, which goes with the scenery.
uniform vec3 lines = vec3(0.1, 0.7, 1.0);
uniform float wet = 0.0;
uniform float snow = 0.0;
uniform float heat = 0.0;
varying vec4 info;

void vertex() {
	info = COLOR;
}

float band(float value, float centre, float half_width) {
	float soft = max(fwidth(value), 0.001);
	return 1.0 - smoothstep(half_width - soft, half_width + soft, abs(value - centre));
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

// Plates of different shades and long scrapes, so that there is always something rushing
// past right in front of the ship. None of it repeats, or it would seem to stand still
// or run backwards at some speeds. Gone where it would be too small to see.
float wear(float x, float s) {
	float fine = fwidth(s);
	float column = floor(x / 0.8 + 0.37);
	float plate = hash(vec2(column, floor(s / 5.5 + hash(vec2(column, 3.0)) * 9.0)));
	float shade = mix(0.6, 1.9, plate * plate) - 1.0;
	float thread = floor(x / 0.13 + 0.5);
	float along = s / 21.0 + hash(vec2(thread, 7.0));
	float scrape = step(0.8, hash(vec2(thread, floor(along) + 11.0)));
	float ends = smoothstep(0.0, 0.25, fract(along)) * smoothstep(1.0, 0.6, fract(along));
	scrape *= ends * (1.0 - smoothstep(0.08, 0.25, fwidth(x)));
	return shade * (1.0 - smoothstep(1.2, 4.0, fine)) + scrape * 2.6 * (1.0 - smoothstep(4.0, 12.0, fine));
}

void fragment() {
	float x = UV.x / widen;
	float s = UV.y;
	vec3 base = vec3(0.045, 0.05, 0.075);
	base *= 1.0 - 0.45 * band(mod(s, 12.0), 6.0, 0.25);
	base *= 1.0 + 0.5 * step(0.5, fract(s / 48.0));
	vec3 glow = vec3(0.0);

	// Lane dashes and edge lines.
	float dash = band(mod(s, 30.0), 15.0, 6.0);
	glow += mix(lines, vec3(1.0), 0.45) * dash * (band(x, -5.0, 0.18) + band(x, 5.0, 0.18)) * 0.9;
	glow += lines * band(abs(x), 14.4, 0.25) * 1.6;

	// Close-set ticks by the edges and faint bars across, to rush past underneath.
	glow += lines * band(mod(s, 10.0), 5.0, 0.6) * band(abs(x), 13.0, 0.9) * 1.1;
	glow += mix(lines, vec3(0.7), 0.4) * band(mod(s, 20.0), 10.0, 0.35) * step(abs(x), 11.5) * 0.22;

	// Chevrons on the outside of corners, pointing the way the road goes.
	float curve = info.b - 0.5;
	float strength = smoothstep(0.1, 0.2, abs(curve));
	float outer = -sign(curve) * x;
	float arrow = fract((s + abs(outer - 11.5) * 1.2) / 9.0);
	glow += vec3(1.0, 0.35, 0.05) * strength * step(9.3, outer) * step(outer, 13.7) * step(0.55, arrow) * 1.5;

	// Energy strip.
	float strip = info.r * step(-energy.y, x) * step(x, -energy.x) + info.g * step(energy.x, x) * step(x, energy.y);
	float flow = 0.35 + 0.65 * smoothstep(0.3, 1.0, fract(s / 14.0 - TIME * 1.5));
	glow = mix(glow, vec3(0.1, 1.0, 0.45) * flow * 1.4, step(0.5, strip));

	// Weather. Snow lies deepest by the walls, where nobody flies.
	float patches = noise(vec2(x * 0.35, s * 0.045)) * 0.65 + noise(vec2(x * 0.9, s * 0.14)) * 0.35;
	float puddle = smoothstep(0.4, 0.62, patches) * info.a;
	float damp = wet * info.a;
	float drift = snow * info.a * smoothstep(0.35, 0.75, patches * 0.6 + smoothstep(4.0, 15.0, abs(x)) * 0.6);
	base = mix(base * (1.0 - 0.45 * damp), vec3(0.62, 0.68, 0.8), drift);
	base = mix(base, vec3(0.2, 0.115, 0.06) * (0.7 + 0.6 * patches), heat * 0.65);
	glow *= 1.0 - 0.75 * drift;
	float worn = wear(x, s) * mix(1.0, 0.3, drift) * (1.0 - 0.8 * step(0.5, strip));
	base = base * (1.0 + worn) + vec3(0.03, 0.032, 0.042) * max(worn, 0.0) * (1.0 - drift);

	// Start line.
	float from_line = min(s, track_length - s);
	float checker = mod(floor(x / 1.5) + floor(s / 1.5), 2.0);
	float line = step(from_line, 3.0);
	ALBEDO = mix(base, vec3(checker), line);
	EMISSION = mix(glow, vec3(checker) * 0.6, line);
	ROUGHNESS = mix(mix(0.7, 0.32, damp), 0.04, damp * puddle);
	SPECULAR = mix(0.2, 0.7, damp);
	METALLIC = 0.0;
}
