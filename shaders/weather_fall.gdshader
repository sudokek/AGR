shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rain, snow, dust and embers. Every flake lives in a box that travels with the
// camera and wraps round at its edges, so there are always as many about, at any
// speed. Each is stretched along the way it moves past the camera.
uniform vec3 eye;
uniform vec3 middle;
uniform vec3 drift;
uniform vec3 passing; // Metres per second, as seen from the camera.
uniform float box = 60.0;
uniform float width = 0.02;
uniform float shutter = 0.02; // Seconds of movement each streak shows.
uniform float round_shape = 0.0;
uniform float flutter = 0.0;
uniform float amount = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float shine = 1.0;
varying float fade;

vec3 hash3(float n) {
	return fract(sin(vec3(n * 12.9898, n * 78.233, n * 39.425)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec3 seed = hash3(id);
	vec3 home = seed * box + drift;
	home += flutter * vec3(sin(TIME * (1.0 + seed.x) + id), 0.0, cos(TIME * (1.0 + seed.z) + id));
	vec3 at = middle + mod(home - middle, box) - box * 0.5;
	float size = width * (0.6 + 0.8 * seed.y);
	vec3 streak = passing * shutter;
	vec3 along = length(streak) > 0.001 ? normalize(streak) : vec3(0.0, 1.0, 0.0);
	vec3 across = cross(along, at - eye);
	across = length(across) > 0.001 ? normalize(across) : vec3(1.0, 0.0, 0.0);
	float reach = max(length(streak), size);
	vec3 world = at + along * VERTEX.y * reach + across * VERTEX.x * size;
	// Too close would fill the screen, and the edge of the box mustn't show.
	float away = distance(at, eye);
	fade = smoothstep(1.5, 5.0, away) * (1.0 - smoothstep(box * 0.5, box * 0.8, away));
	fade *= step(fract(seed.x * 7.0), amount);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	// Clamped, as anti-aliasing also samples just outside the shape.
	vec2 from_middle = clamp(abs(UV - 0.5) * 2.0, 0.0, 1.0);
	float shape = mix((1.0 - from_middle.x) * (1.0 - from_middle.y * from_middle.y), 1.0 - smoothstep(0.5, 1.0, length(from_middle)), round_shape);
	ALBEDO = tint.rgb * shine;
	ALPHA = tint.a * clamp(fade * shape, 0.0, 1.0);
}
