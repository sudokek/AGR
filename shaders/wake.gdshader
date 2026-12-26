shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The air a ship drags along: streaks that arch over the road behind it, along the way it
// really came. The mesh only says which streak and which ring a corner belongs to, and
// where that is comes from Wakes, which moves the rings each frame.
const int RINGS = 18;
uniform vec3 at[RINGS];
uniform vec3 side[RINGS];
uniform vec3 up[RINGS];
// How far the ship had come at each ring, and how far it has come now, in metres.
uniform float run[RINGS];
uniform float now = 0.0;
// How much of it shows, and how much of a tow whoever is looking gets from it.
uniform float strength = 0.0;
uniform float inside = 0.0;
varying float behind;
varying float along;
varying float edge;
varying float lane;

void vertex() {
	int i = int(UV.y + 0.5);
	behind = now - run[i];
	along = run[i];
	edge = UV.x * 2.0 - 1.0;
	lane = UV2.y;
	float open = smoothstep(0.0, 60.0, behind);
	// Each turns slowly as it goes, half of them the other way.
	float angle = UV2.x + sin(run[i] * 0.035 + lane * 40.0) * 0.16;
	vec3 there = at[i] + side[i] * cos(angle) * mix(1.6, 3.1, open) + up[i] * (sin(angle) * mix(0.8, 2.3, open) - 0.2);
	vec3 way = at[max(i - 1, 0)] - at[min(i + 1, RINGS - 1)];
	vec3 across = cross(way, CAMERA_POSITION_WORLD - there);
	float size = length(across);
	VERTEX = there + (size > 0.001 ? across / size : vec3(0.0)) * edge * mix(0.03, 0.06, open) * (1.0 + inside * 0.5) * clamp(length(CAMERA_POSITION_WORLD - there) / 14.0, 0.25, 1.0);
}

void fragment() {
	float shape = fract(along / mix(17.0, 29.0, lane) + lane * 7.3 - TIME * 0.9);
	float dash = smoothstep(0.35, 0.9, shape) * smoothstep(1.0, 0.94, shape);
	float far = smoothstep(1.0, 9.0, behind) * (1.0 - smoothstep(48.0, 78.0, behind));
	// Those right in front of the eye would only be in the way.
	float near = smoothstep(1.5, 6.0, length(VERTEX));
	float soft = 1.0 - edge * edge;
	ALBEDO = mix(vec3(0.72, 0.86, 1.0), vec3(0.3, 0.92, 1.0), inside);
	ALPHA = soft * mix(0.12, 1.0, dash) * far * near * strength;
}
