shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The sky after a shower, see RainbowSky: clear air and a low sun on one side, the rain cloud on the
// other, and the two bows on it, round the point straight across from the sun. All of it goes by
// the way a pixel looks, so it is as far away as the sky itself.
uniform vec3 sun = vec3(0.4, 0.25, -0.85);
uniform float there = 1.0;
// The sky's own colors, which also light the land and lie in the wet road. Those are warmer than
// what is seen overhead: heaven.
uniform vec3 top : source_color = vec3(0.6, 0.7, 0.55);
uniform vec3 horizon : source_color = vec3(1.0, 0.85, 0.55);
uniform vec3 land : source_color = vec3(0.7, 0.6, 0.4);
uniform vec3 mist : source_color = vec3(0.85, 0.85, 0.6);
uniform vec3 heaven : source_color = vec3(0.1, 0.48, 0.54);
uniform vec3 rain : source_color = vec3(0.24, 0.38, 0.42);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 cloud_dark : source_color = vec3(0.33, 0.45, 0.49);
uniform vec3 gold : source_color = vec3(1.0, 0.8, 0.46);
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.25);
// Where the bands of the bows lie, in degrees from that point. Wider than real ones, so that they
// are seen at speed.
uniform vec2 first = vec2(38.6, 43.4);
uniform vec2 second = vec2(50.0, 55.6);
varying vec3 way;

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// The colors of the bow, from its inner edge (0) to its outer one (1), in flat bands.
vec3 band(float across) {
	const vec3 colors[7] = {vec3(0.36, 0.16, 0.62), vec3(0.13, 0.25, 0.85), vec3(0.06, 0.58, 0.86), vec3(0.12, 0.74, 0.3), vec3(0.98, 0.86, 0.16), vec3(1.0, 0.45, 0.07), vec3(0.95, 0.14, 0.1)};
	float at = clamp(across, 0.0, 0.9999) * 7.0;
	int which = int(at);
	// Flat in its middle, and a short way over into the next.
	return mix(colors[which], colors[min(which + 1, 6)], smoothstep(0.62, 1.0, fract(at)));
}

// How high the cloud stands at a place along it. Both in about degrees, from its own middle.
float tall(float along) {
	return (34.0 + 6.0 * sin(along * 0.07 + 0.6) + 3.5 * sin(along * 0.17)) - 66.0 * smoothstep(30.0, 92.0, abs(along));
}

// The puff in front at a place: which way it faces, and how far inside its rim the place is.
vec4 puff(vec2 at, float size, float above) {
	vec2 cell = floor(at / size);
	vec4 best = vec4(0.0);
	float front = -9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 which = cell + vec2(float(x), float(y));
			vec2 dice = hash(which);
			vec2 middle = (which + 0.2 + dice * 0.6) * size;
			if (middle.y > tall(middle.x) + above) {
				continue;
			}
			vec2 off = (at - middle) / (size * (0.72 + 0.28 * dice.x));
			float inside = 1.0 - dot(off, off);
			// Lower ones lie in front of higher ones.
			float near = sqrt(max(inside, 0.0)) + dice.y * 0.4 - float(y) * 0.25;
			if (inside > 0.0 && near > front) {
				front = near;
				best = vec4(off, sqrt(inside), inside);
			}
		}
	}
	return best;
}

void vertex() {
	way = VERTEX;
	// Behind everything else, and behind the ring too.
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	// The plain sky, just as the engine paints it from the same two colors.
	float up = 1.0 - pow(1.0 - clamp(high / 90.0, 0.0, 1.0), 6.667);
	vec3 plain = mix(horizon, top, up);
	vec3 color = mix(horizon, heaven, up);

	// The sun, and the gold it spreads in the wet air.
	float near = clamp(dot(to, sun), 0.0, 1.0);
	color = mix(color, gold, 0.85 * pow(near, 4.0));
	color = mix(color, glow, 0.95 * pow(near, 11.0));
	color += glow * (0.35 * pow(near, 60.0) + 0.9 * pow(near, 900.0));
	color = mix(color, vec3(1.9, 1.7, 1.25), smoothstep(0.9982, 0.9984, near));

	// The shower. It is laid out flat round a point over the horizon across from the sun, so that
	// its puffs stay round all over.
	vec2 flat_sun = normalize(sun.xz);
	vec3 middle = normalize(vec3(-flat_sun.x, 0.47, -flat_sun.y));
	vec3 side = vec3(flat_sun.y, 0.0, -flat_sun.x);
	float front = dot(to, middle);
	if (to.y > -0.02 && front > -0.2) {
		vec2 at = degrees(2.0 * vec2(dot(to, side), dot(to, cross(side, middle))) / (1.0 + front));
		float top_here = tall(at.x);
		// A curtain of rain under it, in a few slanting sheets.
		float falls = at.x + at.y * 0.35;
		float sheets = sin(falls * 0.21 + 1.3) * 0.5 + sin(falls * 0.53) * 0.3 + sin(falls * 1.27 + 2.0) * 0.2;
		float covers = (1.0 - smoothstep(44.0, 80.0, abs(at.x) + sheets * 5.0)) * (1.0 - smoothstep(-10.0, 0.0, at.y - top_here));
		color = mix(color, rain * (1.0 + 0.1 * sheets), covers);
		vec4 big = puff(at, 17.0, -3.0);
		vec4 small = puff(at, 7.5, 2.5);
		// Lit by the low sun: bright heads, dark bellies.
		vec3 turned = big.xyz * 0.85 + small.xyz * 0.32;
		float light = 0.2 + turned.y * 0.48 + turned.z * 0.24 - turned.x * 0.1 + 0.012 * (at.y - top_here + 14.0);
		light = clamp(mix(light, floor(light * 6.0 + 0.5) / 6.0, 0.75), 0.0, 1.0);
		float heaped = max(smoothstep(0.0, 0.08, big.w), smoothstep(0.0, 0.14, small.w));
		// The heaps lie on top, and the rain hangs out of them.
		heaped *= smoothstep(-22.0, -11.0, at.y - top_here + sheets * 3.0) * (1.0 - smoothstep(72.0, 95.0, abs(at.x)));
		color = mix(color, mix(cloud_dark, cloud_lit, light), heaped);
	}

	// The bows. Between them the sky is darker than inside the first.
	float off = degrees(acos(clamp(-dot(to, sun), -1.0, 1.0)));
	if (off < 60.0) {
		color *= 1.0 - 0.16 * smoothstep(first.y - 1.0, first.y + 0.5, off) * (1.0 - smoothstep(second.x - 1.0, second.x + 4.0, off));
		color += vec3(0.075, 0.08, 0.07) * (1.0 - smoothstep(first.x - 14.0, first.x + 1.0, off));
		float one = (off - first.x) / (first.y - first.x);
		float two = (off - second.x) / (second.y - second.x);
		float edge_one = smoothstep(-0.16, 0.08, one) * (1.0 - smoothstep(0.94, 1.1, one));
		float edge_two = smoothstep(-0.14, 0.08, two) * (1.0 - smoothstep(0.92, 1.14, two));
		color = mix(color, band(one) * 1.05, 0.58 * edge_one);
		color = mix(color, band(1.0 - two), 0.2 * edge_two);
	}

	// It all stands in the mist over the land.
	color = mix(color, mix(mist, glow, smoothstep(0.55, 0.95, near)), 1.0 - smoothstep(-1.0, 7.0, high));
	color = to.y < -0.02 ? mix(land, mist, there) : mix(plain, color, there);
	ALBEDO = color;
}
