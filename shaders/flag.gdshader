shader_type spatial;
render_mode cull_disabled;
// Flags of all the worlds that came to the race. INSTANCE_CUSTOM.x says which one: its
// colors, its bands and its sign all come from that number, so no two worlds share one.
// UV runs from the pole (0) to the free edge (1), and down.

// How much air there is to move it. 0 on a moon, where a rod holds it up.
uniform float wind = 1.0;
uniform float tempo = 6.0;
varying flat float mine;

const vec3 CLOTH[12] = {vec3(0.86, 0.06, 0.07), vec3(0.95, 0.93, 0.88), vec3(0.03, 0.1, 0.45), vec3(1.0, 0.62, 0.02), vec3(0.02, 0.4, 0.16), vec3(0.02, 0.02, 0.03),
	vec3(0.02, 0.55, 0.62), vec3(0.45, 0.05, 0.5), vec3(1.0, 0.25, 0.02), vec3(0.3, 0.62, 0.95), vec3(0.9, 0.2, 0.45), vec3(0.75, 0.85, 0.1)};

float pick(float n) {
	return fract(sin((mine * 733.0 + n) * 12.9898) * 43758.5453);
}

void vertex() {
	mine = INSTANCE_CUSTOM.x;
	float wave = sin(UV.x * 7.0 - TIME * tempo + mine * 40.0);
	VERTEX.z += wave * UV.x * 0.09 * wind;
	VERTEX.y -= UV.x * UV.x * 0.08 * wind;
	NORMAL = normalize(NORMAL + vec3(-cos(UV.x * 7.0 - TIME * tempo + mine * 40.0) * 0.55 * wind * UV.x, 0.0, 0.0));
}

void fragment() {
	int one = int(pick(1.0) * 12.0);
	int two = (one + 1 + int(pick(2.0) * 11.0)) % 12;
	int three = (two + 1 + int(pick(3.0) * 10.0)) % 12;
	if (three == one) {
		three = (three + 1) % 12;
	}
	vec2 at = UV;
	vec3 color = CLOTH[one];
	float kind = floor(pick(4.0) * 7.0);
	if (kind < 1.0) {
		color = CLOTH[int(floor(at.y * 3.0)) % 2 == 0 ? one : two];
	} else if (kind < 2.0) {
		color = CLOTH[at.x < 0.36 ? two : one];
	} else if (kind < 3.0) {
		color = at.x * 0.75 + at.y < 0.85 ? CLOTH[one] : CLOTH[two];
	} else if (kind < 4.0) {
		color = max(abs(at.x - 0.5) * 1.5, abs(at.y - 0.5)) > 0.4 * 1.0 && (at.x < 0.1 || at.x > 0.9 || at.y < 0.14 || at.y > 0.86) ? CLOTH[two] : CLOTH[one];
	} else if (kind < 5.0) {
		color = abs(at.y - 0.5) * 1.6 < 0.5 - at.x ? CLOTH[two] : CLOTH[one];
	} else if (kind < 6.0) {
		color = abs(at.y - 0.5) < 0.16 ? CLOTH[two] : CLOTH[one];
	}
	// Its sign, in the middle.
	vec2 p = (at - vec2(kind >= 1.0 && kind < 2.0 ? 0.68 : 0.5, 0.5)) * vec2(1.5, 1.0) / 0.27;
	float far = length(p);
	float turn = atan(p.x, -p.y);
	float sign_of = floor(pick(5.0) * 7.0);
	float points = 3.0 + floor(pick(6.0) * 5.0);
	float on = 0.0;
	if (sign_of < 1.0) {
		on = step(far, 1.0);
	} else if (sign_of < 2.0) {
		on = step(far, 1.0) * step(0.6, far);
	} else if (sign_of < 4.0) {
		float part = abs(fract(turn / TAU * points + 0.5) - 0.5) * 2.0;
		on = step(far, mix(1.15, 0.45, part));
	} else if (sign_of < 5.0) {
		on = step(far, 1.0) * step(0.85, length(p - vec2(0.5, -0.15)));
	} else if (sign_of < 6.0) {
		on = step(min(abs(p.x), abs(p.y)), 0.26) * step(max(abs(p.x), abs(p.y)), 1.0);
	} else {
		on = max(step(length(p - vec2(-0.55, 0.3)), 0.42), max(step(length(p - vec2(0.55, 0.3)), 0.42), step(length(p - vec2(0.0, -0.55)), 0.42)));
	}
	ALBEDO = mix(color, CLOTH[three], on);
	ROUGHNESS = 0.85;
	// Light comes through the cloth, so that it reads against the sky and at night.
	EMISSION = ALBEDO * 0.22;
}
