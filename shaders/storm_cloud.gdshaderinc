// The colors of the storm cloud of the weather "Thunderhead", for the cloud itself and for its
// picture in the sea. What each face gets of the light was worked out beforehand, see
// tools/storm_cloud.gd: how much of the last sun (r), how open it lies (g) and how far it faces
// up (b).
uniform vec3 sunlit_low : source_color = vec3(1.0, 0.5, 0.3);
uniform vec3 sunlit_high : source_color = vec3(1.0, 0.82, 0.55);
uniform vec3 shade_low : source_color = vec3(0.12, 0.12, 0.27);
uniform vec3 shade_high : source_color = vec3(0.33, 0.34, 0.6);
uniform vec3 inside : source_color = vec3(0.85, 0.8, 1.0);
// Lightning in it: how bright, and the way to where it is.
uniform float flash = 0.0;
uniform vec3 spot = vec3(-1.0, 0.3, 0.0);

// `high`: how steep the way up to it is.
vec3 cloud_color(vec3 part, float high, vec3 way) {
	float up = smoothstep(0.12, 0.95, high);
	vec3 shade = mix(shade_low, shade_high, clamp(part.b * 0.55 + up * 0.35, 0.0, 1.0)) * mix(0.55, 1.0, part.g);
	// The sun is so low that it no longer reaches the foot of it.
	float sunlit = smoothstep(0.02, 0.8, part.r) * mix(0.4, 1.0, smoothstep(0.14, 0.45, high));
	vec3 color = mix(shade, mix(sunlit_low, sunlit_high, up), sunlit);
	// From inside it shines out most between the heaps, where it is darkest otherwise.
	float near = exp(-dot(way - spot, way - spot) * 9.0) + 0.12 * exp(-dot(way - spot, way - spot) * 1.6);
	return color + inside * flash * near * mix(2.2, 0.9, part.g);
}
