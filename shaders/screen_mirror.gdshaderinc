// A mirror for glass that can be seen through. The engine's own reflections leave that out. It
// follows the mirrored line of sight over what is already drawn, up to 400 metres away.
uniform sampler2D drawn : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;

// Each step is so much longer than the one before. Longer ones jump over what is thin.
const float LONGER = 1.1;
const int STEPS = 69;
// How far behind a thing still counts as its surface: so many metres, and so much of the way.
const float NEARLY = 0.02;
const float NEARLY_FAR = 0.015;

// How far away what is drawn at a spot of the screen is.
float depth_at(vec2 spot, mat4 back) {
	vec4 place = back * vec4(spot * 2.0 - 1.0, textureLod(depths, spot, 0.0).r, 1.0);
	return -place.z / place.w;
}

// Color of what is mirrored, and in a how sure that is.
vec4 mirrored(vec3 from, vec3 to, mat4 there, mat4 back) {
	float before = 0.0;
	float at = 0.6;
	for (int i = 0; i < STEPS; i++) {
		vec3 place = from + to * at;
		vec4 clip = there * vec4(place, 1.0);
		vec2 spot = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || spot.x < 0.0 || spot.x > 1.0 || spot.y < 0.0 || spot.y > 1.0) {
			break;
		}
		float behind = -place.z - depth_at(spot, back);
		if (behind > 0.0 && behind < (at - before) * 2.0 + 1.0) {
			// Closer in on where it went behind.
			float far = at;
			for (int k = 0; k < 6; k++) {
				float half_way = (before + at) * 0.5;
				place = from + to * half_way;
				clip = there * vec4(place, 1.0);
				spot = clip.xy / clip.w * 0.5 + 0.5;
				if (-place.z > depth_at(spot, back)) {
					at = half_way;
				} else {
					before = half_way;
				}
			}
			// What it went by behind is no hit: then it goes on from where it was.
			float off = abs(-place.z - depth_at(spot, back));
			float most = NEARLY + at * NEARLY_FAR;
			if (off < most) {
				vec2 edge = smoothstep(vec2(0.0), vec2(0.08), spot) * (1.0 - smoothstep(vec2(0.92), vec2(1.0), spot));
				return vec4(textureLod(drawn, spot, 0.0).rgb, edge.x * edge.y * (1.0 - smoothstep(250.0, 400.0, at)) * (1.0 - smoothstep(0.5, 1.0, off / most)));
			}
			at = far;
		}
		before = at;
		at *= LONGER;
	}
	return vec4(0.0);
}
