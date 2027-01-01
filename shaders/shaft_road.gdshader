shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The pools of light where a shaft of sun falls on a road or its walls, laid over them: see SunShafts.
// Bare ground that is the road is pitch dark under the roof of leaves, so it gets some light of its
// own, and pale moss along both edges.
#include "res://shaders/shaft_light.gdshaderinc"
// Whether the road is bare ground (ground_road.gdshader). UV and UV2 are as there, and it has the
// same gaps.
uniform bool bare = false;
// Whether it is asphalt, which knows where it is under a roof.
uniform bool asphalt = false;
varying vec3 world;
varying vec3 facing;
varying float open_sky;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
	open_sky = asphalt ? COLOR.a : 1.0;
}

void fragment() {
	vec2 here = look_up(world);
	float inside = here.x;
	float lit = smoothstep(-7.0, 9.0, inside) * here.y * open_sky;
	if (lit <= 0.0 && !bare) {
		discard;
	}
	if (bare && abs(UV.x) < 31.0) {
		float ragged = noise(vec2(UV.x * 0.16, UV.y * 0.035)) * 0.6 + noise(vec2(UV.x * 0.6, UV.y * 0.12)) * 0.3 + noise(vec2(UV.x * 1.7, UV.y * 0.6)) * 0.1;
		if (ragged > UV2.x * 1.5 + smoothstep(8.0, 30.0, abs(UV.x)) * 0.3 * smoothstep(0.02, 0.2, UV2.x) - 0.22) {
			discard;
		}
	}
	float faces = max(dot(normalize(facing), normalize(vec3(shaft_way.x, 1.0, shaft_way.y))), 0.0);
	ALBEDO = vec3(1.0, 0.69, 0.18) * lit * (0.25 + 0.75 * faces) * mix(0.042, 0.074, smoothstep(0.0, 110.0, inside)) * shafts;
	if (bare) {
		float patches = noise(vec2(UV.x * 0.4, UV.y * 0.06));
		float moss = smoothstep(26.5, 29.0, abs(UV.x)) * (1.0 - smoothstep(30.0, 32.5, abs(UV.x))) * smoothstep(0.3, 0.6, patches) * smoothstep(0.3, 0.8, UV2.x);
		moss *= mix(0.3, 1.0, smoothstep(0.35, 0.6, noise(vec2(UV.x * 1.3, UV.y * 0.3))));
		vec3 ground = COLOR.rgb * (1.0 - smoothstep(40.0, 70.0, abs(UV.x)));
		// Broad patches, longer along the road than across it, so they stay calm at race speed.
		ground *= mix(0.45, 1.5, smoothstep(0.3, 0.72, noise(vec2(UV.x * 0.055, UV.y * 0.02) + 7.0)));
		ALBEDO = (ground * vec3(0.32, 0.46, 0.4) + from_shafts(world, normalize(facing), COLOR.rgb) + vec3(0.3, 0.5, 0.12) * 0.34 * moss) * shafts;
	}
}
