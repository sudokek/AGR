shader_type spatial;
render_mode cull_disabled;
// The road's own look stays as it is: weather, holes and the like only go over it.
// UV.x: metres right of centre. UV.y: metres along the track.
// COLOR.r / COLOR.g: energy strip on the left / right. COLOR.b: curve, 0.5 = straight.
// COLOR.a: 0 under a roof, where no weather reaches.
uniform float track_length = 1000.0;
// How much wider the road is than the 30.56 m these markings are laid out for.
uniform float widen = 1.0;
// How much further apart its cross lines and dashes are than on a road of the size it is drawn in.
uniform float apart = 1.0;
// Where an energy strip starts and ends, from the middle, before widening.
uniform vec2 energy = vec2(2.58, 13.02);
// Weather, 0 to 1.
// The color of the lines, which goes with the scenery.
uniform vec3 lines = vec3(0.1, 0.7, 1.0);
uniform float wet = 0.0;
// Where the road breaks away: from and to across it, and from and to along it. Then its edge
// as points (across, along), whether it is gone yet, how far the cracks have come before that,
// and how much its edge glows.
uniform vec4 hole = vec4(0.0);
uniform vec2 rim[16];
uniform bool gone = false;
uniform float cracks = 0.0;
uniform float hot = 1.0;
// How it shines along the lap: from where to where, how much, and 1 where no sky can be in it,
// see scripts/road_shine.gd.
uniform vec4 stretches[24];
uniform int shine_count = 0;
varying float shine;
varying float roofed;
varying vec2 for_lights;
uniform float snow = 0.0;
uniform float heat = 0.0;
#include "res://shaders/gloss.gdshaderinc"
varying vec4 info;

void vertex() {
	info = COLOR;
	shine = 0.0;
	roofed = 0.0;
	for (int i = 0; i < shine_count; i++) {
		// They run into each other over 30 metres.
		float here = smoothstep(stretches[i].x - 15.0, stretches[i].x + 15.0, UV.y) - smoothstep(stretches[i].y - 15.0, stretches[i].y + 15.0, UV.y);
		shine += stretches[i].z * here;
		roofed += stretches[i].w * here;
	}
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

// 1 on the cracks between shards of road.
float cracked(vec2 p, float wide) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float one = 9.0;
	float two = 9.0;
	for (int i = 0; i < 9; i++) {
		vec2 next = vec2(float(i % 3 - 1), float(i / 3 - 1));
		float far = length(next + vec2(hash(cell + next), hash(cell + next + 17.0)) - f);
		two = min(two, max(one, far));
		one = min(one, far);
	}
	return 1.0 - smoothstep(wide, wide * 2.2, two - one);
}

void fragment() {
	float x = UV.x / widen;
	float s = UV.y;
	vec3 torn = vec3(0.0);
	float burnt = 0.0;
	float wide = fwidth(UV.y);
	if (hole.y > hole.x && UV.x > hole.x - 9.0 && UV.x < hole.y + 9.0 && UV.y > hole.z - 12.0 && UV.y < hole.w + 12.0) {
		bool inside = false;
		float away = 1e6;
		for (int i = 0; i < 16; i++) {
			vec2 a = rim[i];
			vec2 b = rim[(i + 1) % 16];
			vec2 off = UV - a - (b - a) * clamp(dot(UV - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
			away = min(away, dot(off, off));
			if ((a.y > UV.y) != (b.y > UV.y) && UV.x < (b.x - a.x) * (UV.y - a.y) / (b.y - a.y) + a.x) {
				inside = !inside;
			}
		}
		away = sqrt(away);
		if (inside && gone) {
			discard;
		}
		float near = inside ? 1.0 : 1.0 - smoothstep(0.0, 9.0, away);
		float line = cracked(UV / 5.0, 0.035 + min(wide, 4.0) * 0.02) * near * near;
		float edge = gone ? 1.0 - smoothstep(0.35 + wide * 0.5, 0.9 + wide, away) : 0.0;
		burnt = near * cracks * 0.6;
		torn = vec3(1.0, 0.33, 0.04) * (line * cracks * 2.6 + edge * 3.5) * hot;
	}
	vec3 base = vec3(0.045, 0.05, 0.075);
	base *= 1.0 - 0.45 * band(mod(s, 12.0 * apart), 6.0 * apart, 0.25);
	base *= 1.0 + 0.5 * step(0.5, fract(s / 48.0 / apart));
	vec3 glow = vec3(0.0);

	// Lane dashes and edge lines.
	float dash = band(mod(s, 30.0 * apart), 15.0 * apart, 6.0 * apart);
	glow += mix(lines, vec3(1.0), 0.45) * dash * (band(x, -5.0, 0.18) + band(x, 5.0, 0.18)) * 0.9;
	glow += lines * band(abs(x), 14.4, 0.25) * 1.6;

	// Close-set ticks by the edges and faint bars across, to rush past underneath.
	glow += lines * band(mod(s, 10.0 * apart), 5.0 * apart, 0.6) * band(abs(x), 13.0, 0.9) * 1.1;
	glow += mix(lines, vec3(0.7), 0.4) * band(mod(s, 20.0 * apart), 10.0 * apart, 0.35) * step(abs(x), 11.5) * 0.22;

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

	// Start line.
	float from_line = min(s, track_length - s);
	float checker = mod(floor(x / 1.5) + floor(s / 1.5), 2.0);
	float line = step(from_line, 3.0);
	ALBEDO = mix(base * (1.0 - burnt), vec3(checker), line);
	EMISSION = mix(glow * (1.0 - burnt), vec3(checker) * 0.6, line) + torn;
	ROUGHNESS = mix(mix(0.7, 0.32, damp), 0.04, damp * puddle);
	SPECULAR = mix(0.2, 0.7, damp);
	for_lights = vec2(ROUGHNESS, SPECULAR);
	if (gloss.w > 0.5) {
		// Rain and snow stay as they are.
		float dry = 1.0 - max(damp, drift);
		float does = clamp(shine, 0.0, 1.0) * dry;
		// Well laid asphalt smears the lights, a soft mirror shows them, a polished floor shows all.
		// The road's own colors stay.
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.45, 0.25, clamp(shine - 1.0, 0.0, 1.0)), 0.12, clamp(shine - 2.0, 0.0, 1.0)), does);
		SPECULAR = mix(SPECULAR, mix(0.6, 0.5, clamp(shine - 1.0, 0.0, 1.0)), does);
		// Under a roof there is no sky in it.
		RADIANCE = vec4(0.0, 0.0, 0.0, clamp(shine, 0.0, 1.0) * max(1.0 - info.a, roofed));
	}
	METALLIC = 0.0;
}

// The sun and the lamps shine on it as softly as ever, however well it mirrors. The sun would be
// a hard white spot on it otherwise. This is what the engine does by itself (GGX), with the
// roughness from before the shine.
void light() {
	float across = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += across * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_way = normalize(VIEW + LIGHT);
	float a = for_lights.x * for_lights.x;
	float to_half = clamp(dot(NORMAL, half_way), 0.0, 1.0);
	float spread = a / (1.0 + (a * a - 1.0) * to_half * to_half);
	float seen = 0.5 / max(mix(2.0 * across * max(dot(NORMAL, VIEW), 0.0001), across + max(dot(NORMAL, VIEW), 0.0001), a), 0.0001);
	float facing = 0.16 * for_lights.y * for_lights.y;
	float slant = pow(1.0 - clamp(dot(LIGHT, half_way), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += across * spread * spread / PI * seen * mix(facing, clamp(50.0 * facing, 0.0, 1.0), slant) * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
