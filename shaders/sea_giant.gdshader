shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The giant of the reef far off under the surface, see SeaLight: one dark shape in flat faces, with its
// back a little lighter. It keeps its place round the camera. Its fins and tail move as in
// creature.gdshader.
uniform float there = 1.0;
// The plain sky behind it, which it fades into: see sea_light.gdshader.
uniform vec3 top : source_color = vec3(0.12, 0.62, 0.85);
uniform vec3 horizon : source_color = vec3(0.05, 0.25, 0.63);
uniform float curve = 0.15;
uniform vec3 dark : source_color = vec3(0.02, 0.11, 0.36);
uniform vec3 edge : source_color = vec3(0.05, 0.3, 0.62);
// Where the tail and the fins are joined on, how long it is (m), and beats in a second.
uniform float tail = 0.0;
uniform float wing = 0.0;
uniform float body_long = 190.0;
uniform float pace = 0.05;
varying vec3 world;

void vertex() {
	float part = 1.0 - UV.y;
	float beat = TAU * TIME * pace;
	if (part > 0.45 && part < 0.55) {
		float out_there = max(abs(VERTEX.x) - wing, 0.0);
		float a = sin(beat - out_there / body_long) * 0.3;
		VERTEX.y += out_there * sin(a);
		VERTEX.x -= sign(VERTEX.x) * out_there * (1.0 - cos(a));
	} else if (part > 0.65 && part < 0.75) {
		VERTEX.x += sin(beat - VERTEX.z / body_long * 5.0) * max(VERTEX.z - tail, 0.0) * 0.12;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * world, 1.0);
	// In front of the surface and behind all that stands on the sea bed.
	POSITION.z = POSITION.w * 0.00012 / length(world);
}

void fragment() {
	vec3 facet = normalize(cross(dFdx(world), dFdy(world)));
	facet *= dot(facet, world) > 0.0 ? -1.0 : 1.0;
	float high = clamp(asin(clamp(normalize(world).y, -1.0, 1.0)) / (PI * 0.5), 0.0, 1.0);
	vec3 plain = mix(horizon, top, 1.0 - pow(1.0 - high, 1.0 / curve));
	ALBEDO = mix(plain, mix(dark, edge, smoothstep(-0.2, 1.0, facet.y)), there);
}
