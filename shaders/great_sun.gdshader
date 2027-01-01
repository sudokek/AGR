shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// A hot evening sky with a giant sun that goes down in it, see GreatSun. All of it goes by the way
// a pixel looks, so it is as far away as the sky itself. Everything is in flat rings round the sun,
// from gold to wine red, and the lowest part of the sun lies in level slabs that sink slowly.
uniform vec3 sun = vec3(0.1, 0.35, 0.9);
// Half of how wide the sun is, and how high its melting part reaches (degrees).
uniform float radius = 31.0;
uniform float melts = 28.0;
uniform float there = 1.0;
// How much of the sky is gone in the fog, when there is a bank of it on the road.
uniform float veil = 0.0;
// The plain sky, as the engine paints it, for when it has to go.
uniform vec3 top : source_color = vec3(0.3, 0.06, 0.14);
uniform vec3 horizon : source_color = vec3(1.0, 0.8, 0.35);
uniform vec3 land : source_color = vec3(1.0, 0.6, 0.3);
uniform float curve = 0.15;
// The haze over the land, and what the sun adds to it on its side: both as the engine has them, so
// that the land runs into the sky.
uniform vec3 mist : source_color = vec3(0.75, 0.28, 0.2);
uniform vec3 glare = vec3(0.5, 0.25, 0.1);
uniform vec3 light = vec3(0.1, 0.35, 0.9);
// The sun from its middle out, and the slabs at its foot.
uniform vec3 core : source_color = vec3(1.0, 0.9, 0.6);
uniform vec3 pale : source_color = vec3(1.0, 0.83, 0.45);
uniform vec3 body : source_color = vec3(1.0, 0.75, 0.33);
uniform vec3 rim : source_color = vec3(1.0, 0.66, 0.22);
uniform vec3 foot : source_color = vec3(1.0, 0.61, 0.18);
uniform vec3 halo : source_color = vec3(1.0, 0.6, 0.22);
// The sky from the sun outward.
// e8702c, c8432a, 94262e, 64162f, 420d22, 280819
const vec3 RINGS[6] = {vec3(0.807, 0.162, 0.025), vec3(0.578, 0.056, 0.023), vec3(0.296, 0.019, 0.027), vec3(0.127, 0.008, 0.028), vec3(0.054, 0.004, 0.016), vec3(0.021, 0.002, 0.010)};
varying vec3 way;

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.00000005;
}

// The color of the sky so many steps out from the sun.
vec3 heaven(float out_at) {
	float at = clamp(out_at, 0.0, 4.999);
	int which = int(at);
	return mix(RINGS[which], RINGS[which + 1], fract(at));
}

void fragment() {
	vec3 to = normalize(way);
	float high = degrees(asin(clamp(to.y, -1.0, 1.0)));
	vec3 plain = mix(horizon, top, 1.0 - pow(1.0 - clamp(high / 90.0, 0.0, 1.0), 1.0 / curve));
	float near = dot(to, sun);
	float away = degrees(acos(clamp(near, -1.0, 1.0)));

	// The sky is darker high up than beside the sun. Two flat rings of light lie close round it,
	// and fade toward its foot, so that the sky shows darker between the slabs there.
	float high_up = max(high, 0.0);
	vec3 color = heaven((away - radius + high_up * high_up * 0.9 / (high_up + 45.0)) / 23.0);
	float line = fwidth(away);
	float rises = smoothstep(0.0, melts, high);
	color = mix(color, RINGS[0], 0.4 * rises * smoothstep(radius * 1.55 + line, radius * 1.55 - line, away));
	color = mix(color, halo, 0.55 * rises * smoothstep(radius * 1.2 + line, radius * 1.2 - line, away));

	// The sun, laid out flat across the way to it. 1 is its rim.
	vec3 side = normalize(cross(sun, vec3(0.0, 1.0, 0.0)));
	vec2 at = vec2(dot(to, side), dot(to, cross(side, sun))) / max(near, 0.05) / tan(radians(radius));
	float stands = degrees(asin(sun.y));
	float soft = fwidth(at.x) + fwidth(at.y);
	float out_at = length(at);
	// Its rings lie higher than its middle, so it is deeper gold at its foot.
	float from_core = length(at - vec2(0.0, 0.3));
	vec3 shade = mix(core, pale, smoothstep(0.34 - soft, 0.34 + soft, from_core));
	shade = mix(shade, body, smoothstep(0.6 - soft, 0.6 + soft, from_core));
	shade = mix(shade, rim, smoothstep(0.84 - soft, 0.84 + soft, from_core));
	// Deeper toward its foot, or it is one blank spot from a turn that it stands close beside.
	shade = mix(shade, foot, 0.5 * smoothstep(0.35, -0.75, at.y));
	float inside = smoothstep(1.0 + soft, 1.0 - soft, out_at);
	if (high < melts) {
		// Thinner slabs the lower they are, with more and more sky between them.
		float up = sqrt(max(high, 0.0) / melts);
		float slab = up * 5.0 + TIME * 0.05;
		float which = floor(slab);
		float part = slab - which;
		float middle = (which + 0.7 - TIME * 0.05) / 5.0;
		middle = (middle * middle * melts - stands) / radius;
		float loose = 1.0 - up;
		float half_wide = sqrt(max(1.0 - middle * middle, 0.0)) * (1.0 + 0.16 * loose + 0.05 * loose * sin(which * 2.4 + TIME * 0.35));
		float reach = abs(at.x + 0.07 * loose * sin(which * 1.7 + TIME * 0.27));
		float gap = 0.66 * sqrt(loose);
		float fine = fwidth(slab) * 0.8;
		float lies = smoothstep(gap - fine, gap + fine, part) * smoothstep(1.0 + fine * 0.2, 1.0 - fine, part + 0.02);
		// Its ends are cut off at a slant.
		float edge = half_wide - 0.05 * loose * (1.0 - part);
		lies *= smoothstep(edge + soft, edge - soft, reach);
		inside = mix(lies, inside, smoothstep(0.96, 1.0, up));
		shade = mix(shade, foot, loose);
	}
	color = mix(color, shade, inside);

	// Low down it all stands in the haze over the land.
	vec3 air = mist + glare * pow(max(dot(to, light), 0.0), 8.0);
	color = mix(air, color, smoothstep(-0.5, 9.0, high));
	color = to.y < 0.0 ? mix(land, air, there) : mix(plain, color, there);
	ALBEDO = mix(color, mist, veil);
}
