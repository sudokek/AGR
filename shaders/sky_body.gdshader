shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_mix;
// A planet, a moon or a far sun in the sky, painted on its faces. It is lit from the
// side the world's sun is on, so it shows a phase, and its dark side is the colour of
// the sky. UV.x is as in scenery.gdshader: below 0.4 a face glows by itself.
// Direction to the sun.
uniform vec3 sun = vec3(0.4, 0.5, 0.75);
// How flat the model is drawn along the line of sight, see SkyBodies.
uniform float squash = 0.25;
uniform vec3 sky : source_color = vec3(0.0);
// 0 in a clear sky, 1 when the weather has closed it.
uniform float hidden = 0.0;
// How much of the sky's color each one always has.
instance uniform float faint = 0.0;
// How far its sun has moved behind it, so that more of it is night, and the air round it.
instance uniform float dusk = 0.0;
instance uniform vec4 haze : source_color = vec4(0.0);
// 1 for the stars: small lights that twinkle, INSTANCE_CUSTOM.x is how bright and y when.
uniform float star = 0.0;
varying vec3 facing;
varying float light;
varying vec3 outwards;
varying vec3 way;

void vertex() {
	light = INSTANCE_CUSTOM.x * (0.85 + 0.15 * sin(TIME * 2.0 + INSTANCE_CUSTOM.y));
	// As the model was before it was flattened.
	facing = normalize(mat3(MODEL_MATRIX) * (NORMAL * vec3(1.0, 1.0, 1.0 / (squash * squash))));
	outwards = normalize(mat3(MODEL_MATRIX) * (VERTEX * vec3(1.0, 1.0, 1.0 / (squash * squash))));
	way = normalize(MODEL_MATRIX[3].xyz - CAMERA_POSITION_WORLD);
}

void fragment() {
	vec3 from = normalize(sun + way * dusk);
	float lit = clamp(dot(normalize(facing), from) * 0.9 + mix(0.25, 0.1, min(dusk, 1.0)), 0.0, 1.0);
	vec3 color = UV.x < 0.4 ? COLOR.rgb * 1.5 : mix(sky, COLOR.rgb, lit);
	// Thin air, brightest at the edge on the day side.
	float edge = pow(clamp(1.0 - abs(dot(normalize(outwards), way)), 0.0, 1.0), 3.0);
	color = mix(color, haze.rgb, haze.a * edge * smoothstep(-0.25, 0.5, dot(normalize(outwards), from)));
	if (star > 0.5) {
		color = vec3(light * 1.3);
	}
	ALBEDO = mix(color, sky, max(hidden, faint));
}
