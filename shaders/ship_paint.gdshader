shader_type spatial;
// Every ship is painted with this one, so that there is only one kind of
// material to prepare. Two of the picture's colors can be swapped for others.

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D glow : source_color, hint_default_black, filter_linear_mipmap;
uniform vec3 main_from : source_color = vec3(0.0);
uniform vec3 main_to : source_color = vec3(0.0);
uniform vec3 accent_from : source_color = vec3(0.0);
uniform vec3 accent_to : source_color = vec3(0.0);
// Off for our own models, whose picture already has the right colors.
uniform bool swap = false;
uniform float roughness = 0.6;
uniform float metallic = 0.0;

// Darker shades of the same color change along with it.
vec3 swapped(vec3 color, vec3 from, vec3 to) {
	float amount = dot(color, from) / dot(from, from);
	float off = length(color - from * amount) / (length(color) + 0.001);
	return mix(color, to * amount, 1.0 - smoothstep(0.05, 0.16, off));
}

vec3 painted(vec3 color) {
	if (!swap) {
		return color;
	}
	return max(swapped(color, main_from, main_to) + swapped(color, accent_from, accent_to) - color, vec3(0.0));
}

void fragment() {
	ALBEDO = painted(texture(paint, UV).rgb);
	EMISSION = painted(texture(glow, UV).rgb);
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
