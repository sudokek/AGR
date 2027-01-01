shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// The rivers of lava down the volcanoes, see LavaLake. UV.x: -1 to 1 across it. UV.y: metres along it
// from the top. They fade less in the haze than the rock, as they shine by themselves.
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.2, 0.08, 0.07);
uniform vec3 red : source_color = vec3(0.75, 0.13, 0.03);
uniform vec3 orange : source_color = vec3(1.0, 0.5, 0.11);
uniform vec3 white : source_color = vec3(1.0, 0.9, 0.55);
varying vec3 world;

float dice(float x) {
	return fract(sin(x * 91.7) * 437.5);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Long steps of brighter and darker lava that glide down.
	float run = UV.y / 210.0 - TIME * 0.05;
	float part = floor(run + UV.x * 0.35);
	float side = abs(UV.x);
	float core = 0.42 + 0.22 * dice(part);
	vec3 color = mix(orange * 1.45, red, step(0.78, side));
	color = mix(color, white * 1.7, step(side, core) * (0.45 + 0.55 * dice(part + 5.0)));
	float away = length(world - CAMERA_POSITION_WORLD);
	ALBEDO = mix(mist, color, exp(-away * mix(0.004, 0.00013, there)));
}
