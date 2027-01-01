shader_type spatial;
render_mode skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled, specular_disabled, diffuse_lambert_wrap, shadows_disabled;
// Steam or dust at the start of a race, see RaceStart. Every puff goes its own way from its
// ship, which is worked out from the seconds since GO! alone. It stays where it was let off.
// UV2: which one it is, as a share, and a number of its own. INSTANCE_CUSTOM.w: the ship's.

uniform float now = -3.0;
uniform vec3 tint : source_color = vec3(0.95);
uniform float strength = 0.35;
// Seconds from GO! between which they are let off, and how long each lasts.
uniform vec2 born = vec2(-3.0, 0.1);
uniform float lives = 2.0;
// How fast they come out (m/s), and how soon the air stops them. 0 is no air.
uniform float speed = 9.0;
uniform float drag = 2.5;
// m across, young and old.
uniform vec2 size = vec2(0.4, 3.0);
// Out of the engines, or else out of both sides.
uniform bool to_back = false;
// How far the engines blow them back at GO! (m), and when the last are gone.
uniform float blast = 14.0;
uniform float gone = 3.0;
// They are on a ship that is under way, and stream off it from the front to the back.
uniform bool carried = false;
uniform sampler3D noise : repeat_enable, filter_linear;
uniform sampler2D depth : hint_depth_texture, filter_nearest;

varying float shows;
varying float own;
varying float wide;

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

void vertex() {
	own = UV2.y * 57.0 + INSTANCE_CUSTOM.w * 31.0;
	float a = hash(own);
	float b = hash(own + 3.1);
	float c = hash(own + 7.7);
	float age = now - mix(born.x, born.y, UV2.x) - (a - 0.5) * 0.15;
	bool jet = drag == 0.0 && !carried;
	if (jet) {
		// Always as many in each jet, one after the other, until it is shut.
		age = fract(UV2.x * 7.0 + a + now / lives) * lives;
		age = now - age < born.x || now - age > born.y ? -1.0 : age;
	}
	float share = age / lives;
	float since = max(now, 0.0);
	float went = drag > 0.0 ? (1.0 - exp(-age * drag)) / drag : age;
	float way = speed * went * mix(0.55, 1.15, b);
	float side = UV2.y > 0.5 ? 1.0 : -1.0;
	wide = mix(size.x, size.y, pow(clamp(share, 0.0, 1.0), 0.6)) * mix(0.75, 1.2, c);
	vec3 at;
	if (to_back) {
		at = vec3((a - 0.5) * (2.2 + way * 0.55), 0.3 + way * 0.1 * c, 3.4 + way);
	} else {
		// Two vents on each side, one behind the other.
		float vent = c > 0.5 ? 1.5 : -0.9;
		at = vec3(side * (1.3 + way), 0.45 + way * 0.07 * b, vent + (a - 0.5) * way * 0.8);
	}
	if (carried) {
		// The faster it gets the quicker they are left behind, so the trail is as long.
		way = age * age * 26.0 + age * 9.0;
		at = to_back ? vec3((a - 0.5) * (2.4 + way * 0.16), 0.25 + way * 0.05 * c, 3.6 + way) : vec3(side * (1.2 + (0.5 + 0.8 * b) * min(age * 5.0, 1.5)), 0.7 + way * 0.05 * (b - 0.2), (c > 0.5 ? 1.5 : -0.9) + way);
	}
	// Torn away behind the ship as its engines come on.
	float torn = blast * (1.0 - exp(-since * 2.4)) * mix(0.4, 1.2, a);
	at.z += torn;
	at.x *= 1.0 + 0.02 * torn;
	at.y += torn * 0.06 * b;
	// It lies on the road and doesn't go through it.
	at.y = max(at.y, wide * 0.3);
	shows = step(0.0, age) * step(share, 1.0) * smoothstep(0.0, 0.08, share) * pow(clamp(1.0 - share, 0.0, 1.0), 0.8) * (1.0 - smoothstep(gone * 0.25, gone, since));
	if (shows < 0.004) {
		wide = 0.0;
	}
	vec4 middle = MODELVIEW_MATRIX * vec4(at, 1.0);
	// Never right in front of the eye.
	shows *= smoothstep(2.5, 7.0, -middle.z);
	middle.xy += VERTEX.xy * wide * 0.5;
	VERTEX = middle.xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0) + vec3(0.0, 0.0, 0.6));
	POSITION = PROJECTION_MATRIX * middle;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float off = length(p);
	if (off > 1.0 || shows < 0.004) {
		discard;
	}
	vec3 seen = vec3(p * 0.5, now * 0.06) + vec3(own * 0.37, own * 0.73, own * 0.19);
	float billow = texture(noise, seen * 0.6).r * 0.65 + texture(noise, seen * 1.5 + 0.4).r * 0.35;
	float thick = clamp((billow - 0.14) * 3.0 - smoothstep(0.2, 1.0, off) * 1.8, 0.0, 1.0);
	if (drag == 0.0 && !carried) {
		// Without air it doesn't billow: many thin wisps make one smooth jet.
		thick = pow(1.0 - off, 2.0) * 0.6;
		billow = 0.6;
	}
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / max(wide * 0.35, 0.05), 0.0, 1.0);
	// Darker below, so that it has some body.
	ALBEDO = tint * mix(0.78, 1.0, clamp(0.5 - p.y * 0.5 + (billow - 0.5) * 0.6, 0.0, 1.0));
	ALPHA = min(thick * 1.3, 1.0) * strength * shows * soft;
}
