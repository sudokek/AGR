shader_type spatial;
// Every ship is painted with this one, so that there is only one kind of
// material to prepare. Three of the picture's colors can be swapped for others.

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D glow : source_color, hint_default_black, filter_linear_mipmap;
uniform vec3 main_from : source_color = vec3(0.0);
uniform vec3 main_to : source_color = vec3(0.0);
uniform vec3 accent_from : source_color = vec3(0.0);
uniform vec3 accent_to : source_color = vec3(0.0);
uniform vec3 glass_from : source_color = vec3(0.0);
uniform vec3 glass_to : source_color = vec3(0.0);
// What the three become on each part, if the parts differ. Every part lies four pictures further
// down than the one before, see ShipRows.
uniform bool by_row = false;
uniform vec3 main_rows[9] : source_color;
uniform vec3 accent_rows[9] : source_color;
uniform vec3 glass_rows[9] : source_color;
// Off for our own models, whose picture already has the right colors.
uniform bool swap = false;
// The hover gear under a bought ship isn't in its picture. Its places lie two pictures further
// to the right, and stand for these eight tones and how brightly each of them shines.
uniform vec3 tones[8] : source_color;
uniform float tones_shine[8];
uniform float roughness = 0.6;
uniform float metallic = 0.0;
// Another finish than that, for the places with a color: how rough and how metallic. Our own
// models have one for each part, whose rows lie under each other in the picture.
uniform bool finished = false;
uniform vec2 finishes[9];
// The logos on it, each laid onto the ship from outside. Three rows each turn a place on the ship
// into one on the logo: to its right, down and out of the ship. ShipLogos says all of this.
uniform int logos = 0;
uniform vec4 logo_x[16];
uniform vec4 logo_y[16];
uniform vec4 logo_z[16];
uniform int logo_layers[16];
// Which parts each of them goes on, one bit for each row, so that none spills onto its neighbours.
uniform int logo_parts[16];
// What stands out of the ship or into it by less than this is covered on its sides too, so that a
// logo over a small vent stays in one piece.
const float SMALL = 0.08;
uniform sampler2DArray logo_art : filter_linear_mipmap_anisotropic, repeat_disable;
// Where this piece belongs on the whole ship, for a part in the garage and a piece of a wreck.
instance uniform vec4 piece_x = vec4(1.0, 0.0, 0.0, 0.0);
instance uniform vec4 piece_y = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec4 piece_z = vec4(0.0, 0.0, 1.0, 0.0);
// How hard the engines work: 0 is letting go, 1 full throttle and 2 a boost.
instance uniform float heat = 1.0;
// How much faster than sound it is, 0 to 1: what meets the air first glows from it.
instance uniform float rush = 0.0;

#include "res://shaders/bounced.gdshaderinc"
#include "res://shaders/gloss.gdshaderinc"
varying vec3 ahead;
varying vec3 world;
varying vec3 world_normal;
varying vec3 on_ship;
varying vec3 on_ship_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	on_ship = vec3(dot(piece_x, vec4(VERTEX, 1.0)), dot(piece_y, vec4(VERTEX, 1.0)), dot(piece_z, vec4(VERTEX, 1.0)));
	on_ship_normal = vec3(dot(piece_x.xyz, NORMAL), dot(piece_y.xyz, NORMAL), dot(piece_z.xyz, NORMAL));
	ahead = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
}

// Darker shades of the same color change along with it.
vec3 swapped(vec3 color, vec3 from, vec3 to) {
	float amount = dot(color, from) / max(dot(from, from), 0.00001);
	float off = length(color - from * amount) / (length(color) + 0.001);
	return mix(color, to * amount, 1.0 - smoothstep(0.05, 0.16, off));
}

vec3 painted(vec3 color, int row) {
	if (!swap) {
		return color;
	}
	if (row >= 0) {
		return max(swapped(color, main_from, main_rows[row]) + swapped(color, accent_from, accent_rows[row]) + swapped(color, glass_from, glass_rows[row]) - color * 2.0, vec3(0.0));
	}
	return max(swapped(color, main_from, main_to) + swapped(color, accent_from, accent_to) + swapped(color, glass_from, glass_to) - color * 2.0, vec3(0.0));
}

// How much of the glass of a cockpit a spot is, 0 to 1. Our own models have it as the fifth of
// their tones, and in a bought one's picture its color tells it.
float glassy(vec2 at, vec3 color) {
	if (!swap || at.x > 1.5) {
		return float(int(at.x * 8.0) - (swap ? 16 : 0) == 4);
	}
	float amount = dot(color, glass_from) / max(dot(glass_from, glass_from), 0.00001);
	// Black goes with every color, so it has to be about as bright too.
	return (1.0 - smoothstep(0.05, 0.12, length(color - glass_from * amount) / (length(color) + 0.001))) * smoothstep(0.25, 0.4, amount);
}

// What a cockpit mirrors besides the sky: the lamps on both walls and the frames over the road,
// as if the road went straight on. to: where the glass looks, x right, y up and z ahead. They are
// 20 and 220 metres apart as on the road. The faster the ship, the more they run together.
float lamps(vec3 from, vec3 to) {
	float reach = 34.0 / max(abs(to.x), 0.05);
	float high = to.y * reach + 1.0;
	float post = abs(fract((from.z + to.z * reach) / 20.0) - 0.5) * 2.0;
	float wall = smoothstep(1.5, 4.0, high) * (1.0 - smoothstep(9.5, 13.0, high)) * mix(smoothstep(0.45, 0.8, post), 0.35, rush * 0.8);
	reach = 16.0 / max(to.y, 0.05);
	float frame = abs(fract((from.z + to.z * reach) / 220.0) - 0.5) * 220.0;
	float over = step(abs(to.x) * reach, 38.0) * (1.0 - smoothstep(1.5, 9.0, frame));
	return wall + over;
}

