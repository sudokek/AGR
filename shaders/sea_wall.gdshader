shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// The giant breakwater, see SeaWall. It is seen from far off, so the haze only takes its foot.
// UV.x: how much of the sun gets to a face, and 2 for what glows. UV.y: how far along the wall it is
// (m), and 0 for what is no part of the wall itself.
uniform vec3 sun = vec3(0.0, 0.5, 0.8);
uniform vec3 mist : source_color = vec3(0.7, 0.92, 0.88);
uniform vec3 lit : source_color = vec3(0.985, 0.95, 0.88);
uniform vec3 shade : source_color = vec3(0.4, 0.55, 0.82);
// How high the sea lies, and how much of it all is to be seen: a fog bank hides it.
uniform float sea = -105.0;
uniform float there = 1.0;
varying vec3 facing;
varying vec3 world;

void vertex() {
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// What is farther than the camera draws still stands at the back of all.
	POSITION.z = max(POSITION.z, POSITION.w * 0.00001);
}

// The joints between the courses it is built of (x), and a row of openings far up (y). Both are small
// enough to tell how large it is, and go where they are too small to be seen.
vec2 marks(vec2 at) {
	float course = at.y / 72.0;
	float wide = fwidth(course);
	float joint = (1.0 - smoothstep(0.02, 0.02 + wide, abs(fract(course) - 0.5))) * (1.0 - smoothstep(0.1, 0.35, wide));
	vec2 cell = vec2(at.x / 44.0, (at.y - 905.0) / 60.0);
	vec2 soft = fwidth(cell);
	vec2 off = abs(fract(cell) - 0.5);
	float opening = (1.0 - smoothstep(0.16, 0.16 + soft.x, off.x)) * (1.0 - smoothstep(0.3, 0.3 + soft.y, off.y));
	return vec2(joint, opening * step(0.0, cell.y) * step(cell.y, 1.0) * (1.0 - smoothstep(0.35, 0.8, soft.x)));
}

void fragment() {
	// It comes and goes grain by grain, or its outline would stay in the sky of other weather.
	if (there < 0.5 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > there * 2.0) {
		discard;
	}
	float light = clamp(dot(normalize(facing), sun) * 1.2 + 0.05, 0.0, 1.0) * min(UV.x, 1.0);
	vec3 color = COLOR.rgb * mix(shade, lit, light);
	color = mix(color, COLOR.rgb * 1.6, step(1.5, UV.x));
	vec2 mark = UV.y > 0.0 ? marks(vec2(UV.y, world.y - sea)) : vec2(0.0);
	color *= 1.0 - 0.11 * mark.x;
	color = mix(color, shade * vec3(0.5, 0.52, 0.56), mark.y * 0.8);
	// The sea throws its green on the lower part.
	color *= mix(vec3(0.66, 0.88, 0.86), vec3(1.0), smoothstep(0.0, 700.0, world.y - sea));
	float away = distance(world.xz, CAMERA_POSITION_WORLD.xz);
	float air = 1.0 - exp(-away / 30000.0);
	float foot = (1.0 - exp(-away * 0.0006)) * exp(-max(world.y - sea, 0.0) / 190.0);
	ALBEDO = mix(mist, color, (1.0 - air) * (1.0 - foot) * there);
}
