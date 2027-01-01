shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// The mist over the sea of fog, see FogSea: thick low down and gone a little higher up, so that what
// stands far off loses its foot in it and only its top is black against the sky. It lies over the
// whole picture once, and nothing near is in it.
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
// Direction to the moon.
uniform vec3 sun = vec3(0.4, 0.5, 0.75);
uniform vec3 pale : source_color = vec3(0.52, 0.62, 0.8);
// What it shines like towards the moon.
uniform vec3 sheen : source_color = vec3(0.8, 0.88, 1.0);
// How high the road is, how thick the mist is there, and in how many metres more it gets thin.
uniform float level = 0.0;
uniform float thick = 0.0038;
uniform float high = 27.0;
// How far from the eye it starts, and how much of something it hides at the most.
uniform float starts = 100.0;
uniform float most = 0.9;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(texture(depths, SCREEN_UV).r, 0.0000001), 1.0);
	vec3 seen = behind.xyz / behind.w;
	float far = min(length(seen), 30000.0);
	vec3 way = mat3(INV_VIEW_MATRIX) * normalize(seen);
	// What lies under the road is under the fog as well, and how deep doesn't show.
	float over = CAMERA_POSITION_WORLD.y - level;
	if (way.y < -0.0001 && over > 0.0) {
		far = min(far, over / -way.y);
	}
	// All the mist between where it starts and what is seen there.
	float from = (CAMERA_POSITION_WORLD.y + way.y * starts - level) / high;
	float rise = way.y * max(far - starts, 0.0) / high;
	float mean = abs(rise) < 0.001 ? 1.0 : (1.0 - exp(-clamp(rise, -40.0, 40.0))) / rise;
	float much = thick * max(far - starts, 0.0) * exp(-max(from, -1.5)) * mean;
	float towards = max(dot(normalize(way.xz), normalize(sun.xz)), 0.0);
	ALBEDO = mix(pale, sheen, pow(towards, 5.0));
	ALPHA = (1.0 - exp(-much)) * most;
}
