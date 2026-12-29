shader_type spatial;
render_mode cull_disabled, depth_draw_never, ambient_light_disabled, shadows_disabled;
// A pane of glass to look through: a road's floor windows (Track._build_glass) and the bow window
// of the cruise liner (LinerOutside). Its rims catch the light, and a slanting shine slides over it
// as the camera moves. UV is where on the floor (m): off to the side, and along.

// Where the windows start along the road, how long one pane is, how far out the middle panes go
// and how far the outer ones do (m). Without rims it is one large pane.
uniform float start = 0.0;
uniform float pane = 24.0;
uniform float middle = 9.0;
uniform float wide = 26.0;
uniform float rims = 1.0;
// How far apart the shines are (m), and how much there is of them.
uniform float apart = 26.0;
uniform float shine = 0.12;
uniform vec3 tint : source_color = vec3(0.55, 0.85, 0.9);
// Whether it mirrors the world on top of that, with reflections on.
uniform bool mirrors = false;
#include "res://shaders/gloss.gdshaderinc"
#include "res://shaders/screen_mirror.gdshaderinc"
varying vec3 gaze;

void vertex() {
	gaze = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

// A band from a to b, as soft as a pixel is wide.
float band(float at, float a, float b, float soft) {
	return smoothstep(a - soft, a + soft, at) * (1.0 - smoothstep(b - soft, b + soft, at));
}

void fragment() {
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float facing = abs(dot(up, normalize(gaze)));
	float along = mod(UV.y - start, pane);
	float off = abs(UV.x);
	float to_side = off < middle ? middle - off : min(off - middle, wide - off);
	float rim = min(to_side, min(along, pane - along));
	float soft = max(fwidth(UV.x), fwidth(UV.y)) * 0.7 + 0.03;
	float line = band(rim, 0.5, 0.72, min(soft, 0.6)) * 0.6 * rims / (1.0 + soft * 2.0);
	float glow = exp(-max(rim - 0.5, 0.0) * 0.8) * rims;
	// What it mirrors lies far off, so the shine keeps up with the camera for a part of the way.
	vec3 flat_gaze = gaze - up * dot(gaze, up);
	float slide = (UV.x + UV.y * 0.6) / apart - (flat_gaze.x + flat_gaze.z) * 0.35 / apart;
	float at = fract(slide);
	float blur = clamp(fwidth(slide), 0.004, 0.25);
	float shines = (band(at, 0.12, 0.34, blur) + band(at, 0.42, 0.49, blur) * 0.8) * shine;
	float mirror = 0.04 + 0.2 * pow(clamp(1.0 - facing, 0.0, 1.0), 5.0);
	vec3 look = tint * 0.35 * 0.09 + vec3(0.75, 0.88, 1.0) * mirror * 0.45 + vec3(0.92, 0.98, 1.0) * shines
			+ vec3(0.6, 1.0, 0.95) * (line * 0.85 + glow * 0.16);
	float solid = clamp(0.09 + mirror * 0.6 + shines + line * 0.85 + glow * 0.16, 0.02, 1.0);
	if (mirrors && gloss.w > 0.5) {
		vec4 seen = mirrored(VERTEX, reflect(-VIEW, NORMAL), PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		float much = seen.a * GLASS * (0.22 + 0.78 * pow(clamp(1.0 - facing, 0.0, 1.0), 2.0));
		look += seen.rgb * much;
		solid = clamp(solid + much * 0.5, 0.02, 1.0);
	}
	ALBEDO = vec3(0.0);
	EMISSION = look / solid;
	ALPHA = solid;
	ROUGHNESS = 0.2;
	SPECULAR = 0.0;
}

void light() {
	// Only lamps close by leave a spot on it, such as a ship's engines.
	if (!LIGHT_IS_DIRECTIONAL) {
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 160.0) * ATTENUATION * LIGHT_COLOR * 0.6;
	}
}
