shader_type spatial;
render_mode skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled, specular_disabled, diffuse_lambert_wrap, shadows_disabled;
// Loose bits at the start of a race, see RaceStart: little triangles that fly and fall.
// UV2 and INSTANCE_CUSTOM as in start_puffs.

uniform float now = -3.0;
// 0 is grit the engines blow back and 1 the ice of let off steam where there
// is no air.
uniform int mode = 0;
uniform vec3 tint : source_color = vec3(0.8);
uniform float gravity = 9.8;
uniform bool airless = false;

varying float shows;
varying vec3 paint;

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

void vertex() {
	float own = UV2.y * 57.0 + INSTANCE_CUSTOM.w * 31.0 + UV2.x * 5.0;
	float a = hash(own);
	float b = hash(own + 3.1);
	float c = hash(own + 7.7);
	float d = hash(own + 11.9);
	float side = UV2.y > 0.5 ? 1.0 : -1.0;
	float wide = mix(0.035, 0.085, c * c);
	vec3 at = vec3(0.0);
	float left = 1.0;
	paint = tint;
	float age;
	float lives;
	vec3 fast;
	vec3 from;
	if (mode == 0) {
		// More of them the harder the engines work, and most of all at GO!.
		age = now - mix(-1.8, 0.35, sqrt(UV2.x));
		lives = airless ? 1.5 : 0.9;
		from = vec3((a - 0.5) * 2.6, 0.12, 3.6);
		fast = vec3((a - 0.5) * 9.0, mix(0.6, 4.0, d * d), mix(9.0, 26.0, b));
	} else {
		age = now - mix(-3.0, 0.1, UV2.x);
		lives = 1.6;
		from = vec3(side * 1.4, 0.5, (c > 0.5 ? 1.5 : -0.9));
		fast = vec3(side * mix(4.0, 10.0, b), mix(-0.2, 2.8, d), (a - 0.5) * 5.0);
	}
	float slows = airless ? age : (1.0 - exp(-age * 1.8)) / 1.8;
	at = from + fast * slows;
	at.y = max(at.y - 0.5 * gravity * age * age, 0.03);
	left = step(0.0, age) * (1.0 - smoothstep(lives * 0.55, lives, age));
	vec4 middle = MODELVIEW_MATRIX * vec4(at, 1.0);
	left *= smoothstep(2.0, 6.0, -middle.z);
	shows = left;
	float turn = own * 9.0 + now * mix(2.0, 8.0, a);
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	// Turned away now and then, as something flat that tumbles is.
	corner.x *= 0.35 + 0.65 * abs(sin(turn * 1.3));
	// Far away they get no smaller than what can be drawn.
	middle.xy += corner * max(wide, -middle.z * 0.0011) * step(0.01, left);
	if (mode == 1) {
		paint *= 0.8 + 0.7 * pow(abs(sin(turn * 0.9)), 6.0);
	}
	VERTEX = middle.xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0) + vec3(0.0, 0.0, 0.6));
	POSITION = PROJECTION_MATRIX * middle;
}

void fragment() {
	ALBEDO = paint;
	ALPHA = shows * 0.9;
}
