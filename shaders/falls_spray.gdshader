shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// The clouds of spray at the foot of the great falls, see GreatFalls. Each comes up out of the
// water, grows as it rolls away, and is gone. UV and UV2.x are where it starts, UV2.y is when.
#include "res://shaders/gloss.gdshaderinc"
uniform vec3 lit : source_color = vec3(1.0, 0.95, 0.94);
uniform vec3 dark : source_color = vec3(0.72, 0.72, 0.92);
varying vec3 facing;
varying float there;

void vertex() {
	vec3 from = vec3(UV, UV2.x);
	float age = fract(TIME * 0.035 + UV2.y);
	float size = length(VERTEX);
	vec3 way = vec3(from.x * 0.35, size * (0.9 + 0.5 * UV2.y), size * 0.7);
	VERTEX = from + way * age + VERTEX * (0.45 + 0.75 * sqrt(age));
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	there = smoothstep(0.0, 0.15, age) * smoothstep(1.0, 0.45, age);
}

void fragment() {
	// Flat faces, as on all that is rock or cloud here, and soft where they turn away.
	vec3 face = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	vec3 out_to = normalize((INV_VIEW_MATRIX * vec4(face, 0.0)).xyz);
	float light = clamp(dot(mix(out_to, normalize(facing), 0.5), gloss.xyz) * 0.5 + 0.55, 0.0, 1.0);
	ALBEDO = mix(dark, lit, light);
	ALPHA = there * 0.62 * smoothstep(0.1, 0.85, dot(normalize(NORMAL), VIEW));
}
