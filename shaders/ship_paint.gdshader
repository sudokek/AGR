shader_type spatial;
// Every ship is painted with this one, so that there is only one kind of
// material to prepare. Three of the picture's colors can be swapped for others.

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D glow : source_color, hint_default_black, filter_linear_mipmap;
uniform vec3 main_from : source_color = vec3(0.0);
uniform vec3 main_to : source_color = vec3(0.0);
uniform vec3 accent_from : source_color = vec3(0.0);
uniform vec3 accent_to : source_color = vec3(0.0);
uniform vec3 glass_from : source_color = vec3(0.0);
uniform vec3 glass_to : source_color = vec3(0.0);
// Off for our own models, whose picture already has the right colors.
uniform bool swap = false;
// The hover gear under a bought ship isn't in its picture. Its places lie two pictures further
// to the right, and stand for these eight tones and how brightly each of them shines.
uniform vec3 tones[8] : source_color;
uniform float tones_shine[8];
uniform float roughness = 0.6;
uniform float metallic = 0.0;
// How hard the engines work: 0 is letting go, 1 full throttle and 2 a boost.
instance uniform float heat = 1.0;
// How much faster than sound it is, 0 to 1: what meets the air first glows from it.
instance uniform float rush = 0.0;

varying vec3 ahead;

void vertex() {
	ahead = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
}

// Darker shades of the same color change along with it.
vec3 swapped(vec3 color, vec3 from, vec3 to) {
	float amount = dot(color, from) / max(dot(from, from), 0.00001);
	float off = length(color - from * amount) / (length(color) + 0.001);
	return mix(color, to * amount, 1.0 - smoothstep(0.05, 0.16, off));
}

vec3 painted(vec3 color) {
	if (!swap) {
		return color;
	}
	return max(swapped(color, main_from, main_to) + swapped(color, accent_from, accent_to) + swapped(color, glass_from, glass_to) - color * 2.0, vec3(0.0));
}

void fragment() {
	ALBEDO = painted(texture(paint, UV).rgb);
	vec3 shine = painted(texture(glow, UV).rgb);
	// The sixth of our own models' eight tones is the inside of the engines. In a bought
	// model's picture nothing tells that from what else glows.
	bool hot = swap || UV.x > 0.625 && UV.x < 0.75;
	if (swap && UV.x > 1.5) {
		int tone = clamp(int(UV.x * 8.0) - 16, 0, 7);
		ALBEDO = tones[tone];
		shine = tones[tone] * tones_shine[tone];
		hot = tone == 5;
	}
	if (hot) {
		float most = max(shine.r, max(shine.g, shine.b));
		shine = mix(shine, vec3(most), 0.22 * heat) * (0.35 + 0.9 * heat);
	}
	// Where the hull faces the way it flies, and thinner along its rims.
	float front = pow(clamp(dot(normalize(NORMAL), ahead), 0.0, 1.0), 2.0);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	shine += vec3(1.0, 0.42, 0.14) * rush * (front * 1.6 + rim * (0.35 + 0.65 * front));
	EMISSION = shine;
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
