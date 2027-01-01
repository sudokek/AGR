shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// What lies over the chimneys of an acid world under the storm sky, see StormSlit: soot, so that
// they stand black in front of the pale mountains. What glows on them still does (UV.x as in
// scenery.gdshader), and the side toward the slit of light keeps a little of its warmth.
uniform float there = 1.0;
uniform vec3 sun = vec3(0.0, 0.15, -1.0);
uniform vec3 soot : source_color = vec3(0.05, 0.033, 0.1);
uniform vec3 warm : source_color = vec3(0.24, 0.13, 0.27);
varying vec3 facing;

void vertex() {
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	float lit = smoothstep(0.55, 1.0, dot(normalize(facing), sun));
	ALBEDO = mix(soot, warm, lit * 0.6);
	ALPHA = 0.8 * there * step(0.6, UV.x);
}
