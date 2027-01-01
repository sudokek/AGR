shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, skip_vertex_transform;
// The rose band that stands over the horizon across from a sun that goes down, see StormCloud. It is
// behind the storm cloud. UV is in metres, along it and up.
uniform vec3 rose : source_color = vec3(0.86, 0.5, 0.6);
uniform float there = 1.0;
uniform float away = 6000.0;
// Half of how wide it is (m).
uniform float half_wide = 9000.0;
varying vec2 at;

void vertex() {
	at = UV;
	VERTEX = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * (VERTEX * 0.49);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z *= 0.002;
}

void fragment() {
	// What is level far off looks bent up at its ends, so it gets lower toward them, as the cloud does.
	float side = abs(at.x) / half_wide;
	float high = (at.y / away - 0.34 * (1.0 - 0.45 * side * side)) / 0.18;
	ALBEDO = rose;
	ALPHA = 0.4 * exp(-high * high) * (1.0 - smoothstep(0.45, 1.0, side)) * there;
}