// The logos on a spot, one over the other, with how much of them shows. Their pictures have their
// colors times that, as it was drawn.
vec4 logo_on(vec3 at, vec3 normal, int part) {
	vec3 to_right = dFdx(at);
	vec3 to_below = dFdy(at);
	vec4 seen = vec4(0.0);
	for (int i = 0; i < logos; i++) {
		vec3 spot = vec3(dot(logo_x[i], vec4(at, 1.0)), dot(logo_y[i], vec4(at, 1.0)), dot(logo_z[i], vec4(at, 1.0)));
		if (abs(spot.x) >= 0.5 || abs(spot.y) >= 0.5 || abs(spot.z) >= 1.0 || (logo_parts[i] >> part & 1) == 0) {
			continue;
		}
		float long = length(logo_z[i].xyz);
		float faces = dot(normal, logo_z[i].xyz) / long;
		if (faces > 0.2 || faces > -0.35 && abs(spot.z) < SMALL * long) {
			vec4 art = textureGrad(logo_art, vec3(spot.xy + 0.5, float(logo_layers[i])), vec2(dot(logo_x[i].xyz, to_right), dot(logo_y[i].xyz, to_right)), vec2(dot(logo_x[i].xyz, to_below), dot(logo_y[i].xyz, to_below)));
			if (art.a > 0.002) {
				vec3 color = art.rgb / art.a;
				color = mix(color / 12.92, pow((color + 0.055) / 1.055, vec3(2.4)), step(0.04045, color));
				seen = vec4(color * art.a + seen.rgb * (1.0 - art.a), art.a + seen.a * (1.0 - art.a));
			}
		}
	}
	return seen;
}

void fragment() {
	int row = by_row ? clamp(int(floor(UV.y / 4.0)), 0, 8) : -1;
	vec2 on_picture = vec2(UV.x, UV.y - 4.0 * float(max(row, 0)));
	vec3 own = texture(paint, on_picture).rgb;
	ALBEDO = painted(own, row);
	vec3 shine = painted(texture(glow, on_picture).rgb, row);
	// The sixth of our own models' eight tones is the inside of the engines. In a bought
	// model's picture nothing tells that from what else glows.
	bool hot = swap || UV.x > 0.625 && UV.x < 0.75;
	if (swap && UV.x > 1.5) {
		int tone = clamp(int(UV.x * 8.0) - 16, 0, 7);
		ALBEDO = tones[tone];
		shine = tones[tone] * tones_shine[tone];
		hot = tone == 5;
	}
	if (hot) {
		float most = max(shine.r, max(shine.g, shine.b));
		shine = mix(shine, vec3(most), 0.22 * heat) * (0.35 + 0.9 * heat);
	}
	vec4 logo = logos > 0 ? logo_on(on_ship, normalize(on_ship_normal), swap ? max(row, 0) : clamp(int(UV.y * 9.0), 0, 8)) : vec4(0.0);
	ALBEDO = ALBEDO * (1.0 - logo.a) + logo.rgb;
	shine *= 1.0 - logo.a;
	// Where the hull faces the way it flies, and thinner along its rims.
	float front = pow(clamp(dot(normalize(NORMAL), ahead), 0.0, 1.0), 2.0);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	shine += vec3(1.0, 0.42, 0.14) * rush * (front * 1.6 + rim * (0.35 + 0.65 * front));
	EMISSION = shine + ALBEDO * bounced_on_ship(world, normalize(world_normal));
	ROUGHNESS = roughness;
	METALLIC = metallic;
	if (finished) {
		int tone = int(UV.x * 8.0) - (swap ? 16 : 0);
		if (tone < 0 || tone < 4 && tone != 2 || tone == 7) {
			vec2 finish = finishes[swap ? (row >= 0 ? row : 4) : clamp(int(UV.y * 9.0), 0, 8)];
			ROUGHNESS = finish.x;
			METALLIC = finish.y;
		}
	}
	// The glass of the cockpit mirrors what is ahead of it: the sky and whatever is on the screen
	// come from the engine, the lamps passing over it from here, as they are mostly out of sight.
	float glass = gloss.w > 0.0 ? glassy(UV, own) * COCKPITS * (1.0 - logo.a) : 0.0;
	if (glass > 0.0) {
		vec3 forward = normalize((MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
		vec3 right = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
		vec3 up = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		vec3 place = world - MODEL_MATRIX[3].xyz;
		// Its flat panes would each mirror one single spot, so they count as slightly round.
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(right, 0.0)).xyz * clamp(dot(place, right) * 0.5, -0.4, 0.4));
		vec3 to = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		vec3 seen = vec3(dot(to, right), dot(to, up), dot(to, forward));
		// Stretched along the ship, so that a frame over the road runs across the glass from front to back.
		float along = dot(world, forward) + dot(place, forward) * 14.0;
		ROUGHNESS = mix(ROUGHNESS, 0.06, glass);
		METALLIC = mix(metallic, 1.0, glass);
		EMISSION = EMISSION * (1.0 - 0.8 * glass) + bounced(world, vec3(to.x, 0.0, to.z)) * (0.4 + 2.6 * (gloss.w > 1.5 ? 0.0 : lamps(vec3(0.0, 0.0, along), seen))) * mix(vec3(1.0), ALBEDO, 0.4) * glass;
		// A mirror takes its color from the glass, a little lighter so that it isn't swallowed.
		ALBEDO = mix(ALBEDO, mix(ALBEDO, vec3(1.0), 0.25), glass);
	}
}
