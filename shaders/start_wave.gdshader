shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap, depth_draw_never, shadows_disabled, fog_disabled;
// The blast of all engines at GO!, as a low swell of air that rolls back over the grid, see
// RaceStart. It bends what is behind it, and a little dust rides on it.
// UV.x is -1 to 1 across the road, UV.y goes over it from front to back.

// 0 as it begins, 1 as it is gone.
uniform float age = 0.0;
uniform vec3 tint : source_color = vec3(0.9);
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;

uniform sampler3D noise : repeat_enable, filter_linear;

varying float across;

void vertex() {
	across = UV.x;
	float high = mix(2.4, 4.6, age) * (0.75 + 0.35 * sin(across * 9.0 + age * 6.0) * sin(across * 4.0 - age * 9.0));
	VERTEX.y *= high;
	// The middle runs ahead of the sides.
	VERTEX.z = VERTEX.z * mix(1.6, 3.5, age) - across * across * 7.0;
}

void fragment() {
	float there = smoothstep(0.0, 0.015, age) * (1.0 - smoothstep(0.45, 1.0, age)) * smoothstep(3.0, 10.0, -VERTEX.z) * smoothstep(1.0, 0.8, abs(across));
	if (there < 0.01) {
		discard;
	}
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec2 uv = SCREEN_UV + NORMAL.xy * vec2(0.02, -0.035) * there * (1.0 - edge * 0.6);
	float torn = texture(noise, vec3(across * 5.0, UV.y * 0.7 - age * 1.5, age)).r * 0.6 + texture(noise, vec3(across * 13.0, UV.y * 1.5 + age * 2.0, age)).r * 0.4;
	float low = 1.0 - sin(UV.y * PI);
	float dusty = smoothstep(0.25, 0.75, torn) * (0.35 + 0.8 * low + 0.3 * pow(edge, 3.0));
	dusty = min(dusty * there, 0.6);
	// The dust has the light of the place on it, and the rest is only what is behind it.
	ALBEDO = tint * dusty;
	EMISSION = textureLod(screen, uv, 0.0).rgb * (1.0 - dusty);
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
	ALPHA = smoothstep(0.0, 0.15, there);
}
