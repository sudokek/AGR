shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, diffuse_lambert_wrap, shadows_disabled;
// A puff of smoke that always faces the camera. With steps at 0 it is a flat, ragged
// cloud. With more, the ray of each pixel is followed through a ball of smoke, which is
// thicker in one place than in another and shades itself.
// COLOR.a is how much of its life is left, and COLOR.r is another number for each puff.

uniform vec3 tint : source_color = vec3(0.2, 0.17, 0.2);
uniform float thick = 0.8;
uniform int steps = 0;
// m from the camera: gone at the first, all there at the second.
uniform vec2 near = vec2(1.5, 6.0);
uniform sampler3D noise : repeat_enable, filter_linear;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
// Towards the sun, which stands the same on every map.
const vec3 SUN = vec3(0.5065, 0.6157, -0.6036);

varying float size;
varying vec3 middle;

void vertex() {
	size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX) / (size * size);
	middle = MODEL_MATRIX[3].xyz;
}

float smoke_at(vec3 at, vec3 own, float gone) {
	float billow = texture(noise, at * 0.32 + own).r * 0.7 + texture(noise, at * 0.85 - own).r * 0.3;
	return clamp((billow - 0.12 - gone * 0.3) * 3.2 - smoothstep(0.3, 1.0, length(at)) * 1.9, 0.0, 1.0);
}

void fragment() {
	vec2 flat_at = (UV - 0.5) * vec2(2.0, -2.0);
	float off = dot(flat_at, flat_at);
	if (off > 1.0) {
		discard;
	}
	float left = COLOR.a;
	float gone = 1.0 - left;
	vec3 own = vec3(COLOR.r * 7.3, COLOR.r * 3.1 + TIME * 0.05, COLOR.r * 5.7);
	float bulge = sqrt(1.0 - off);
	float alpha;
	float shade = 1.0;
	vec3 face = vec3(flat_at, bulge);
	if (steps == 0) {
		alpha = min(smoke_at(vec3(flat_at, 0.0), own, gone) * thick, 1.0);
	} else {
		mat3 to_world = mat3(INV_VIEW_MATRIX);
		float stride = 2.0 * bulge / float(steps);
		float through = 1.0;
		float lit = 0.0;
		vec3 way = vec3(0.0);
		float z = bulge - stride * fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
		for (int i = 0; i < steps; i++) {
			vec3 at = to_world * vec3(flat_at, z);
			float here = smoke_at(at, own, gone);
			if (here > 0.01) {
				float shadow = smoke_at(at + SUN * 0.22, own, gone) + smoke_at(at + SUN * 0.5, own, gone);
				float stays = exp(-here * stride * 5.0 * thick);
				lit += through * (1.0 - stays) * exp(-shadow * 1.1);
				way += through * (1.0 - stays) * vec3(flat_at, z);
				through *= stays;
				if (through < 0.03) {
					break;
				}
			}
			z -= stride;
		}
		alpha = 1.0 - through;
		shade = 0.35 + 1.5 * lit / max(alpha, 0.01);
		face = way + vec3(0.0, 0.0, 0.15);
	}
	// It ends softly where something solid is in it.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	alpha *= clamp((VERTEX.z - behind.z / behind.w) / (size * 0.5), 0.0, 1.0);
	// And where the camera is.
	alpha *= smoothstep(near.x, near.y, -VERTEX.z);
	ALBEDO = tint * shade;
	NORMAL = normalize(face);
	ALPHA = alpha * smoothstep(0.0, 0.45, left);
}
