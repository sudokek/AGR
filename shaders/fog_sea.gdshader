shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// The top of the sea of fog, see FogSea. What lies under it vanishes the deeper it is, so trees and
// ruins stand out of it softly. UV.x is how much it billows there.
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
// Direction to the moon.
uniform vec3 sun = vec3(0.4, 0.5, 0.75);
uniform vec3 lit : source_color = vec3(0.6, 0.71, 0.9);
uniform vec3 dark : source_color = vec3(0.13, 0.19, 0.34);
// What the fog shines like towards the moon.
uniform vec3 sheen : source_color = vec3(0.85, 0.92, 1.0);
// How much of what is behind a metre of it is gone.
uniform float thick = 0.042;
varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How far it billows up at a place: round lumps with creases between them, that roll on slowly.
float billow(vec2 at) {
	float lumps = 1.0 - abs(noise(at / 210.0 + TIME * vec2(0.03, 0.018)) * 2.0 - 1.0);
	return (lumps - 0.6) * 9.0 + (noise(at / 90.0 - TIME * vec2(0.02, 0.035)) - 0.5) * 6.0;
}

void vertex() {
	VERTEX.y += billow(VERTEX.xz) * UV.x;
	world = VERTEX;
}

void fragment() {
	// Soft, unlike everything else here: with flat faces it would look like snow.
	float here = billow(world.xz);
	vec2 slope = vec2(here - billow(world.xz + vec2(25.0, 0.0)), here - billow(world.xz + vec2(0.0, 25.0))) / 25.0;
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float light = clamp(dot(normalize(vec3(slope.x * 3.0, 1.0, slope.y * 3.0)), normalize(sun)) * 0.95 + 0.12, 0.0, 1.0);
	// Patches where it is thinner, so that it is no even sheet.
	vec2 drawn = vec2(noise(world.xz / 260.0 + TIME * 0.015), noise(world.zx / 260.0 - TIME * 0.011)) * 1.6;
	float much = noise(world.xz / 420.0 + drawn) * 0.55 + noise(world.xz / 130.0 + drawn * 2.0 - TIME * 0.02) * 0.3 + noise(world.xz / 48.0 + drawn * 3.0) * 0.15;
	much = smoothstep(0.22, 0.78, much);
	light *= mix(0.2, 1.3, much);
	float towards = max(dot(normalize(way.xz), normalize(sun.xz)), 0.0);
	vec3 color = mix(dark, lit, light);
	color += sheen * pow(towards, 6.0) * 0.4 * light;
	ALBEDO = color;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	float deep = (-behind.z / max(behind.w, 0.000001) + VERTEX.z) * length(VERTEX) / max(-VERTEX.z, 0.1);
	float hides = 1.0 - exp(-max(deep, 0.0) * thick * mix(0.8, 1.3, much));
	// Of the land below nothing is seen, and right before the eye there is none.
	ALPHA = mix(hides, 1.0, smoothstep(8.0, 34.0, deep)) * smoothstep(8.0, 60.0, length(VERTEX));
}
