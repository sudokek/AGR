shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
// The thin air round a planet, brightest just over its edge on the day side.
uniform vec3 sun = vec3(0.0, 0.0, 1.0);
uniform vec3 color : source_color = vec3(0.5, 0.8, 1.0);
varying vec3 out_way;
varying vec3 eye;

void vertex() {
	out_way = normalize(mat3(MODEL_MATRIX) * VERTEX);
	eye = normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
}

void fragment() {
	float edge = clamp(dot(normalize(out_way), normalize(eye)), 0.0, 1.0);
	float day = smoothstep(-0.5, 0.7, dot(normalize(out_way), normalize(sun)));
	ALBEDO = color * pow(edge, 2.6) * 1.2 * (0.12 + day);
}
