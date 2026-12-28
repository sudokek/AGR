shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Space outside the cruise liner (LinerOutside): stars, and a planet with a ring. All of it goes
// round, as the ship turns.

uniform float radius = 800.0;
uniform float turning = 0.08;
// How far along the ship the planet is.
uniform float planet_z = 0.0;
varying vec3 gaze;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gaze = world - CAMERA_POSITION_WORLD;
	// As far away as can be drawn, behind everything.
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
	POSITION.z = POSITION.w * 0.000001;
}

void fragment() {
	float a = TIME * turning;
	mat2 turned = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec3 far_away = normalize(gaze);
	far_away.xy = turned * far_away.xy;
	float cloud = sin(far_away.x * 3.1 + 1.0) * sin(far_away.y * 4.3) * sin(far_away.z * 3.7 + 2.0);
	vec3 look = vec3(0.004, 0.006, 0.015);
	look += mix(vec3(0.07, 0.02, 0.13), vec3(0.01, 0.06, 0.12), clamp(cloud * 2.0 + 0.5, 0.0, 1.0)) * smoothstep(-0.35, 0.6, cloud);
	for (int i = 0; i < 2; i++) {
		vec3 on = far_away * (i == 0 ? 170.0 : 330.0);
		vec3 cell = floor(on);
		float bright = hash(cell.xy + cell.z * 17.3);
		look += vec3(0.85, 0.92, 1.0) * step(0.92, bright) * smoothstep(0.34, 0.12, length(fract(on) - 0.5)) * (0.5 + 1.2 * hash(cell.yz + cell.x * 7.1));
	}
	if (gaze.z > 1.0) {
		vec2 at = CAMERA_POSITION_WORLD.xy + gaze.xy * (planet_z - CAMERA_POSITION_WORLD.z) / gaze.z;
		vec2 off = (turned * (at - vec2(0.0, radius)) - vec2(0.0, -590.0)) / 312.0;
		float far = length(off);
		// Its ring lies askew: behind it above, before it below.
		vec2 flat_off = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * off;
		float ring = length(flat_off * vec2(1.0, 4.2));
		float on_ring = step(1.35, ring) * step(ring, 1.95);
		vec3 band = vec3(0.95, 0.8, 0.6) * (0.35 + 0.3 * step(0.5, fract(ring * 7.0)));
		look = mix(look, band, on_ring * 0.85);
		if (far < 1.0) {
			float lit = clamp(dot(vec3(off, sqrt(1.0 - far * far)), normalize(vec3(-0.6, 0.5, 0.55))), 0.0, 1.0);
			float stripe = sin(flat_off.y * 9.0 + sin(flat_off.x * 3.0) * 0.5);
			vec3 ground = mix(vec3(0.85, 0.42, 0.28), vec3(0.98, 0.76, 0.5), step(0.1, stripe));
			look = mix(ground * (0.04 + lit), band, step(flat_off.y, 0.0) * on_ring);
		}
	}
	ALBEDO = look;
}
