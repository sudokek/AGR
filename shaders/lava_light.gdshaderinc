// The light of a lake of lava on what stands in it: the weather "Lava lake", see LavaLake. Used by
// scenery.gdshader, and only where `lava` is above 0.
// How much of it there is, 0 to 1, and how high the lake stands (m).
uniform float lava = 0.0;
uniform float lake = 0.0;

// How much of any warm light gets that high up: rock goes from glowing feet to black tops.
float by_height(float high) {
	float up = max(high - lake, 0.0);
	return mix(1.0, exp(-up / 42.0) + 0.24 * exp(-up / 240.0), lava);
}

// It comes from below: faces that look down or to the side get it. Those that look up have a little
// of the cold light of the night.
vec3 from_lava(vec3 place, vec3 facing, vec3 base) {
	float much = by_height(place.y) * 1.25;
	// Not the same from all sides, or the faces of a rock could not be told apart.
	float side = (0.5 - 0.5 * facing.y) * (0.72 + 0.38 * dot(facing.xz, vec2(0.6, 0.8)));
	vec3 night = vec3(0.16, 0.24, 0.6) * max(facing.y, 0.0) * (0.02 + base);
	return (vec3(1.0, 0.18, 0.03) * much * side * (0.1 + 2.6 * base) + night) * lava;
}
