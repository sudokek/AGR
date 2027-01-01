shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled, depth_draw_never;
// Surf that bursts over the rim of the giant breakwater, see SeaWall. It is thrown and falls as fast
// as real spray, and seems slow as it is so large. It lets light through at its edges, and thins out to
// mist in the wind. CUSTOM0: where its burst is, and when in its round that starts. UV: how high this
// blob is thrown, and how fast it goes along the wall. UV2: how long it waits, and how fast the wind
// takes it over the rim.
uniform vec3 sun = vec3(0.0, 0.5, 0.8);
uniform vec3 mist : source_color = vec3(0.7, 0.92, 0.88);
uniform vec3 lit : source_color = vec3(1.0, 0.995, 0.97);
uniform vec3 shade : source_color = vec3(0.74, 0.86, 0.94);
uniform float there = 1.0;
uniform float again = 34.0;
varying flat vec3 facing;
varying vec3 around;
varying vec3 world;
varying float thick;
varying float top;

void vertex() {
	float time = fract(TIME / again + CUSTOM0.w) * again - UV2.x;
	// What goes higher is longer on its way.
	float flies = 2.0 * sqrt(2.0 * UV.x / 9.8);
	float along = clamp(time / flies, 0.0, 1.25);
	float since = max(time, 0.0);
	// It opens up as it flies, and is long where it is fast.
	float size = smoothstep(0.0, 0.1, along) * (0.75 + 0.05 * since);
	float fast = abs(1.0 - 2.0 * along);
	thick = (1.0 - smoothstep(7.0, 21.0, time)) * step(0.001, there) * there;
	// The wind has more of a hold on it the thinner it is.
	float high = UV.x * 4.0 * along * (1.0 - along);
	vec3 middle = CUSTOM0.xyz + vec3(UV.y * since, high, UV2.y * since * (1.0 + 0.06 * since));
	// What comes down in front of the wall is a veil, and ends well above the sea.
	thick *= 1.0 - smoothstep(-40.0, 230.0, -high);
	around = normalize(mat3(MODEL_MATRIX) * VERTEX);
	top = smoothstep(-100.0, 560.0, high + VERTEX.y);
	VERTEX = middle + VERTEX * vec3(1.0 - 0.2 * fast, 1.0 + 1.1 * fast, 1.0 - 0.2 * fast) * size * step(0.002, thick);
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = max(POSITION.z, POSITION.w * 0.00001);
}

void fragment() {
	vec3 to_eye = CAMERA_POSITION_WORLD - world;
	// Light and shade are those of the whole burst more than of each blob, or they would look like stones.
	float light = top * 0.62 + 0.38 * smoothstep(-0.5, 0.7, dot(normalize(mix(facing, around, 0.5)), sun));
	ALBEDO = mix(mist, mix(shade, lit, light), exp(-length(to_eye.xz) / 30000.0));
	// The thinner it is the softer its edges are.
	ALPHA = 0.9 * thick * pow(smoothstep(0.0, 1.0, dot(normalize(around), normalize(to_eye))), 2.4 - 1.4 * thick);
}
