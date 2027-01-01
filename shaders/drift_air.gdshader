shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What a drift does to the air, see DriftAir: streaks off both wing tips, air blown out of the outer
// side, and sparks under the low wing. All of it is one mesh that only lies differently each moment,
// so it costs next to nothing and can't stutter.

// How hard it blows, -1 to 1, above 0 in a drift to the right.
instance uniform float blows = 0.0;
// Where the wing tips are, and the way the air passes the ship.
instance uniform vec3 left_tip = vec3(-2.0, 0.0, 1.5);
instance uniform vec3 right_tip = vec3(2.0, 0.0, 1.5);
instance uniform vec3 back = vec3(0.0, 0.0, 1.0);
// Half as wide as the ship, where its middle is and half of how long it blows, and how high the road is.
instance uniform vec4 hull = vec4(2.0, 0.0, 2.4, -1.0);
// 1 is for somebody in the cockpit: it comes past beside them then.
instance uniform float seated = 0.0;

uniform vec3 streak_color : source_color = vec3(0.75, 0.93, 1.0);
uniform vec3 air_color : source_color = vec3(0.8, 0.94, 1.0);
uniform vec3 spark_color : source_color = vec3(1.0, 0.72, 0.28);
const float STREAK = 5.0;
const float LIFE = 0.2;

varying vec4 tint;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// A way that is off from this one by up to so much (radians).
vec3 spread(vec3 way, float most, float a, float b) {
	vec3 aside = normalize(cross(way, vec3(0.31, 0.92, 0.24)));
	float off = most * a;
	return way * cos(off) + (aside * cos(b * TAU) + cross(way, aside) * sin(b * TAU)) * sin(off);
}

void vertex() {
	float much = abs(blows);
	float side = blows < 0.0 ? 1.0 : -1.0; // the outer one
	vec3 at;
	vec3 along;
	float half_wide;
	if (VERTEX.z < 0.5) {
		// A streak. UV.x is its side.
		float old = VERTEX.y;
		at = (UV.x < 0.0 ? left_tip : right_tip) + back * STREAK * old;
		along = back;
		half_wide = mix(0.03, 0.015, old);
		tint = vec4(streak_color, pow(1.0 - old, 1.4) * 0.7 * smoothstep(0.35, 0.85, much) * (1.0 - seated));
	} else {
		bool air = VERTEX.z < 1.5;
		float lives = TIME / LIFE + UV.x;
		float age = fract(lives);
		// Another one each time.
		float seed = UV.y * 61.0 + mod(floor(lives), 97.0) * 1.37;
		vec3 r = vec3(hash(seed), hash(seed + 3.1), hash(seed + 7.7)) * 2.0 - 1.0;
		vec3 q = vec3(hash(seed + 11.3), hash(seed + 17.9), hash(seed + 23.1));
		float fast;
		float high;
		if (air) {
			along = spread(normalize(mix(vec3(side, 0.22, 0.9), vec3(side * 0.16, 0.03, 1.0), seated)), 0.19 * (1.0 - 0.6 * seated), q.x, q.y);
			at = vec3(side * hull.x * 0.7, -0.1, hull.y) + r * vec3(0.1, 0.12, hull.z);
			at = mix(at, vec3(side * 2.1, -0.1, -6.0) + r * vec3(0.25, 0.5, 3.0), seated);
			fast = mix(14.0, 42.0, q.z);
			high = 1.5;
			half_wide = mix(0.017, 0.008, seated);
			// Only a little of it beside a pilot, who has to see the edge of the road.
			tint = vec4(air_color, mix(0.6, 0.22 * step(UV.y, 0.4), seated));
		} else {
			vec3 tip = side > 0.0 ? left_tip : right_tip;
			along = spread(normalize(vec3(-side * 0.3, 0.3, 1.0)), 0.28, q.x, q.y);
			at = vec3(tip.x, hull.w, tip.z) + r * vec3(0.1, 0.05, 0.5);
			at = mix(at, vec3(-side * 1.9, hull.w, -5.0) + r * vec3(0.2, 0.05, 1.2), seated);
			fast = mix(10.0, 30.0, q.z);
			high = 0.42;
			half_wide = mix(0.013, 0.009, seated);
			tint = vec4(spark_color, 1.0);
		}
		float flew = age * LIFE;
		at += along * (fast * flew + (VERTEX.y - 0.5) * high);
		if (!air) {
			at.y -= 12.5 * flew * flew;
		}
		// More of them the harder it blows, and they come and go softly.
		float from = air ? 0.12 : 0.25;
		float strong = smoothstep(from, from + 0.25, much);
		tint.a *= (1.0 - age) * strong * step(UV.y, 0.25 + 0.75 * strong);
	}
	vec3 seen = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec3 way = mat3(MODELVIEW_MATRIX) * along;
	VERTEX = seen + normalize(cross(way, seen)) * VERTEX.x * half_wide * step(0.002, tint.a);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
