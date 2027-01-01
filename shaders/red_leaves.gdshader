shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled;
// The red leaves that drift over the lap, see MotherTree. Each lives in a box that travels with the
// camera and wraps round at its edges, and tumbles as it sinks. They stay above the road, so that
// none is ever taken for a thing to fly round.
uniform vec3 sun = vec3(-0.12, 0.44, 0.89);
uniform vec3 box = vec3(620.0, 170.0, 620.0);
// How far over the camera the lowest are (m).
uniform float above = 7.0;
uniform vec2 size = vec2(1.5, 3.4);
uniform vec3 wind = vec3(5.0, -2.6, 3.0);
uniform float open = 1.0;
uniform vec3 dark : source_color = vec3(0.55, 0.06, 0.1);
uniform vec3 light : source_color = vec3(0.95, 0.24, 0.16);
varying flat vec3 paint;

vec3 hash3(float n) {
	return fract(sin(vec3(n * 12.9898, n * 78.233, n * 39.425)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec3 seed = hash3(id);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 home = seed * box + wind * (0.7 + 0.6 * seed.y) * TIME;
	home.xz += 6.0 * vec2(sin(TIME * (0.5 + seed.x) + id), cos(TIME * (0.4 + seed.z) + id));
	vec3 corner = eye - vec3(box.x * 0.5, -above, box.z * 0.5);
	vec3 at = corner + mod(home - corner, box);
	float away = distance(at.xz, eye.xz);
	float shown = smoothstep(box.x * 0.5, box.x * 0.38, away) * smoothstep(6.0, 22.0, away);
	shown *= smoothstep(0.0, 14.0, at.y - corner.y) * smoothstep(box.y, box.y - 20.0, at.y - corner.y);
	// It rocks round a level line, and turns slowly.
	float turn = TIME * (0.5 + seed.z) + id;
	float rock = sin(TIME * (1.1 + seed.x) + id * 2.0) * 1.3;
	mat3 yaw = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
	mat3 roll = mat3(vec3(cos(rock), sin(rock), 0.0), vec3(-sin(rock), cos(rock), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 pose = yaw * roll;
	vec3 facing = pose * NORMAL;
	paint = mix(dark, light, clamp(0.25 + 0.75 * abs(dot(facing, sun)) + 0.2 * (seed.x - 0.5), 0.0, 1.0));
	vec3 world = at + pose * VERTEX * mix(size.x, size.y, seed.y * seed.y) * shown * open;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(facing, 0.0)).xyz;
}

void fragment() {
	ALBEDO = paint;
}
