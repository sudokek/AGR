shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The avalanche, see SnowSlide: clumps of a cloud of snow that come down the peak in one long
// stream, swell up at its front and sink into it. UV: how far to the side each is (-1 to 1) and when
// it comes, UV2: how large it is and how high it flies.
uniform vec3 sun = vec3(-0.84, 0.24, -0.48);
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.53, 0.7, 0.9);
uniform vec3 lit : source_color = vec3(0.98, 1.0, 1.0);
uniform vec3 edge : source_color = vec3(0.98, 1.0, 1.0);
uniform vec3 pale : source_color = vec3(0.8, 0.83, 1.0);
uniform vec3 dark : source_color = vec3(0.5, 0.56, 0.9);
// Where the slope is: across, and down the way of the avalanche.
uniform sampler2D slope : filter_linear, repeat_disable;
// How large its clumps are at the top and at its front (m).
uniform vec2 clump = vec2(100.0, 420.0);
// How long a clump is on its way (s).
uniform float takes = 45.0;
// How far down its front is by now, as a share of its whole way.
uniform float front = 1.0;
varying flat vec3 paint;
#include "res://shaders/far_depth.gdshaderinc"

void vertex() {
	float along = fract(TIME / takes + UV.y);
	// It slows down and piles up at its front, which comes down in tongues.
	float way = 1.0 - pow(1.0 - along, 1.55);
	float reach = front * way * (0.95 - 0.26 * UV.x * UV.x + 0.05 * sin(UV.x * 9.0 + 1.0));
	// High up the clumps keep to the middle of the track, and lie on it. Beside it they would float.
	float spread = smoothstep(0.45, 0.85, way);
	vec3 at = textureLod(slope, vec2(UV.x * mix(0.27, 0.5, spread) + 0.5, reach), 0.0).xyz;
	at += vec3(0.0, 60.0, -110.0) * (1.0 - spread);
	float grown = pow(mix(reach, way, 0.6), 2.2);
	float size = mix(clump.x, clump.y, grown) * UV2.x * (1.0 - 0.25 * UV.x * UV.x);
	// High up only the middle of the stream is thick.
	size *= mix(1.0 - 0.7 * UV.x * UV.x, 1.0, smoothstep(0.15, 0.55, reach));
	size *= smoothstep(0.0, 0.06, along) * smoothstep(1.0, 0.9, along);
	// Clumps roll over as they come.
	float turn = TIME * 0.25 + UV.y * 40.0;
	mat3 roll = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(turn), sin(turn)), vec3(0.0, -sin(turn), cos(turn)));
	at.y += size * (UV2.y * (0.2 + 1.3 * grown) - 0.1);
	vec3 facing = roll * NORMAL;
	vec3 corner = roll * VERTEX;
	VERTEX = at + corner * size;
	// Each clump is lit like a ball, and the whole cloud like a larger one.
	float light = clamp(dot(facing, sun) * 0.38 + 0.36 + 0.26 * facing.y - 0.16 * UV.x, 0.0, 1.0);
	light = mix(light, floor(light * 6.0 + 0.5) / 6.0, 0.6);
	// White in the sun and a little blue in the shade of the peak.
	paint = light < 0.4 ? mix(dark, pale, light / 0.4) : light < 0.72 ? mix(pale, lit, (light - 0.4) / 0.32) : mix(lit, edge, (light - 0.72) / 0.28);
	POSITION = far_position(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	ALBEDO = mix(mist, paint, there);
}
