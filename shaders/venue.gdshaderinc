// Bends a section of a venue to its road, see scripts/venue.gd. The section's own place is where
// the road's edge begins: x points away from the road, z along it.
// ends: where the section ends (x, z, y), and how far it has turned by then (radians).
// t: 0 to 1 along the section.

uniform vec2 squeeze = vec2(1.0);
// How wide the strip is where there is one.
uniform float strip = 22.0;

// The place on the road's edge at t (x, z), and the way it runs there.
void bend(vec4 ends, float t, out vec2 at, out vec2 ahead) {
	float far = length(ends.xy);
	vec2 to = vec2(sin(ends.w), cos(ends.w)) * far;
	float t2 = t * t;
	float t3 = t2 * t;
	at = vec2(0.0, far) * (t3 - 2.0 * t2 + t) + ends.xy * (3.0 * t2 - 2.0 * t3) + to * (t3 - t2);
	ahead = normalize(vec2(0.0, far) * (3.0 * t2 - 4.0 * t + 1.0) + ends.xy * (6.0 * t - 6.0 * t2) + to * (3.0 * t2 - 2.0 * t));
}

// A place `out_by` from that edge and `up` above it.
vec3 bent(vec4 ends, float t, float out_by, float up) {
	vec2 at;
	vec2 ahead;
	bend(ends, t, at, ahead);
	return vec3(at.x + ahead.y * out_by, ends.z * t + up, at.y - ahead.x * out_by);
}

vec3 bent_way(vec4 ends, float t, vec3 way) {
	vec2 at;
	vec2 ahead;
	bend(ends, t, at, ahead);
	return normalize(vec3(ahead.y, 0.0, -ahead.x) * way.x + vec3(0.0, way.y, 0.0) + vec3(ahead.x, 0.0, ahead.y) * way.z);
}

// The strip's width at t. It is there where its outer edge is higher than the road, and runs out
// to nothing where it isn't.
float strip_at(vec2 lift, float t) {
	return strip * mix(step(0.001, lift.x), step(0.001, lift.y), t);
}

// A corner of a model: `how` says whether x is a share of the strip's width and y counts from
// the ground. more: how high the strip's outer edge is where the section begins and ends, and
// how deep the ground.
vec3 corner(vec3 v, vec2 how, vec4 ends, vec4 more) {
	float wide = strip_at(more.xy, v.z);
	float lift = mix(more.x, more.y, v.z);
	float out_by = how.x > 0.5 ? v.x * wide : wide + v.x * squeeze.x;
	float up = how.y > 0.5 ? -mix(more.z, more.w, v.z) : v.y * squeeze.y + lift * (how.x > 0.5 ? v.x : 1.0);
	return bent(ends, v.z, out_by, up);
}
