shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// The energy bar: what is left, what the boost is burning up, and what a hit took, with the flame of
// the boost beside it. It leans to the right, and its own rectangle is larger than the bar by `room` on each side for the fire.

uniform vec2 area = vec2(560.0, 132.0);
uniform vec2 room = vec2(60.0, 50.0);
uniform float lean = 0.27;
// Shares of the whole bar: what is left, where the boost began that is burning it, and how far what
// was just lost to a hit goes.
uniform float left = 1.0;
uniform float burnt = 1.0;
uniform float hurt = 1.0;
uniform vec3 body : source_color = vec3(0.25, 0.75, 1.0);
uniform vec3 flame : source_color = vec3(0.3, 0.75, 1.0);
// The flame beside it: 0 is out, as boost is still closed, and 1 burns. How much it flares up as it
// catches fire, and how much it flickers without doing so.
uniform float lit = 1.0;
uniform float flares = 0.0;
uniform float flickers = 0.0;
// Where the light is that runs along the bar as boost opens, and how strong it is.
uniform float sweep = 0.0;
uniform float sweeps = 0.0;
// How hard the boost burns, and how much of its embers still glow.
uniform float fire = 0.0;
uniform float embers = 0.0;
uniform float wound = 0.0;
uniform vec4 back : source_color = vec4(0.0, 0.0, 0.0, 0.55);
uniform vec4 rim : source_color = vec4(0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 inside of from..to, with an edge one pixel soft.
float within(float at, float from, float to) {
	return clamp(at - from + 0.5, 0.0, 1.0) * clamp(to - at + 0.5, 0.0, 1.0);
}

void over(inout vec4 under, vec3 color, float alpha) {
	under = vec4(color * alpha, alpha) + under * (1.0 - alpha);
}

// How far inside of a flame this is (pixels). It stands on `at` = 0 and is `high` up to its tip, which sways.
float inside(vec2 at, float high, float sways) {
	float up = -at.y / high;
	float there = clamp(up, 0.0, 1.0);
	float wide = high * 0.95 * pow(there, 0.45) * pow(1.0 - there, 0.85);
	float off = abs(at.x - sways * there * there) - wide * 0.72;
	return min(-off * 0.8, min(up, 1.0 - up) * high);
}

// The same for one with a second, smaller tongue beside it.
float fire_at(vec2 at, float high, float sways) {
	return max(inside(at + vec2(2.0, 0.0), high, sways), inside(at - vec2(high * 0.17, 0.0), high * 0.68, sways * 0.6 + high * 0.14));
}

void fragment() {
	vec2 bar = area - room * 2.0;
	vec2 at = UV * area - room;
	// Along the bar, which leans.
	float u = at.x + (at.y - bar.y * 0.5) * lean;
	float end = left * bar.x;
	float burns_to = max(burnt * bar.x, end);
	float hurt_to = max(hurt * bar.x, end);
	float high = within(at.y, 0.0, bar.y);
	float in_bar = high * within(u, 0.0, bar.x);

	vec4 picture = vec4(0.0);
	// The edge takes on the color of the fire too.
	vec3 edge = mix(rim.rgb * rim.a, mix(flame, vec3(1.0), 0.25), fire);
	over(picture, edge, within(at.y, -3.0, bar.y + 3.0) * within(u, -3.0, bar.x + 3.0) * (1.0 - in_bar) * max(max(rim.a, 0.45), fire));
	over(picture, back.rgb, in_bar * back.a);
	// Ten plates with a narrow gap between them, lighter on their upper half.
	float plate = u / bar.x * 10.0;
	float gap = clamp(abs(fract(plate + 0.5) - 0.5) * bar.x / 10.0 - 0.3, 0.0, 1.0);
	float facet = mix(0.86, 1.1, step(at.y, bar.y * 0.42));

	float lick = noise(vec2(u * 0.055 + TIME * 7.0, at.y * 0.09 + TIME * 2.0));
	lick = lick * 0.65 + 0.35 * noise(vec2(u * 0.14 + TIME * 13.0, at.y * 0.2 - TIME * 3.0));

	// What the boost has burnt so far: fire close to the end, embers behind it.
	float behind = max(u - end, 0.0);
	float hot = exp(-behind / 46.0) * fire;
	float glows = clamp(hot * 1.25 + (0.18 + 0.5 * lick * lick) * embers, 0.0, 1.0);
	over(picture, mix(flame, vec3(1.0), clamp(hot * 1.3 * lick, 0.0, 0.85)) * (0.45 + 0.55 * lick + 0.4 * hot), in_bar * within(u, end, burns_to) * glows * mix(0.55, 1.0, gap));
	over(picture, mix(vec3(1.0, 0.14, 0.08), vec3(1.0), smoothstep(0.8, 0.95, wound)), in_bar * within(u, end, hurt_to) * wound * mix(0.55, 1.0, gap));

	// What is left.
	vec3 color = body * facet;
	float heat = fire * exp(-max(end - u, 0.0) / 42.0);
	color = mix(color, mix(flame, vec3(1.0), 0.35 + 0.4 * lick), heat);
	float shine = sweeps * exp(-pow((u - sweep * bar.x) / 34.0, 2.0));
	color = mix(color, vec3(1.0), shine * 0.85);
	over(picture, color, in_bar * within(u, 0.0, end) * mix(0.3, 1.0, gap));

	// The flame of the boost, left of the bar. It is livelier and a bit larger while the ship boosts.
	vec2 foot = at - vec2(-29.0, bar.y + 3.0);
	float flicker = noise(vec2(TIME * 9.0, 3.0));
	float jitter = flickers * step(0.45, noise(vec2(TIME * 24.0, 8.0)));
	float tall_flame = mix(38.0 + 7.0 * jitter, 42.0 + 6.0 * flicker, lit) + 16.0 * flares + fire * (3.0 + 11.0 * noise(vec2(TIME * 19.0, 31.0)));
	float sways = (noise(vec2(TIME * 5.0, 17.0)) - 0.5) * 16.0 * max(lit, flickers) + 3.0 + fire * (noise(vec2(TIME * 16.0, 47.0)) - 0.5) * 20.0;
	float deep = fire_at(foot, tall_flame, sways - 3.0);
	float core = inside(foot + vec2(-1.0, 3.0), tall_flame * (0.5 + 0.16 * fire * noise(vec2(TIME * 23.0, 61.0))), sways * 0.5);
	vec3 ash = vec3(0.42, 0.44, 0.48) + 0.24 * jitter;
	over(picture, vec3(0.02, 0.02, 0.04), clamp(fire_at(foot - vec2(0.0, 3.0), tall_flame + 8.0, sways - 3.0) + 0.5, 0.0, 1.0) * 0.75);
	over(picture, mix(ash, mix(flame, vec3(1.0), 0.15 + 0.6 * flares), lit), clamp(deep + 0.5, 0.0, 1.0));
	over(picture, mix(ash * 0.62, mix(flame, vec3(1.0), 0.8), lit), clamp(core + 0.5, 0.0, 1.0));

	// Light only from here on. Tongues of fire over the end, blown back over what has burnt.
	vec3 light = vec3(0.0);
	float up = -at.y;
	float from_end = at.x + (bar.y * 0.5 - max(at.y, 0.0)) * -lean - end;
	float tall = (14.0 + 52.0 * lick) * smoothstep(-20.0, 4.0, from_end) * exp(-max(from_end, 0.0) / 52.0);
	float tongue = smoothstep(tall, tall * 0.25, up) * step(0.0, up) * smoothstep(0.0, 6.0, tall);
	light += mix(flame, vec3(1.0), 0.4 * lick) * tongue * fire * 0.9;
	// The end itself, white hot, and the glow round it.
	light += mix(flame, vec3(1.0), 0.75) * in_bar * exp(-abs(u - end) / 3.5) * fire;
	vec2 away = vec2(u - end, (at.y - bar.y * 0.5) * 0.8);
	light += flame * exp(-length(away) / 30.0) * fire * 0.7;
	light += flame * exp(-pow(length((foot + vec2(0.0, tall_flame * 0.4)) * vec2(1.0, 0.75)) / 22.0, 2.0)) * (1.0 - clamp(deep + 1.0, 0.0, 1.0)) * (1.0 - in_bar) * lit * (0.45 + 0.15 * flicker + 0.8 * flares);
	// The whole bar glows for a moment as boost opens.
	float beyond = length(max(max(vec2(-u, -at.y), vec2(u - bar.x, at.y - bar.y)), 0.0));
	light += mix(body, vec3(1.0), 0.3) * exp(-beyond / 9.0) * (1.0 - in_bar) * sweeps * 0.7;
	light += rim.rgb * rim.a * exp(-beyond / 7.0) * (1.0 - in_bar) * 0.6;
	// It fades out before the edge of this rectangle.
	vec2 inner = min(UV, 1.0 - UV) * area;
	light *= smoothstep(0.0, 24.0, min(inner.x, inner.y));
	COLOR = vec4(picture.rgb + light, picture.a);
}
