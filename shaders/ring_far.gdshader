shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The road of the ring world from far away (RingFar). NORMAL is the way it widens, UV.x the
// side of it, UV.y how far along the lap (m).

uniform float lap = 40000.0;
uniform float radius = 5580.0;
uniform vec3 star = vec3(0.6, 0.69, -0.41);
uniform float middle = 0.0;
// How wide the planet in the ring's middle is, as a share of the ring.
uniform float planet = 0.6667;
// It comes in between these (m).
uniform float from = 2600.0;
uniform float full = 5200.0;
varying float shown;
varying float day;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = distance(place, CAMERA_POSITION_WORLD);
	shown = smoothstep(from, full, far);
	// As wide as the road is, and never thinner than a few dots of the picture.
	float dot_wide = far * 2.0 / (PROJECTION_MATRIX[1][1] * -1.0 * VIEWPORT_SIZE.y);
	VERTEX += NORMAL * max(38.0, abs(dot_wide) * 4.0) * step(0.001, shown);
	vec2 to = vec2(radius - place.y, -place.z);
	day = smoothstep(-0.02, 0.16, dot(normalize(to), star.yz));
	// In the planet's shadow it is night.
	vec3 out_here = vec3(place.x - middle, place.y - radius, place.z);
	float along = min(dot(out_here, star), 0.0);
	day *= smoothstep(planet - 0.02, planet + 0.035, sqrt(max(dot(out_here, out_here) - along * along, 0.0)) / radius);
	// Off the land, towards whoever looks.
	VERTEX += normalize(CAMERA_POSITION_WORLD - place) * far * 0.004;
}

void fragment() {
	float off = abs(UV.x);
	float line = 1.0 - smoothstep(0.3, 0.55, off);
	// Twelve pulses go round with the race.
	float pulse = smoothstep(0.8, 1.0, fract(UV.y / lap * 12.0 - TIME * 0.12));
	vec3 light = mix(vec3(0.35, 0.8, 1.0), vec3(1.0, 0.97, 0.9), day * 0.55);
	ALBEDO = mix(vec3(0.02, 0.025, 0.045), light * (1.15 + 1.3 * pulse), line);
	ALPHA = shown * mix(mix(0.25, 0.75, day) * (1.0 - smoothstep(0.7, 1.0, off)), 1.0, line);
}
