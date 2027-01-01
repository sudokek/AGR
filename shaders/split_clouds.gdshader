shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The clouds that boil up where the two halves of the sky meet, and the stars over the ice, see
// SplitSky. The east burns on them from one side, the west shines cold on the other.
#include "res://shaders/split_sky.gdshaderinc"
uniform float there = 1.0;
uniform float veil = 0.0;
uniform vec3 mist : source_color = vec3(0.2, 0.2, 0.3);
// How far away they are (m): in front of what hangs in the sky, behind all but the farthest land.
const float AWAY = 5500.0;
// Where the middle of the moon is, as far off as the mesh has it.
uniform vec3 moon = vec3(0.0, 1.0, 0.0);
varying vec3 way;
varying vec3 facing;

void vertex() {
	way = VERTEX;
	facing = NORMAL;
	vec3 spot = mat3(VIEW_MATRIX) * VERTEX * AWAY;
	if (UV.x > 0.6 && UV.x < 0.9) {
		// The wide view of a race would pull the moon out into an egg, so it is laid flat onto the
		// picture, the same side always to the front and its top up.
		vec3 right = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
		vec3 up = normalize(cross(right, moon));
		vec3 off = VERTEX - moon;
		vec3 at = mat3(VIEW_MATRIX) * moon;
		vec3 top = mat3(VIEW_MATRIX) * up;
		vec2 rise = normalize(at.xy * top.z - top.xy * at.z);
		spot = at;
		spot.xy += rise * dot(off, up) + vec2(rise.y, -rise.x) * dot(off, right);
		spot.z -= dot(off, normalize(moon)) * 0.05;
		spot *= AWAY;
	}
	POSITION = PROJECTION_MATRIX * vec4(spot, 1.0);
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	vec3 color;
	if (UV.x > 0.9) {
		// A star.
		color = COLOR.rgb;
	} else if (UV.x > 0.6) {
		// The moon of ice, lit from the side of the seam.
		float lit = dot(normalize(facing), normalize(vec3(0.9, 0.35, -0.3)));
		float seas = sin(facing.x * 3.1 + 0.6) * sin(facing.y * 3.3 + facing.z * 2.0);
		color = mix(vec3(0.006, 0.040, 0.17), vec3(0.12, 0.48, 0.78), smoothstep(-0.1, 0.25, lit));
		color = mix(color, vec3(0.55, 0.88, 1.0), smoothstep(0.25, 0.6, lit)) * mix(1.0, 0.72, smoothstep(0.1, 0.3, seas));
	} else if (UV.x > 0.3) {
		// Smoke over the fire: dark, and its underside takes some of the glow.
		float under = -normalize(facing).y;
		color = mix(vec3(0.040, 0.004, 0.010), vec3(0.20, 0.012, 0.010), smoothstep(-0.1, 0.6, under));
		color = mix(color, vec3(0.56, 0.050, 0.012), smoothstep(0.6, 1.0, under)) * (0.85 + 0.3 * COLOR.r);
		color = mix(split_low(90.0), color, smoothstep(-1.0, 9.0, high));
	} else {
		// Lit as one big thing: what matters most is which side of it a lump is on, then how a face
		// of it lies.
		vec3 n = normalize(facing);
		float side = COLOR.g * 2.0 - 1.0;
		float lit = side * 0.85 + n.x * 0.55;
		float shade = 0.8 + 0.4 * COLOR.r;
		color = mix(vec3(0.020, 0.010, 0.036), vec3(0.060, 0.030, 0.100), clamp(0.5 + 0.7 * n.y, 0.0, 1.0)) * shade;
		float hot = clamp(lit - 0.12 * n.y, 0.0, 1.4);
		float cold = clamp(-lit + 0.12 * n.y, 0.0, 1.4);
		color = mix(color, vec3(0.50, 0.035, 0.014) * shade, smoothstep(0.1, 0.55, hot));
		color = mix(color, vec3(1.0, 0.20, 0.035) * shade, smoothstep(0.55, 1.0, hot));
		color = mix(color, vec3(1.0, 0.50, 0.16), smoothstep(1.0, 1.4, hot) * 0.8);
		color = mix(color, vec3(0.020, 0.115, 0.34) * shade, smoothstep(0.1, 0.55, cold));
		color = mix(color, vec3(0.09, 0.47, 0.80) * shade, smoothstep(0.55, 1.0, cold));
		color = mix(color, vec3(0.50, 0.88, 1.0), smoothstep(1.0, 1.4, cold) * 0.8);
		color = mix(split_foot(off_seam(to, high), high), color, smoothstep(0.0, 14.0, high));
	}
	ALBEDO = mix(mist, color, there * (1.0 - veil));
}
