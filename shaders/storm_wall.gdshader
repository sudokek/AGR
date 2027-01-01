shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// The sandstorm along the horizon, see DustDevils. It stays round the camera. UV is in metres,
// along it and up. The dust is puffs piled on each other, each lit like a ball.
uniform vec3 sun = vec3(0.4, 0.5, 0.75);
uniform vec3 lit : source_color = vec3(0.99, 0.64, 0.36);
uniform vec3 dark : source_color = vec3(0.5, 0.25, 0.18);
uniform vec3 foot : source_color = vec3(0.94, 0.7, 0.47);
uniform float tall = 1900.0;
uniform float ends = 10000.0;
varying vec3 out_of_it;

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// How high the storm is there.
float top(float x) {
	float side = abs(x) / ends;
	return tall * (0.72 + 0.16 * sin(x * 0.0011 + 1.0) + 0.1 * sin(x * 0.0027)) * (1.0 - 0.9 * smoothstep(0.4, 1.0, side));
}

// The puff in front at a place: which way it faces, and how far inside its rim the place is.
vec4 puff(vec2 at, float size, float above) {
	vec2 cell = floor(at / size);
	vec4 best = vec4(0.0);
	float front = -1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 which = cell + vec2(float(x), float(y));
			vec2 dice = hash(which);
			vec2 middle = (which + 0.2 + dice * 0.6 + 0.12 * sin(TIME * 0.12 + dice.yx * 6.3)) * size;
			if (middle.y > top(middle.x) + above) {
				continue;
			}
			float wide = size * (0.72 + 0.28 * dice.x);
			vec2 off = (at - middle) / wide;
			float inside = 1.0 - dot(off, off);
			if (inside <= 0.0) {
				continue;
			}
			// Lower ones lie in front of higher ones.
			float near = sqrt(inside) + dice.y * 0.4 - middle.y / size * 0.25 + cell.y * 0.25;
			if (near > front) {
				front = near;
				best = vec4(off, sqrt(inside), inside);
			}
		}
	}
	return best;
}

void vertex() {
	VERTEX.xz += CAMERA_POSITION_WORLD.xz;
	out_of_it = NORMAL;
}

void fragment() {
	vec4 big = puff(UV, 620.0, 0.0);
	vec4 small = puff(UV + big.xy * 90.0, 230.0, 190.0);
	vec3 out_flat = normalize(out_of_it);
	vec3 along = normalize(cross(vec3(0.0, 1.0, 0.0), out_flat));
	vec3 turned = big.xyz * 0.65 + small.xyz * 0.5 + vec3(0.0, 0.0, 0.12);
	vec3 normal = normalize(along * turned.x + vec3(0.0, 1.0, 0.0) * turned.y + out_flat * turned.z);
	float light = dot(normal, normalize(sun)) * 0.62 + 0.34;
	light = clamp(light, 0.0, 1.0);
	vec3 color = mix(dark, lit, mix(light, floor(light * 6.0 + 0.5) / 6.0, 0.6));
	// Low down it goes over into the dust that lies over the land.
	ALBEDO = mix(foot, color, smoothstep(0.0, 800.0, UV.y) * 0.92);
	float there = max(smoothstep(0.0, 0.22, big.w), smoothstep(0.0, 0.35, small.w));
	ALPHA = there * smoothstep(1.0, 0.75, abs(UV.x) / ends);
}
