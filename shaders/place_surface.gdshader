shader_type spatial;
// Everything in a hall that isn't a ship or alive: painted on its faces, with a little dirt
// so that no wall is one flat color, and darker where it meets the floor. UV.x: 1 painted,
// 0 glows, 0.5 glows in the place's own color. UV.y: how smooth it is, or how brightly it
// glows.
uniform vec3 tint : source_color = vec3(1.0, 0.55, 0.12);
uniform float grime = 0.5;
#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/gloss.gdshaderinc"
varying vec3 spot;
varying vec3 world_normal;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	if (UV.x < 0.75) {
		color = UV.x > 0.25 ? tint : color;
		ALBEDO = color * 0.4;
		EMISSION = color * UV.y;
	} else {
		float dirt = noise(spot * 0.45) * 0.6 + noise(spot * vec3(2.6, 1.1, 2.6)) * 0.4;
		ALBEDO = color * mix(1.0, 0.62 + 0.76 * dirt, grime) * mix(0.62, 1.0, smoothstep(-0.1, 1.3, spot.y));
		EMISSION = ALBEDO * bounced(spot, normalize(world_normal));
		ROUGHNESS = clamp(0.92 - UV.y * 0.62 + (dirt - 0.5) * 0.3, 0.12, 1.0);
		METALLIC = UV.y * 0.55;
		SPECULAR = 0.4;
		// The steps the ships stand on are as smooth as the floor.
		if (gloss.w > 0.0 && world_normal.y > 0.9 && spot.y > 0.2 && spot.y < 9.0) {
			ROUGHNESS = 0.14;
			SPECULAR = 1.0;
		}
	}
}
