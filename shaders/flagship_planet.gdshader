shader_type spatial;
render_mode unshaded, fog_disabled;
// A planet outside the flagship's window. Its colors and the light on it run softly from
// corner to corner, so that no single face shows. UV.x: 1 is plain ground, 0 shines by itself.
uniform vec3 sun = vec3(0.0, 0.0, 1.0);
uniform vec3 sky : source_color = vec3(0.0);
uniform vec4 haze : source_color = vec4(0.0);
varying vec3 facing;
varying vec3 outwards;
varying vec3 eye;

void vertex() {
	facing = mat3(MODEL_MATRIX) * NORMAL;
	outwards = mat3(MODEL_MATRIX) * VERTEX;
	eye = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 from = normalize(sun);
	float lit = clamp(dot(normalize(facing), from) * 0.9 + 0.25, 0.0, 1.0);
	vec3 color = mix(mix(sky, COLOR.rgb, lit), COLOR.rgb * 1.5, 1.0 - UV.x);
	// Thin air, brightest at the edge on the day side.
	float edge = pow(clamp(1.0 - abs(dot(normalize(outwards), normalize(eye))), 0.0, 1.0), 3.0);
	ALBEDO = mix(color, haze.rgb, haze.a * edge * smoothstep(-0.25, 0.5, dot(normalize(outwards), from)));
}
