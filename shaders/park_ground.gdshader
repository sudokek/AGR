shader_type spatial;
// The ground of a theme park, see ThemePark: broad lit paths between blocks, with a ride, a
// lawn, a square or a pool on each. ThemePark.plot_at and plot_kind work the same blocks out.
const float PLOT = 92.0;
const float PATH = 9.0;
// The colors of the land, all in one place.
uniform vec3 slab_a = vec3(0.50, 0.33, 0.36);
uniform vec3 slab_b = vec3(0.62, 0.45, 0.42);
uniform vec3 square_a = vec3(0.30, 0.22, 0.40);
uniform vec3 square_b = vec3(0.48, 0.34, 0.50);
uniform vec3 lawn_a = vec3(0.07, 0.24, 0.10);
uniform vec3 lawn_b = vec3(0.10, 0.31, 0.12);
uniform vec3 sand = vec3(0.52, 0.40, 0.24);
uniform vec3 pool_color = vec3(0.04, 0.34, 0.46);
varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz + vec2(26.0 * sin(world.z / 190.0), 26.0 * sin(world.x / 230.0));
	vec2 plot = floor(p / PLOT);
	vec2 inside = p - plot * PLOT;
	vec2 near = min(inside, PLOT - inside);
	float edge = min(near.x, near.y);
	float along = near.x < near.y ? inside.y : inside.x;
	float kind = mod(plot.x * 3.0 + plot.y * 7.0 + mod(plot.x * plot.y, 5.0), 10.0);
	float soft = max(fwidth(p.x), fwidth(p.y));
	float far = smoothstep(1.0, 5.0, soft);
	// The path: slabs in two colors, with a darker middle.
	vec2 slab = floor(p / 3.0);
	float check = mix(mod(slab.x + slab.y, 2.0), 0.5, smoothstep(0.7, 2.0, soft));
	vec3 path = mix(slab_a, slab_b, check);
	path = mix(path, vec3(0.34, 0.16, 0.30), step(edge, 1.6));
	vec2 middle = inside - PLOT * 0.5;
	float out_from = length(middle);
	vec3 block;
	float shine = 0.0;
	if (kind < 5.0) {
		// A square with rings round its ride.
		float ring = mix(step(0.5, fract(out_from / 9.0)), 0.5, smoothstep(2.0, 6.0, soft));
		block = mix(square_a, square_b, ring);
	} else if (kind < 8.0) {
		// A lawn that is mown in stripes, with a bed of flowers round it.
		float mown = mix(step(0.5, fract(p.x / 8.0)), 0.5, smoothstep(2.0, 5.0, soft));
		block = mix(lawn_a, lawn_b, mown);
		float bed = step(edge, PATH + 4.5);
		float flower = hash(floor(p / 0.9));
		vec3 petal = flower > 0.66 ? vec3(0.95, 0.2, 0.4) : flower > 0.33 ? vec3(1.0, 0.75, 0.15) : vec3(0.75, 0.35, 0.95);
		block = mix(block, mix(petal, vec3(0.7, 0.35, 0.35), far), bed * 0.8);
	} else if (kind < 9.0) {
		// A pool, lit from below.
		float ripple = sin(p.x * 0.5 + TIME * 1.3) * sin(p.y * 0.43 - TIME);
		block = pool_color + 0.05 * ripple * (1.0 - far);
		shine = 0.55;
	} else {
		block = sand;
	}
	float on_path = 1.0 - smoothstep(PATH - soft * 0.5, PATH + max(soft * 0.5, 0.05), edge);
	vec3 base = mix(block, path, on_path);
	// Pools of light under the lamps, and bulbs along both edges of every path.
	float lamp = length(vec2(edge - PATH, (fract(along / 23.0) - 0.5) * 23.0));
	float pool = exp(-lamp * lamp / 70.0);
	float bulb = smoothstep(1.1, 0.4, abs(edge - PATH)) * mix(step(0.55, fract(along / 2.6)), 0.45, smoothstep(0.6, 1.6, soft));
	ALBEDO = base * 0.62;
	ROUGHNESS = kind >= 8.0 && kind < 9.0 && on_path < 0.5 ? 0.15 : 0.7;
	EMISSION = base * (0.05 + mix(pool, 0.3, far) * 1.5) * vec3(1.0, 0.72, 0.45) + base * shine * (1.0 - on_path) + vec3(1.0, 0.72, 0.32) * bulb * 2.0;
}
