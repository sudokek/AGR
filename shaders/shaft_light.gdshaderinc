// Where the shafts of the weather "Shafts of sun" fall, see SunShafts. Used by scenery.gdshader only
// where `shafts` is above 0, and by what lies over the road there.
// How much of them there is, 0 to 1.
uniform float shafts = 0.0;
// The holes in the roof as they lie on the forest floor: how far inside (above 0.5) or outside of
// the nearest one each place is, out to SHAFT_EDGE metres. Green: how much the leaves over it let through.
uniform sampler2D holes : filter_linear, repeat_disable, hint_default_black;
// Where the corner of that picture is, and one through how wide it is both ways.
uniform vec4 holes_at;
// How far a shaft moves over by each metre of height, and how high the floor is that holes is for.
uniform vec3 shaft_way;
const float SHAFT_EDGE = 220.0;
const vec3 SHAFT_LIGHT = vec3(1.0, 0.86, 0.4);

// x: how far inside a shaft a place is (m), below 0 outside. y: how much light comes through there, as
// broad soft shadows of leaves lie in every pool, or it would be one even area.
vec2 look_up(vec3 place) {
	vec2 foot = place.xz - shaft_way.xy * (place.y - shaft_way.z);
	vec2 here = textureLod(holes, (foot - holes_at.xy) * holes_at.zw, 0.0).rg;
	return vec2((here.r - 0.5) * 2.0 * SHAFT_EDGE, mix(0.5, 1.15, smoothstep(0.25, 0.6, here.g)));
}

float in_shaft(vec3 place) {
	return look_up(place).x;
}

// The sun on a face that stands in a shaft. Leaves with the light behind them glow through.
vec3 from_shafts(vec3 place, vec3 facing, vec3 base) {
	vec2 here = look_up(place);
	float inside = here.x;
	float lit = smoothstep(-5.0, 9.0, inside) * here.y;
	float around = smoothstep(-130.0, 0.0, inside);
	vec3 sun = normalize(vec3(shaft_way.x, 1.0, shaft_way.y));
	float faces = dot(facing, sun);
	float leafy = clamp((base.g - max(base.r, base.b)) * 9.0, 0.0, 1.0);
	// Bark and earth turn golden in it, whatever color they are, and green a little.
	base = mix(base, dot(base, vec3(0.3, 0.5, 0.2)) * vec3(1.15, 1.0, 0.65), mix(0.6, 0.3, leafy));
	// What the bright pool throws back at all that stands round it.
	float back = around * around * (0.16 + 0.1 * max(-facing.y, 0.0));
	return (base * 2.5 / (1.0 + 1.6 * base) + 0.02) * SHAFT_LIGHT * (lit * (1.25 * max(faces, 0.0) + 0.7 * leafy * max(-faces, 0.0)) + back) * shafts;
}

// Under the roof all else is in deep shade: trunks are black against the haze.
vec3 in_shade(vec3 base) {
	return base * mix(1.0, 0.28, shafts);
}
