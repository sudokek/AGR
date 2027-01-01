shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The shafts of sun of the weather "Shafts of sun", see SunShafts. Each is one flat face that turns round its
// own middle line to the camera. VERTEX is on that line, UV is across it (-1 to 1) and up it (0 to
// 1), UV2 is half its width (m) and a number of its own.
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform float there = 1.0;
uniform vec3 sun = vec3(0.4, 0.8, -0.4);
uniform vec3 color : source_color = vec3(1.0, 0.95, 0.5);
uniform float strength = 0.66;
// By how much of it is left after so many metres.
uniform float fades = 4200.0;
// How high the roof is. Whoever looks from above it, as in the track editor, sees no roof, so there
// the shafts fade out toward their upper ends.
uniform float roof = 780.0;
varying float clear;
varying float close;
varying flat float seed;
varying vec3 world;

void vertex() {
	vec3 to = VERTEX - CAMERA_POSITION_WORLD;
	vec3 side = cross(sun, to);
	float away = length(side);
	side /= max(away, 0.01);
	// Gone before the camera gets into it: then only its light on the ground is left.
	clear = smoothstep(1.7, 6.0, away / UV2.x);
	close = 1.0 - smoothstep(3.0, 9.0, away / UV2.x);
	VERTEX += side * UV.x * UV2.x;
	world = VERTEX;
	seed = UV2.y;
}

void fragment() {
	float x = UV.x;
	// A few broad bands along it, as the leaves at its hole cut into the light. From close by they are
	// deeper and finer, or it would only be one wide pale area.
	float bands = 0.5 + 0.5 * sin(x * 4.3 + seed * 40.0);
	bands = mix(0.62, 1.0, smoothstep(0.25, 0.75, bands));
	float finer = 0.5 + 0.3 * sin(x * 9.0 + seed * 70.0) + 0.2 * sin(x * 17.0 + seed * 23.0);
	bands *= mix(1.0, mix(0.3, 1.1, smoothstep(0.2, 0.8, finer)), close);
	float edge = 1.0 - smoothstep(0.35, 1.0, abs(x));
	float away = distance(world, CAMERA_POSITION_WORLD);
	// Light hangs in the air and not on a flat face, so it ends softly at the ground and at trunks.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float soft = smoothstep(0.0, 110.0, VERTEX.z - behind.z / behind.w);
	float top = CAMERA_POSITION_WORLD.y > roof - 120.0 ? 1.0 - smoothstep(0.35, 0.95, UV.y) : 1.0;
	float much = soft * top * edge * bands * clear * strength * mix(0.62, 1.0, UV.y) * exp(-away / fades) * there;
	ALBEDO = color * much;
	ALPHA = much * 0.3;
}
