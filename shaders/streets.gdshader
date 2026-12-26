shader_type spatial;
// The floor of a city, far below the road: streets in a grid, blocks between them, lane
// lines, crossings and cars on their way. The grid is Scenery.BLOCK metres, and the
// buildings stand on its lots.
uniform vec3 block : source_color = vec3(0.5);
uniform vec3 paved : source_color = vec3(0.4);
uniform vec3 street : source_color = vec3(0.2);
uniform float grid = 252.0;
uniform float street_width = 42.0;
// 0 by day. At night the lamps and the cars' lights are what shows.
uniform float night = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// 1 inside a band, soft over a pixel, and fading out where it is too thin to draw.
float band(float value, float middle, float half_width) {
	float soft = max(fwidth(value), 0.001);
	return (1.0 - smoothstep(half_width - soft * 0.5, half_width + soft * 0.5, abs(value - middle))) * clamp(half_width * 3.0 / soft, 0.0, 1.0);
}

// Cars along one street. x: metres from its middle, s: metres along it. The color of a
// car, and in w whether there is one. toward: more than 0 if whoever looks is further along.
vec4 cars(float x, float s, float id, float toward) {
	vec4 found = vec4(0.0);
	for (int lane = 0; lane < 4; lane++) {
		float at = -13.5 + 9.0 * float(lane);
		float way = lane < 2 ? 1.0 : -1.0;
		float along = s * way - TIME * (22.0 + 5.0 * float(lane)) + id * 91.0;
		float cell = floor(along / 34.0);
		float seed = hash(vec2(cell, id * 7.0 + float(lane)));
		float here = band(x, at, 1.9) * band(fract(along / 34.0) * 34.0, 17.0, 4.2) * step(0.45, seed);
		vec3 paint = seed > 0.9 ? vec3(0.8, 0.15, 0.1) : seed > 0.8 ? vec3(0.95, 0.7, 0.1) : seed > 0.65 ? vec3(0.9) : vec3(0.1, 0.25, 0.5);
		// At night: white in front, red behind.
		vec3 lamp = way * toward > 0.0 ? vec3(1.0, 0.92, 0.75) : vec3(1.0, 0.12, 0.05);
		found = mix(found, vec4(mix(paint, lamp, night), 1.0), here);
	}
	return found;
}

void fragment() {
	vec2 cell = floor(world.xz / grid);
	vec2 inside = (fract(world.xz / grid) - 0.5) * grid;
	// From the middle of the nearest street of each direction.
	vec2 from_street = grid * 0.5 - abs(inside);
	vec2 side = -sign(inside) * from_street;
	float half_street = street_width * 0.5;
	vec2 in_street = vec2(band(from_street.x, 0.0, half_street), band(from_street.y, 0.0, half_street));
	float road = max(in_street.x, in_street.y);
	float crossing = in_street.x * in_street.y;

	// Blocks: four lots with paths between them, some of them green or paved darker.
	vec2 lot = floor(world.xz / grid * 2.0);
	float tone = hash(lot);
	vec3 base = mix(block, paved, step(0.6, tone) * 0.6) * (0.9 + 0.2 * hash(lot + 17.0));
	base *= 1.0 - 0.18 * max(band(inside.x, 0.0, 2.5), band(inside.y, 0.0, 2.5));
	vec3 ground = mix(base, street, road);
	// The kerb.
	float kerb = max(band(from_street.x, half_street, 1.2), band(from_street.y, half_street, 1.2)) * (1.0 - min(in_street.x + in_street.y, 1.0) * 0.5);
	ground = mix(ground, block * 1.15, kerb * 0.6 * (1.0 - crossing));

	// Lines: a double one in the middle, dashes between the lanes, stripes before a crossing.
	vec3 paint = vec3(0.92);
	float line_x = band(abs(from_street.x), 1.0, 0.35) + band(abs(from_street.x), 9.0, 0.35) * step(0.5, fract(world.z / 14.0));
	float line_z = band(abs(from_street.y), 1.0, 0.35) + band(abs(from_street.y), 9.0, 0.35) * step(0.5, fract(world.x / 14.0));
	float stripes_x = band(from_street.y, half_street + 5.0, 3.0) * step(0.5, fract(side.x / 4.0)) * in_street.x;
	float stripes_z = band(from_street.x, half_street + 5.0, 3.0) * step(0.5, fract(side.y / 4.0)) * in_street.y;
	float lines = clamp((line_x * in_street.x + line_z * in_street.y) * (1.0 - crossing) + stripes_x + stripes_z, 0.0, 1.0);
	ground = mix(ground, paint, lines * mix(0.85, 0.3, night));

	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec4 car = vec4(0.0);
	if (in_street.x > 0.5) {
		car = cars(side.x, world.z, cell.x + step(0.0, inside.x), eye.z);
	}
	if (in_street.y > 0.5) {
		vec4 other = cars(side.y, world.x, cell.y + step(0.0, inside.y) + 50.0, eye.x);
		car = mix(car, other, other.a);
	}
	ground = mix(ground, car.rgb, car.a);

	// Lamps along both sides of a street, as pools of light.
	vec2 lamp_x = vec2(from_street.x - half_street, (fract(world.z / 42.0) - 0.5) * 42.0);
	vec2 lamp_z = vec2(from_street.y - half_street, (fract(world.x / 42.0) - 0.5) * 42.0);
	float pools = exp(-dot(lamp_x, lamp_x) / 90.0) + exp(-dot(lamp_z, lamp_z) / 90.0);
	ALBEDO = ground;
	EMISSION = night * (vec3(1.0, 0.62, 0.28) * pools * 0.35 + car.rgb * car.a * 1.3);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
