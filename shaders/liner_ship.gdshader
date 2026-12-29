shader_type spatial;
render_mode unshaded, skip_vertex_transform, fog_disabled, shadows_disabled;
// Civilian ships outside the cruise liner (LinerOutside), in many copies. They fly by themselves:
// INSTANCE_CUSTOM is how far along its lane a ship is (0 to 1), how fast it goes (m/s), and for all
// that goes round the liner, where on its round it is (0 to 1) and how fast (radians a second).
// UV.x: 0 glows in its own color, 0.05 is an engine's flame, 0.2 a lit window, the rest is painted.

uniform float radius = 800.0;
// How long the lanes are (m), and which way a ship's nose is on its model.
uniform float lane = 6000.0;
uniform vec3 nose = vec3(0.0, 0.0, -1.0);
// 1 on the ring world, which lies the other way: round X instead of Z.
uniform float ring = 0.0;
// 1: ships come and go at the ends of their lanes instead of leaping back.
uniform float ends = 0.0;
varying vec3 outward;

void vertex() {
	float along = fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y / lane);
	float size = mix(1.0, smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.95, along), ends);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX * size, 1.0)).xyz;
	vec3 out_now = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 ahead = normalize(mat3(MODEL_MATRIX) * nose);
	world += ahead * (along - 0.5) * lane * step(0.001, abs(INSTANCE_CUSTOM.y));
	float a = INSTANCE_CUSTOM.z * 6.2831853 + TIME * INSTANCE_CUSTOM.w;
	mat2 turned = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	if (ring > 0.5) {
		world.yz = turned * (world.yz - vec2(radius, 0.0)) + vec2(radius, 0.0);
		out_now.yz = turned * out_now.yz;
	} else {
		world.xy = turned * (world.xy - vec2(0.0, radius)) + vec2(0.0, radius);
		out_now.xy = turned * out_now.xy;
	}
	outward = out_now;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(out_now, 0.0)).xyz;
}

void fragment() {
	float lit = clamp(dot(normalize(outward), normalize(vec3(-0.5, 0.6, -0.6))) * 0.6 + 0.45, 0.0, 1.0);
	ALBEDO = COLOR.rgb * (0.22 + 0.8 * lit);
	if (UV.x < 0.02) {
		ALBEDO = COLOR.rgb * 2.2;
	} else if (UV.x < 0.1) {
		ALBEDO = vec3(0.5, 1.5, 2.2);
	} else if (UV.x < 0.4) {
		ALBEDO = vec3(1.1, 0.76, 0.4);
	}
}
