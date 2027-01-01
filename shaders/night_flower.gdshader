shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The giant night flower, see NightFlower. Its petals come laid out flat and are bent open here, so
// that they can breathe. It is lit by its own heart, in flat facets, and its foot is lost in the haze.
uniform mat4 blossom = mat4(1.0);
uniform mat4 foot = mat4(1.0);
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.1, 0.14, 0.41);
uniform vec3 deep : source_color = vec3(0.5, 0.07, 0.47);
uniform vec3 pink : source_color = vec3(1.0, 0.24, 0.66);
uniform vec3 pale : source_color = vec3(1.0, 0.8, 0.93);
uniform vec3 gold : source_color = vec3(1.0, 0.86, 0.5);
uniform vec3 stalk : source_color = vec3(0.13, 0.13, 0.42);
// How high up the haze reaches (m).
uniform vec2 haze_to = vec2(300.0, 1650.0);
varying vec3 spot;
varying flat float ring;
varying flat float own;
varying float along;
varying float across;
#include "res://shaders/far_depth.gdshaderinc"

// How steep each ring of petals rises at its foot and at its tip, in degrees over the blossom's own
// plane, wide open and nearly shut.
const vec4 RISES[4] = {vec4(12.0, -38.0, 62.0, 74.0), vec4(34.0, -14.0, 70.0, 88.0), vec4(50.0, 12.0, 76.0, 96.0), vec4(60.0, 30.0, 82.0, 106.0)};

void vertex() {
	ring = UV.y;
	own = COLOR.g;
	along = COLOR.b;
	across = COLOR.r * 2.0 - 1.0;
	vec3 at = VERTEX;
	mat4 from = foot;
	if (ring < 4.5) {
		// One breath in about 13 seconds.
		float breath = sin(TIME * 0.48 + own * 0.9 + ring * 0.5);
		vec3 out_way = vec3(cos(UV.x), 0.0, sin(UV.x));
		vec3 side = vec3(-out_way.z, 0.0, out_way.x);
		if (ring < 3.5) {
			vec4 rise = RISES[int(ring + 0.5)];
			float shut = 0.07 + 0.07 * breath + 0.05 * own;
			float low = radians(mix(rise.x, rise.z, shut));
			float bend = radians(mix(rise.y, rise.w, shut)) - low;
			bend = abs(bend) < 0.01 ? 0.01 : bend;
			float turned = low + bend * along;
			// The way along a petal is a piece of a circle.
			vec2 to = vec2(sin(turned) - sin(low), cos(low) - cos(turned)) / bend * VERTEX.z + UV2;
			// Its sides are lifted, like a boat, and one more than the other, so that it lies over the next
			// petal and not in it.
			float lift = abs(VERTEX.y) * 0.4 + VERTEX.y * 0.2;
			to += vec2(-sin(turned), cos(turned)) * lift;
			at = out_way * to.x + side * VERTEX.y + vec3(0.0, to.y, 0.0);
		} else {
			// A thread of the heart, with a thick end.
			float lean = UV2.x * (0.95 + 0.04 * breath);
			vec3 up = normalize(vec3(0.0, cos(lean), 0.0) + out_way * sin(lean));
			vec3 right = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
			float thick = mix(12.0, 30.0, along);
			at = out_way * UV2.x * 120.0 + up * VERTEX.z * along + (right * cos(UV2.y) + cross(right, up) * sin(UV2.y)) * thick + vec3(0.0, 40.0, 0.0);
		}
		from = blossom;
	}
	spot = (from * vec4(at, 1.0)).xyz;
	VERTEX = spot;
	POSITION = far_position(PROJECTION_MATRIX, VIEW_MATRIX * vec4(spot, 1.0));
}

void fragment() {
	vec3 facet = normalize(cross(dFdx(spot), dFdy(spot)));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - spot);
	facet = dot(facet, to_eye) < 0.0 ? -facet : facet;
	vec3 heart = blossom[3].xyz + blossom[1].xyz * 400.0;
	vec3 to_heart = normalize(heart - spot);
	float lit = dot(facet, to_heart);
	vec3 color;
	if (ring < 3.5) {
		bool inside = lit > 0.0;
		float tip = smoothstep(0.35, 1.0, along);
		float outer = ring < 0.5 ? 1.0 : 0.0;
		if (inside) {
			vec3 body = mix(pink, pale, clamp(0.07 * ring + 0.5 * tip * tip, 0.0, 1.0));
			body = mix(body, mix(deep, pink, 0.2 + 0.3 * tip), outer);
			// The petals over it keep the light off its foot.
			float shade = smoothstep(0.62, 0.3, along) * (ring < 2.5 ? 0.75 : 0.25);
			color = mix(mix(deep, pink, 0.3), body, clamp(0.3 + 0.8 * lit, 0.0, 1.0) * (1.0 - shade));
			// The heart shines on the foot of each petal.
			float near = 1.0 - smoothstep(0.06, 0.5, along);
			color = mix(color, gold, 0.75 * near * near);
		} else {
			// Its back, with the light coming through: the thinner it is, the more.
			color = mix(deep, pink, 0.12 + (0.55 - 0.3 * outer) * tip + 0.12 * ring) * (0.72 + 0.4 * (1.0 + lit) * max(facet.y + 0.5, 0.0));
		}
		// Light catches the edges, so that each petal is seen.
		float soft = fwidth(across);
		color = mix(color, pale, (0.38 - 0.24 * outer) * smoothstep(0.9 - soft, 0.9 + soft, abs(across)));
	} else if (ring < 4.5) {
		color = mix(gold * 0.75, vec3(1.0, 0.88, 0.5), along) * (0.85 + 0.3 * max(facet.y, 0.0));
	} else {
		vec3 up_there = normalize(blossom[3].xyz - spot);
		color = stalk * (0.55 + 0.5 * max(dot(facet, normalize(vec3(-0.5, 0.5, 0.7))), 0.0));
		color = mix(color, pink, 0.28 * smoothstep(0.1, 0.9, dot(facet, up_there)));
	}
	float high = smoothstep(haze_to.x, haze_to.y, spot.y);
	ALBEDO = mix(mist, color, high * there);
}
