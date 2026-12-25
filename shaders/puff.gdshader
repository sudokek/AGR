shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Steam and flames: soft round puffs that rise, grow and fade.
// INSTANCE_CUSTOM: where in its life it starts (0 to 1), size at the bottom, how far it
// rises, and how long that takes in seconds.
uniform vec3 young : source_color = vec3(0.9);
uniform vec3 old : source_color = vec3(0.6);
uniform float strength = 0.35;
uniform float shine = 1.0;
uniform float grow = 3.0;
uniform vec3 wind = vec3(0.35, 0.0, 0.15);
varying float age;
varying float turned;

void vertex() {
	age = fract(TIME / INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.x);
	turned = INSTANCE_CUSTOM.x * 40.0 + age * 1.5;
	float size = INSTANCE_CUSTOM.y * mix(1.0, grow, age);
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(0.0, 1.0, 0.0) * age * INSTANCE_CUSTOM.z + wind * age * age * INSTANCE_CUSTOM.z;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0) + vec4(VERTEX.xy * size, 0.0, 0.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = 1.0 + 0.13 * sin(atan(p.y, p.x) * 5.0 + turned) + 0.08 * sin(atan(p.y, p.x) * 9.0 - turned * 2.0);
	ALBEDO = mix(young, old, age) * shine;
	ALPHA = smoothstep(1.0, 0.25, length(p) * edge) * strength * smoothstep(0.0, 0.12, age) * (1.0 - age);
}
