shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// The waves along the horizon, see GreatWaves. They stay round the camera. COLOR is what each face
// looks like without its foam, and how much foam there is (a ninth). UV.x is how high it is (1 is as
// high as it is away), UV.y how much light it gets, and UV2 where it lies along the wave and along
// the cut across it, where 9 is the tip of the lip.
uniform vec3 mist : source_color = vec3(0.1, 0.25, 0.26);
uniform vec3 foam_lit : source_color = vec3(0.92, 0.97, 0.91);
uniform vec3 foam_dark : source_color = vec3(0.27, 0.47, 0.48);
uniform vec3 foam_shade : source_color = vec3(0.45, 0.78, 0.72);
uniform float there = 1.0;
uniform float flash = 0.0;
// The sky behind them, as in torn_sky.gdshader, which they fade into.
uniform vec3 top : source_color = vec3(0.04, 0.06, 0.11);
uniform vec3 horizon : source_color = vec3(0.18, 0.37, 0.37);
uniform float veil = 0.0;
varying float light;
varying vec3 way;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + 1.0), at.x), at.y);
}

void vertex() {
	light = UV.y;
	if (UV.y >= 2.0) {
		// A bit of foam, and UV2 is its corner. It leaves the lip, flies with the wind and is gone.
		float age = fract(UV.y + TIME * 0.07);
		vec2 to = normalize(VERTEX.xz);
		vec3 aside = vec3(-to.y, 0.0, to.x);
		float turn = TIME * 0.8 + UV.y * 40.0;
		vec2 corner = vec2(UV2.x * cos(turn), UV2.x * sin(turn)) + UV2.y * vec2(-sin(turn), cos(turn));
		VERTEX += aside * (-2300.0 * age) + vec3(0.0, 900.0 * age * (0.9 - age) + 260.0 * sin(UV.y * 90.0) * age, 0.0);
		VERTEX += (aside * corner.x + vec3(0.0, corner.y, 0.0)) * smoothstep(0.0, 0.05, age) * (1.0 - age);
		light = 0.8;
	}
	VERTEX.xz += CAMERA_POSITION_WORLD.xz;
	// They heave, slowly, each in its own time.
	VERTEX.y *= 1.0 + 0.05 * sin(TIME * 0.3 + VERTEX.x * 0.0004);
	// Their tops are farther away than the camera draws when it looks up, so their depth is squeezed
	// into the little there is between the last rig and the sky.
	way = VERTEX - CAMERA_POSITION_WORLD;
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	POSITION.z = POSITION.w * 0.000002 * (1.0 - length(seen) / 15000.0);
}

void fragment() {
	vec3 color = COLOR.rgb;
	float much = COLOR.a * 9.0;
	float foam = step(5.0, much);
	float shade = 0.0;
	if (foam < 0.5) {
		// Over the lip it runs back in long tongues, and under it hangs down in short ones.
		float off = UV2.y - 9.0;
		float tongues = noise(vec2(UV2.x * 7.0, off * 0.35 - TIME * 0.06)) * 0.7 + noise(vec2(UV2.x * 19.0, off * 0.8 - TIME * 0.1)) * 0.3;
		float reach = off > 0.0 ? 0.35 + 4.6 * tongues * tongues * tongues * 2.2 : 0.1 + 1.0 * tongues * tongues;
		foam = step(abs(off), reach * much);
		shade = step(0.55, noise(vec2(UV2.x * 11.0 + 5.0, off * 1.3 - TIME * 0.06)));
		// Veins of foam are drawn up the hollow.
		if (off < -1.0) {
			float drawn = noise(vec2(UV2.x * 3.1 + 0.4 * noise(vec2(UV2.x * 2.0, UV2.y)), UV2.y * 0.55 - TIME * 0.14));
			foam = (1.0 - smoothstep(0.014, 0.022, abs(drawn - 0.5))) * smoothstep(0.05, 0.2, UV.x) * (0.15 + 0.4 * clamp(light, 0.0, 1.0));
			shade = 1.0;
		}
	}
	vec3 white = mix(foam_dark, mix(foam_lit, foam_shade, shade), clamp(0.12 + 0.95 * light, 0.0, 1.0));
	color = mix(color, white, foam);
	// Their feet stand in the haze over the sea.
	color = mix(mist, color, smoothstep(-0.02, 0.11, UV.x));
	// In fog and other weather there is nothing to be seen of them, and no flat shape of them either.
	vec3 behind = mix(mix(top, horizon, pow(1.0 - clamp(normalize(way).y, 0.0, 1.0), 5.0)), mist, veil);
	color = mix(behind, color, there);
	ALBEDO = color * (1.0 + flash * mix(5.0, 1.6, there));
}
