shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The fumes of acid mountains and chimneys, see PoisonGas: clouds that rise one after the other,
// grow and lean over with the wind until they are gone in the sky. INSTANCE_CUSTOM: how far on its
// way each one begins, two numbers of its own, and 1 over a mountain.
uniform vec3 wind = vec3(1.0, 0.0, 0.0);
uniform vec3 sun = vec3(0.0, 0.3, -1.0);
uniform vec3 mist : source_color = vec3(0.431, 0.424, 0.110);
uniform float there = 1.0;
// In the shade, in the light, and what the acid under them shines like.
uniform vec3 dark : source_color = vec3(0.043, 0.043, 0.035);
uniform vec3 pale : source_color = vec3(0.180, 0.176, 0.078);
uniform vec3 glow : source_color = vec3(0.659, 0.878, 0.110);
// How much of their way they come along each second, over a mountain and over a chimney.
uniform vec2 fast = vec2(0.012, 0.03);
uniform float air = 0.00009;
varying vec3 facing;
varying float gone;
varying float far;

void vertex() {
	float t = fract(INSTANCE_CUSTOM.r + TIME * mix(fast.y, fast.x, INSTANCE_CUSTOM.a));
	float turn = INSTANCE_CUSTOM.g * TAU + TIME * 0.05;
	mat3 turned = mat3(vec3(cos(turn), 0.0, sin(turn)), vec3(0.0, 1.0, 0.0), vec3(-sin(turn), 0.0, cos(turn)));
	float size = mix(0.045, 0.24, pow(t, 0.8)) * (0.75 + 0.5 * INSTANCE_CUSTOM.b) * smoothstep(0.0, 0.015, t) * (1.0 - smoothstep(0.7, 1.0, t));
	float high = length(MODEL_MATRIX[1].xyz);
	vec3 way = vec3(0.0, mix(t, pow(t, 0.75), smoothstep(0.0, 0.3, t)), 0.0) + wind * pow(t, 1.5) * 1.1;
	way.x += (INSTANCE_CUSTOM.g - 0.5) * 0.12 * t;
	way.z += (INSTANCE_CUSTOM.b - 0.5) * 0.12 * t;
	VERTEX = way + turned * VERTEX * size * there;
	facing = turned * NORMAL;
	gone = t;
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec3 faces = normalize(facing);
	float light = clamp(dot(faces, sun) * 0.5 + 0.5, 0.0, 1.0);
	vec3 color = mix(dark, pale, floor(light * 5.0 + 0.5) / 5.0);
	float under = clamp(0.35 - faces.y * 0.75, 0.0, 1.0);
	color = mix(color, glow, under * under * exp(-gone * 5.0) * 0.9);
	float hidden = 1.0 - exp(-far * air);
	ALBEDO = mix(mix(color, mist, hidden), mist, smoothstep(0.55, 1.0, gone) * 0.3);
}
