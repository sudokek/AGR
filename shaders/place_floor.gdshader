shader_type spatial;
// The floor of a hall: big plates with seams, worn paint, marks of skids where the ships come
// in, and smooth enough to mirror the lights.
uniform vec3 tint : source_color = vec3(0.35, 0.36, 0.38);
uniform float plate = 6.0;
// How wide the lane in the middle is that ships use, 0 for none.
uniform float lane = 12.0;
#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/gloss.gdshaderinc"
varying vec3 spot;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = spot.xz;
	vec2 cell = floor(at / plate);
	vec2 in_cell = abs(fract(at / plate) - 0.5) * plate;
	float soft = max(fwidth(at.x), fwidth(at.y));
	float seam = 1.0 - smoothstep(0.03, 0.05 + soft, plate * 0.5 - max(in_cell.x, in_cell.y));
	// Far away they would only flicker.
	seam *= 1.0 - smoothstep(0.15, 0.6, soft);
	float worn = noise(at * 0.12) * 0.5 + noise(at * 0.55) * 0.3 + noise(at * 2.6) * 0.2;
	float marks = noise(vec2(at.x * 2.4, at.y * 0.07)) * noise(vec2(at.x * 0.6, at.y * 0.03 + 7.0));
	marks *= 1.0 - smoothstep(lane * 0.5, lane * 1.1 + 0.01, abs(at.x));
	vec3 color = tint * (0.72 + 0.5 * worn) * (0.9 + 0.2 * hash(cell));
	color *= 1.0 - 0.5 * smoothstep(0.32, 0.6, marks);
	color *= 1.0 - 0.6 * seam;
	ALBEDO = color;
	EMISSION = color * bounced(spot, vec3(0.0, 1.0, 0.0));
	ROUGHNESS = clamp(0.34 + 0.4 * (worn - 0.4) + 0.3 * seam, 0.14, 0.9) * (gloss.w > 0.0 ? 0.45 : 1.0);
	METALLIC = 0.1;
	SPECULAR = gloss.w > 0.0 ? 0.9 : 0.5;
}
