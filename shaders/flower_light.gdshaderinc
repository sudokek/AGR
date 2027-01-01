// The light of the giant night flower on what stands in its forest: the weather "Still night", see
// NightFlower. Used by scenery.gdshader, and only where `flowered` is above 0.
// How much of it there is, 0 to 1, and where it comes from.
uniform float flowered = 0.0;
uniform vec3 flower = vec3(0.0, 2200.0, -4600.0);

// The small lights of the forest are calmer, so that the flower is the one pink and bright thing:
// what was pink is a deep blue, what was lime is deep teal, and far off all of it is dimmer.
vec3 calmer(vec3 base, float away) {
	float much = max(base.r, max(base.g, base.b));
	float pinkish = step(base.g * 1.6, base.r) * step(base.g * 1.6, base.b);
	float limes = step(base.b * 1.4, base.g);
	vec3 calm = mix(base, vec3(0.04, 0.085, 0.45) * much, pinkish);
	calm = mix(calm, vec3(0.015, 0.2, 0.3) * much, limes);
	return mix(base, calm * mix(0.72, 0.3, smoothstep(150.0, 1400.0, away)), flowered);
}

// Pink on the sides that look at it, all over the forest, so that it is felt where it isn't seen.
// In two steps, as flat as the facets are.
vec3 from_flower(vec3 place, vec3 facing, vec3 base) {
	vec3 to = flower - place;
	float away = length(to);
	float side = dot(facing, to / away);
	float lit = 0.35 * smoothstep(0.1, 0.25, side) + 0.65 * smoothstep(0.45, 0.65, side);
	return vec3(0.92, 0.12, 0.72) * lit * (0.045 + 1.5 * base) * mix(0.5, 1.0, smoothstep(9000.0, 2500.0, away)) * flowered;
}
