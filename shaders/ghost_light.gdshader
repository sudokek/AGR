shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// A pale light that drifts through the sea of fog, see FogSea. The first axis of its place is the
// whole way it goes. INSTANCE_CUSTOM: how far along it starts, when it bobs, how large it is.
uniform vec3 glow : source_color = vec3(0.55, 0.78, 1.0);
uniform float wide = 130.0;
// How much of its way it goes in a second.
uniform float fast = 0.011;
varying float there;

void vertex() {
	float along = fract(INSTANCE_CUSTOM.x + TIME * fast);
	float late = INSTANCE_CUSTOM.y * 6.283;
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz * along + MODEL_MATRIX[2].xyz * 45.0 * sin(along * 6.283);
	at.y += 16.0 * sin(late * 2.0) + 4.0 * sin(TIME * 0.5 + late);
	there = smoothstep(0.0, 0.12, along) * smoothstep(1.0, 0.88, along) * (0.8 + 0.2 * sin(TIME * 0.9 + late * 3.0));
	vec3 view = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	there *= exp(-length(view) * 0.00025);
	POSITION = PROJECTION_MATRIX * vec4(view + vec3(VERTEX.xy * wide * INSTANCE_CUSTOM.z, 0.0), 1.0);
}

void fragment() {
	vec2 off = UV * 2.0 - 1.0;
	float away = length(off * vec2(1.0, off.y > 0.0 ? 1.5 : 1.0));
	float halo = pow(max(1.0 - away, 0.0), 2.4) * 1.1;
	float core = (1.0 - smoothstep(0.05, 0.1, length(off))) * 2.2;
	ALBEDO = mix(glow, vec3(1.0), min(core, 0.8)) * (halo + core) * there;
}
