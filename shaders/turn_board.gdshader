shader_type spatial;
render_mode unshaded, fog_disabled;
// The arrows beside super tight turns (TurnBoards). They shine through haze, snow and dust, so
// that they are seen in time in any weather.

uniform vec3 color : source_color = vec3(1.0, 0.5, 0.05);
uniform float strength = 2.0;

void fragment() {
	ALBEDO = color * strength;
}
