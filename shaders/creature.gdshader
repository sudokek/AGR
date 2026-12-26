shader_type spatial;
// Animals and locals, moved here so that they cost the processor nothing.
// UV.x says what a face does, as in scenery.gdshader: 1 plain, 0.25 glows softly, 0 glows.
// 1 - UV.y says which part it is, see art/scenery/creatures/BRIEF.md: 0.1 to 0.4 legs,
// 0.5 wings, 0.6 head, 0.7 tail, 0.8 the arm that throws.

// How often it beats its wings or takes a step in a second.
uniform float pace = 0.5;
// Where its parts are joined on (m).
uniform float hip = 0.0;
uniform vec2 neck = vec2(0.0);
uniform float tail = 0.0;
uniform float wing = 0.0;
uniform vec3 shoulder = vec3(0.0);
uniform float body_long = 10.0;
// How far each of them moves (radians, and a share of the length for the tail).
uniform float swing = 0.38;
uniform float flap = 0.5;
uniform float sway = 0.16;
// 1: every copy goes round in a circle. INSTANCE_CUSTOM is where on it (0 to 1), rounds
// per second and how wide it is.
uniform float circles = 0.0;
// 1: a copy may stand still. INSTANCE_CUSTOM is then where it is in its step, how much it
// walks and how far its head is down (each 0 to 1).
uniform float rests = 0.0;
instance uniform float phase = 0.0;
// 0 to 1 while an arm throws.
instance uniform float throwing = 0.0;
// Other coats over the same model, for a kind that comes in several. INSTANCE_CUSTOM.w is
// which one a copy has. patterns: 0 as it was made, 1 bands across, 2 spots, 3 dark above
// and light below, 4 a line along its side. Then the colours of the body, of the marks on
// it, and of what the model itself has painted in second_was, such as its fins.
uniform int patterns[8];
uniform vec3 body[8] : source_color;
uniform vec3 marks[8] : source_color;
uniform vec3 second[8] : source_color;
uniform vec3 second_was : source_color = vec3(0.0);
// How high the middle of its body is (m).
uniform float waist = 0.1;
varying flat int coat;
varying vec3 home;
varying vec3 world_normal;

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
	float part = 1.0 - UV.y;
	float mine = phase + INSTANCE_CUSTOM.x * 7.0;
	float beat = TAU * (TIME * pace + mine);
	float walks = 1.0;
	float low = 0.0;
	float step_beat = beat;
	if (rests > 0.5) {
		walks = INSTANCE_CUSTOM.y;
		low = INSTANCE_CUSTOM.z;
		beat = TAU * (TIME * pace * 0.4 + float(INSTANCE_ID) * 0.37);
		step_beat = TAU * INSTANCE_CUSTOM.x;
	}
	vec3 v = VERTEX;
	home = VERTEX;
	coat = int(INSTANCE_CUSTOM.w + 0.5);
	vec3 n = NORMAL;
	if (part > 0.05 && part < 0.45) {
		float step_now = step_beat + (part > 0.25 ? PI : 0.0);
		float below = max(hip - v.y, 0.0);
		float a = sin(step_now) * swing * walks;
		v.z += below * sin(a);
		// The foot comes off the ground while it goes forwards.
		v.y += below * (1.0 - cos(a)) + max(-cos(step_now), 0.0) * below * 0.14 * walks;
	} else if (part > 0.45 && part < 0.55) {
		float out_there = max(abs(v.x) - wing, 0.0);
		float a = sin(beat - out_there / body_long) * flap;
		v.y += out_there * sin(a);
		v.x -= sign(v.x) * out_there * (1.0 - cos(a));
	} else if (part > 0.55 && part < 0.65) {
		mat2 nod = turn(sin(beat * 0.5) * 0.09 - low * 0.95);
		v.yz = nod * (v.yz - neck) + neck;
		n.yz = nod * n.yz;
	} else if (part > 0.65 && part < 0.75) {
		float back = max(v.z - tail, 0.0);
		v.x += sin(beat - v.z / body_long * 5.0) * back * sway;
	} else if (part > 0.75 && throwing > 0.0) {
		// Back first, then over the head.
		mat2 arm = turn(-mix(sin(throwing * 5.2) * 0.9, 3.98, smoothstep(0.35, 0.6, throwing)) * (1.0 - smoothstep(0.75, 1.0, throwing)));
		v.yz = arm * (v.yz - shoulder.yz) + shoulder.yz;
		n.yz = arm * n.yz;
	}
	if (circles > 0.5) {
		float a = TAU * fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y);
		vec3 ahead = vec3(-sin(a), 0.0, cos(a)) * sign(INSTANCE_CUSTOM.y);
		vec3 right = cross(ahead, vec3(0.0, 1.0, 0.0));
		// The model's own size is in its matrix, and the circle is not to grow with it.
		vec3 middle = vec3(cos(a), 0.0, sin(a)) * INSTANCE_CUSTOM.z / length(MODEL_MATRIX[0].xyz);
		v = middle + right * v.x + vec3(0.0, v.y, 0.0) - ahead * v.z;
		n = right * n.x + vec3(0.0, n.y, 0.0) - ahead * n.z;
	}
	VERTEX = v;
	NORMAL = normalize(n);
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	// Flat facets, however far a part has bent.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(facet, VIEW) < 0.0 ? -facet : facet;
	vec3 paint = COLOR.rgb;
	int pattern = patterns[coat];
	if (pattern > 0 && UV.x > 0.1) {
		float on = 0.0;
		if (pattern == 1) {
			on = step(0.1, sin(home.z * 3.4 + 0.6));
		} else if (pattern == 2) {
			vec2 cell = vec2(home.z, home.y + abs(home.x) * 0.7) * 1.25;
			cell.x += 0.5 * mod(floor(cell.y), 2.0);
			on = 1.0 - step(0.3, length(fract(cell) - 0.5));
		} else if (pattern == 3) {
			on = step(waist, home.y);
		} else {
			on = 1.0 - step(0.3, abs(home.y - waist));
		}
		paint = distance(paint, second_was) < 0.12 ? second[coat] : mix(body[coat], marks[coat], on);
	}
	ALBEDO = paint;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (UV.x < 0.1) {
		EMISSION = paint * 1.7;
	} else if (UV.x < 0.4) {
		EMISSION = paint * 0.5;
	}
}
