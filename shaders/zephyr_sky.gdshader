shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The ringed planet over its airless moon, see ZephyrSky. All of it goes by the way a pixel looks, so
// it is as far away as the sky itself. The moon flies close under the planet's rings: they pass over
// whoever looks, and their outermost threads go right round the sky.
// Everything is measured in radii of the planet.
uniform vec3 way_there = vec3(0.8, 0.4, 0.4);
// How far off its middle is, and its rings' axis.
uniform float off = 1.74;
uniform vec3 axis = vec3(0.0, 1.0, 0.0);
// Where the sun is seen, and where the planet is lit from. That is further round, as its day side
// would be too thin to see.
uniform vec3 sun = vec3(0.9, 0.5, 0.1);
uniform vec3 lit_from = vec3(0.9, 0.5, -0.4);
// Half of how wide the sun is (degrees).
uniform float sun_wide = 1.0;
uniform float there = 1.0;
// How far away it is drawn (m), just in front of the stars.
uniform float away = 7500.0;
uniform vec3 blue : source_color = vec3(0.29, 0.525, 0.847);
uniform vec3 deep : source_color = vec3(0.16, 0.32, 0.62);
uniform vec3 cream : source_color = vec3(0.941, 0.863, 0.769);
uniform vec3 night : source_color = vec3(0.022, 0.05, 0.115);
uniform vec3 air : source_color = vec3(0.45, 0.7, 1.0);
// The rings as a strip from the inside out, and from where to where it goes.
uniform sampler2D rings : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 reach = vec2(1.2, 3.2);
// What they turn to away from the sun.
uniform vec3 cold : source_color = vec3(0.3, 0.42, 0.66);
varying vec3 way;

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX * away, 1.0);
	// A camera that sees less far, as for a screen beside the road, still shows it.
	POSITION.z = max(POSITION.z, POSITION.w * 0.00000005);
}

void fragment() {
	vec3 to = normalize(way);
	float ahead = dot(to, way_there);
	float from_middle = acos(clamp(ahead, -1.0, 1.0));
	float fine = fwidth(from_middle);
	float half_wide = asin(1.0 / off);
	vec3 color = vec3(0.0);
	float cover = 0.0;

	// Its air, as a thin line of light along the edge, brightest beside the sun.
	vec3 round_it = normalize(to - way_there * ahead + vec3(0.00001));
	vec3 to_sun = normalize(sun - way_there * dot(sun, way_there));
	float beside = dot(round_it, to_sun);
	float thin = exp(-max(from_middle - half_wide, 0.0) * 90.0);
	color = air;
	cover = thin * mix(0.05, 0.95, smoothstep(-0.2, 1.0, beside));

	// The planet.
	float b = ahead * off;
	float hit = b - sqrt(max(b * b - off * off + 1.0, 0.0));
	float ball = smoothstep(half_wide + fine, half_wide - fine, from_middle);
	vec3 face = normalize(to * hit - way_there * off);
	float belt = dot(face, axis);
	// Belts of cloud, each in one tone.
	float belts = belt * 15.0 + 0.5 * sin(belt * 19.0) + 20.3;
	float light = dot(face, lit_from);
	float seam = fwidth(belts);
	float step_wide = fwidth(light);
	if (ball > 0.0) {
		float which = floor(belts);
		float tone = mix(fract(sin(which * 12.99) * 437.5), fract(sin((which + 1.0) * 12.99) * 437.5), smoothstep(1.0 - seam, 1.0, fract(belts)));
		vec3 day = tone < 0.5 ? mix(deep, blue, tone * 2.0) : mix(blue, cream, (tone - 0.5) * 1.1);
		float bright = 0.0;
		bright = mix(bright, 0.28, smoothstep(-step_wide, step_wide, light));
		bright = mix(bright, 0.62, smoothstep(-step_wide, step_wide, light - 0.1));
		bright = mix(bright, 1.15, smoothstep(-step_wide, step_wide, light - 0.22));
		// The rings light up its night a little, so that the belts can be made out there too.
		vec3 shade = night * mix(0.65, 1.7, tone) + day * bright;
		// Its air lights up along the edge from inside too.
		shade = mix(shade, air * 1.2, exp(-(half_wide - from_middle) * 60.0) * mix(0.12, 0.9, smoothstep(-0.2, 1.0, beside)));
		color = mix(color, shade, ball);
		cover = mix(cover, 1.0, ball);
	}

	// The rings: where this way crosses their plane.
	float slope = dot(to, axis);
	float far_off = dot(way_there, axis) * off / slope;
	vec3 at = to * far_off - way_there * off;
	float from_it = length(at);
	float soft = fwidth(from_it);
	float toward = max(dot(to, sun), 0.0);
	if (far_off > 0.0 && from_it > reach.x && from_it < reach.y) {
		float strip = float(textureSize(rings, 0).x) / (reach.y - reach.x);
		vec4 band = textureLod(rings, vec2((from_it - reach.x) / (reach.y - reach.x), 0.5), log2(max(soft * strip, 1.0)));
		// The planet's shadow lies across them.
		float past = dot(at, lit_from);
		float shadow = past < 0.0 ? smoothstep(1.02, 0.97, length(at - lit_from * past)) : 0.0;
		// Toward the sun they glow, as ice dust does, and away from it they are cold and dim.
		float glow = pow(toward, 2.5);
		vec3 dust = band.rgb * mix(cold * 0.75, vec3(1.22), glow) * mix(1.0, 0.1, shadow);
		// What is behind the planet is hidden.
		float covers = band.a * (far_off < hit ? 1.0 : 1.0 - ball);
		float both = covers + cover * (1.0 - covers);
		color = mix(color, dust, covers / max(both, 0.0001));
		cover = both;
	}

	// The sun: small and hard, as there is no air to blur it.
	float from_sun = degrees(acos(clamp(toward, -1.0, 1.0)));
	float disc = smoothstep(sun_wide + 0.15, sun_wide - 0.15, from_sun) * (1.0 - ball);
	color = mix(color, vec3(4.0), disc);
	cover = mix(cover, 1.0, disc);
	ALBEDO = color;
	ALPHA = cover * there;
}
