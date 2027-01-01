shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// The mother tree, see MotherTree. Flat faces in front of the morning sun: the light comes through
// its leaves, most of all near the sun and where they are thin. It is further away than the camera
// draws, so it is moved closer where that counts, but stays behind the land.
// COLOR.r: 1 leaves, 0 bark, g: how much light gets through, b: a little chance, a: how light it is.
uniform vec3 sun = vec3(-0.12, 0.44, 0.89);
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.53, 0.78, 0.76);
uniform vec3 deep : source_color = vec3(0.4, 0.02, 0.1);
uniform vec3 leaf : source_color = vec3(0.76, 0.08, 0.1);
uniform vec3 bright : source_color = vec3(1.0, 0.3, 0.18);
uniform vec3 blaze : source_color = vec3(1.0, 0.53, 0.28);
uniform vec3 bark : source_color = vec3(0.24, 0.13, 0.2);
uniform vec3 bark_lit : source_color = vec3(0.55, 0.3, 0.3);
// From where to where its foot comes out of the mist (m).
uniform vec2 foot = vec2(-100.0, 2900.0);
// From this far off on it comes closer more slowly, or it would be small from the far end of the lap.
uniform float near = 7600.0;
uniform float slower = 0.25;
varying flat vec3 paint;
varying float high;
#include "res://shaders/far_depth.gdshaderinc"

void vertex() {
	high = VERTEX.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 spot = mat3(MODEL_MATRIX) * VERTEX;
	vec3 facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec2 off = root.xz - CAMERA_POSITION_WORLD.xz;
	float away = length(off);
	float shown = min(away, near + (away - near) * slower);
	vec3 world = spot + vec3(0.0, root.y, 0.0);
	world.xz += CAMERA_POSITION_WORLD.xz + off * shown / max(away, 1.0);
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	float toward = pow(max(dot(look, sun), 0.0), 8.0);
	float faces = max(dot(facing, sun), 0.0);
	// Leaves, darker deep inside the crown, on the side away from the light, which comes from behind and
	// above, and in front, where the light has come through more of them.
	float behind = dot(spot.xz, normalize(sun.xz)) / 3600.0;
	float shade = 0.5 * COLOR.a * smoothstep(-0.9, 0.5, NORMAL.y) + 0.34 * COLOR.b + 0.2 * behind;
	vec3 red = mix(deep, leaf, clamp(shade, 0.0, 1.0));
	// A cloud of leaves is thin at its edge.
	float thin = 1.0 - abs(dot(facing, look));
	float through = COLOR.g * (0.1 + 1.1 * toward) * (0.3 + 0.7 * thin * thin) * (0.6 + 0.8 * COLOR.b);
	// With the sun at the back of who looks, its light side is the one that is seen.
	float front = smoothstep(0.1, -0.7, dot(look, sun));
	red = mix(red, bright, clamp(through * 1.3 + faces * mix(0.45, 1.1, front) * mix(1.0, COLOR.a, front), 0.0, 1.0));
	red = mix(red, blaze, clamp((through - 0.25) * 1.5 * toward + 0.9 * front * smoothstep(0.55, 1.0, faces), 0.0, 1.0));
	vec3 wood = mix(bark, bark_lit, clamp(faces * 0.9 + 0.25 * COLOR.b, 0.0, 1.0));
	paint = mix(wood, red, COLOR.r);
	POSITION = far_position(PROJECTION_MATRIX, VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	ALBEDO = mix(mist, paint, there * 0.95 * smoothstep(foot.x, foot.y, high));
}
