shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The roof of leaves over the forest, for the weather "Shafts of sun": see SunShafts. Big plates of leaves on
// a grid that goes along with the camera, each always at the same place in the world. Round the holes
// the light comes through them. Over them lies one flat lid, so that nothing else shows between them:
// dark too, and in its holes the daylight.
#include "res://shaders/shaft_light.gdshaderinc"
uniform int across = 56;
uniform float apart = 230.0;
uniform float roof = 780.0;
uniform float there = 1.0;
// How far off the roof is half lost in the light behind the trees (m).
uniform float reach = 2900.0;
uniform vec3 dark : source_color = vec3(0.015, 0.085, 0.085);
uniform vec3 leaf : source_color = vec3(0.04, 0.18, 0.15);
uniform vec3 glow : source_color = vec3(0.56, 0.8, 0.3);
uniform vec3 day : source_color = vec3(0.93, 1.0, 0.66);
uniform vec3 mist : source_color = vec3(0.1, 0.34, 0.3);
uniform vec3 clearing : source_color = vec3(0.31, 0.66, 0.49);
varying vec3 world;
varying flat float shade;
varying flat float lid;

vec4 dice(vec2 p) {
	vec4 q = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

void vertex() {
	lid = COLOR.g;
	shade = COLOR.r;
	if (lid > 0.5) {
		VERTEX.xz = VERTEX.xz * float(across) * apart * 0.5 + CAMERA_POSITION_WORLD.xz;
		VERTEX.y = roof + 120.0;
		world = VERTEX;
	} else {
		vec2 cell = floor(CAMERA_POSITION_WORLD.xz / apart) + vec2(float(INSTANCE_ID % across), float(INSTANCE_ID / across)) - float(across / 2);
		vec4 a = dice(cell);
		vec4 b = dice(cell + 71.0);
		vec3 middle = vec3((cell.x + 0.5 + (a.x - 0.5) * 0.7) * apart, roof + (a.z - 0.5) * 120.0, (cell.y + 0.5 + (a.y - 0.5) * 0.7) * apart);
		float turn = b.x * TAU;
		vec2 lean = (b.yz - 0.5) * 0.3;
		vec3 v = mat3(vec3(cos(turn), 0.0, sin(turn)), vec3(0.0, 1.0, 0.0), vec3(-sin(turn), 0.0, cos(turn))) * VERTEX;
		v.y += dot(v.xz, lean);
		VERTEX = middle + v * apart * (0.85 + 0.4 * a.w);
		world = VERTEX;
		shade = shade * 0.65 + b.w * 0.35;
	}
	// Whoever looks at the map from above, as in the track editor, sees no roof.
	if (CAMERA_POSITION_WORLD.y > roof - 120.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	// Each face ends at a line of its own, so the rim of a hole is made of leaves.
	float inside = in_shaft(world) + (lid > 0.5 ? 40.0 : 40.0 * shade - 10.0);
	if (lid < 0.5 && inside > 0.0) {
		discard;
	}
	float through = smoothstep(-170.0, 0.0, inside);
	vec3 color = lid > 0.5 ? dark : mix(dark, leaf, shade);
	color = mix(color, glow * (0.4 + 0.6 * shade), through * through * 0.9);
	// The daylight in a hole is brightest in its middle.
	color = mix(color, mix(glow * 1.5, day, smoothstep(0.0, 75.0, inside)), lid * smoothstep(-4.0, 4.0, inside));
	// First into the dark air under it, and at its far end into the light behind the trees, which is
	// warmer toward the sun.
	vec3 to = world - CAMERA_POSITION_WORLD;
	float away = length(to);
	vec3 sunny = mix(clearing, glow, 0.55 * pow(max(dot(normalize(to.xz), normalize(shaft_way.xy)), 0.0), 3.0));
	color = mix(color, mix(mist, sunny, smoothstep(2200.0, 5600.0, away)), 1.0 - exp(-pow(away / reach, 2.0)));
	ALBEDO = mix(mist, color, there);
}
