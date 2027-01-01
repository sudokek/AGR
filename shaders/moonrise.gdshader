shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// A big low moon, see Moonrise: a disc of flat facets, the warm light round it, and long thin
// clouds that lie across it. UV.x and UV.y go over the whole picture, which is `room` times as
// wide as the moon.
uniform vec3 way = vec3(0.0, 0.2, -1.0);
uniform float reach = 1.0;
uniform float room = 5.0;
uniform float away = 6000.0;
uniform float hidden = 0.0;
uniform vec3 bright : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 dark : source_color = vec3(0.84, 0.6, 0.43);
uniform vec3 low : source_color = vec3(0.93, 0.5, 0.36);
uniform vec3 light : source_color = vec3(1.0, 0.78, 0.58);
uniform vec3 air : source_color = vec3(0.36, 0.68, 0.72);
uniform vec3 cloud : source_color = vec3(0.13, 0.26, 0.36);

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// The facet a place lies in: its two numbers.
vec2 facet(vec2 at) {
	vec2 cell = floor(at);
	vec2 best = vec2(0.0);
	float near = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 which = cell + vec2(float(x), float(y));
			vec2 dice = hash(which);
			vec2 off = which + dice - at;
			float far = dot(off, off);
			if (far < near) {
				near = far;
				best = which + dice;
			}
		}
	}
	return best;
}

void vertex() {
	vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	VERTEX = CAMERA_POSITION_WORLD + (way + (side * VERTEX.x + up * VERTEX.y) * reach) * away;
}

void fragment() {
	vec2 at = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * room;
	float out_at = length(at);
	float soft = fwidth(out_at);
	// Its seas: facets that lie in a few wide, dark patches.
	vec2 middle = facet(at * 4.5 + 20.0);
	vec2 spot = (middle - 20.0) / 4.5;
	float sea = smoothstep(0.52, 0.3, length(spot - vec2(-0.32, 0.28))) + smoothstep(0.42, 0.22, length(spot - vec2(0.3, 0.05))) + smoothstep(0.36, 0.18, length(spot - vec2(-0.12, -0.5)));
	float shade = clamp(min(sea, 1.0) * 0.85 + (hash(middle).x - 0.5) * 0.22, 0.0, 1.0);
	vec3 color = mix(bright, dark, shade);
	// The air is thick low down, so its foot is redder and melts into the sky.
	float down = smoothstep(0.45, -1.0, at.y);
	color = mix(color, low, down * 0.6);
	float disc = smoothstep(1.0 + soft, 1.0 - soft, out_at);
	// Warm close to it, and the color of the air farther out.
	float rim = max(out_at - 1.0, 0.0);
	float around = (exp(-rim * 5.0) * 0.4 + exp(-rim * 0.9) * 0.38) * smoothstep(room, room * 0.45, out_at);
	vec3 halo = mix(air, light, exp(-rim * 3.0));
	float there = mix(around, 1.0 - 0.35 * smoothstep(-0.2, -1.1, at.y), disc);
	color = mix(halo, color, disc);
	// Clouds: thin and flat, with pointed ends.
	for (int i = 0; i < 4; i++) {
		vec4 strip = i == 0 ? vec4(-0.9, -0.28, 2.3, 0.085) : i == 1 ? vec4(0.75, -0.5, 2.6, 0.11) : i == 2 ? vec4(0.5, 0.33, 1.3, 0.045) : vec4(-1.9, 0.62, 1.5, 0.06);
		float along = (at.x - strip.x) / strip.z;
		float rough = (hash(vec2(floor(at.x * 2.2), float(i))).x - 0.5) * 0.25;
		float high = strip.w * (1.0 - along * along) * (1.0 + rough);
		float inside = smoothstep(0.0, 0.025, high - abs(at.y - strip.y)) * step(abs(along), 1.0);
		color = mix(color, mix(cloud, halo, 0.3), inside);
		there = max(there, inside * 0.9);
	}
	ALBEDO = color;
	ALPHA = there * (1.0 - hidden);
}
