shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// The crystals of the mother lode, see MotherLode. They light up by themselves: each face has its own
// gold, deep at the foot and pale at the top.
// UV.x is across a face, from -1 to 1, UV.y along the crystal. COLOR.r is different for each face.
uniform vec3 deep : source_color = vec3(0.42, 0.13, 0.01);
uniform vec3 gold : source_color = vec3(1.0, 0.64, 0.07);
uniform vec3 pale : source_color = vec3(1.0, 0.9, 0.52);
uniform vec3 haze : source_color = vec3(0.13, 0.14, 0.29);
// How much thicker than usual the air is, as in a fog bank.
uniform float mist = 0.0;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

void fragment() {
	float away = distance(CAMERA_POSITION_WORLD, world);
	// Its own light comes from the front left, so that no two faces next to each other look the same.
	float side = dot(normalize(facing), vec3(-0.72, 0.35, 0.6));
	float tone = smoothstep(-0.7, 0.95, side) + (COLOR.r - 0.5) * 0.4;
	// A slow wave of light goes up through all of it.
	float wave = sin(world.y * 0.0042 - TIME * 0.45);
	// Deep amber at the foot and on the far side, then gold, then pale where the light leaves it.
	float light = clamp(0.62 * smoothstep(0.1, 1.0, UV.y) + 0.56 * tone - 0.2 + 0.06 * COLOR.b + 0.03 * wave, 0.0, 1.0);
	vec3 color = light < 0.6 ? mix(deep, gold, light / 0.6) : mix(gold, pale, (light - 0.6) / 0.4);
	color *= 0.62 + 0.66 * light;
	// The edges catch the light. Far off they would only flicker.
	float edge = smoothstep(0.94, 1.0, abs(UV.x)) * (1.0 - smoothstep(0.03, 0.12, fwidth(UV.x)));
	color = mix(color, pale, edge * 0.5);
	// A little of the air is in front of it all the same, and its foot stands in the dark.
	ALBEDO = mix(color, haze, 1.0 - exp(-away * (0.00005 + mist)));
}
