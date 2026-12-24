shader_type canvas_item;
// Red glow round the edges of the screen when the ship is hurt.
uniform float strength = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	COLOR = vec4(1.0, 0.06, 0.04, smoothstep(0.65, 1.35, length(p)) * strength);
}
