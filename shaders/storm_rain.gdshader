shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, skip_vertex_transform;
// The curtain of rain under the storm cloud, see StormCloud. UV is in metres, along it and up.
uniform vec3 rain : source_color = vec3(0.2, 0.21, 0.38);
uniform vec3 mist : source_color = vec3(0.4, 0.6, 0.65);
uniform float there = 1.0;
uniform float foot = 780.0;
uniform float flash = 0.0;
varying vec2 at;

void vertex() {
	at = UV;
	VERTEX = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * (VERTEX * 0.49);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z *= 0.004;
}

void fragment() {
	// It hangs in a few wide sheets that the wind blows to one side.
	float x = (at.x + (foot - at.y) * 0.3) * 0.001;
	float sheets = 0.66 + 0.26 * sin(x * 1.7 + 0.7) + 0.14 * sin(x * 3.9 + 2.0);
	sheets = mix(sheets, floor(clamp(sheets, 0.0, 1.0) * 4.0 + 0.5) / 4.0, 0.5);
	float ends = 1.0 - smoothstep(2400.0, 5200.0, abs(at.x - 200.0));
	float high = clamp(at.y / foot, 0.0, 1.4);
	ALBEDO = mix(mist, rain, 0.4 + 0.6 * smoothstep(0.0, 0.6, high)) * (1.0 + flash * 0.9);
	ALPHA = sheets * ends * smoothstep(0.0, 0.1, high) * (1.0 - smoothstep(0.95, 1.25, high)) * 0.95 * there;
}
