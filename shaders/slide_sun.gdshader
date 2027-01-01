shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// The disc of the last sun, see SnowSlide. It stays round the camera, as far off as the land is drawn.
uniform vec3 color : source_color = vec3(1.0, 0.95, 0.84);
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.53, 0.7, 0.9);

void vertex() {
	VERTEX += CAMERA_POSITION_WORLD - NODE_POSITION_WORLD;
}

void fragment() {
	ALBEDO = mix(mist, color, there);
}
