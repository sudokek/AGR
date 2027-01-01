shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, skip_vertex_transform;
// The storm cloud on the horizon, see StormCloud. It stays round the camera, behind all that stands
// on the land and the sea.
#include "res://shaders/storm_cloud.gdshaderinc"
uniform float there = 1.0;
uniform vec3 mist : source_color = vec3(0.4, 0.6, 0.65);
// The sky behind it, as ProceduralSkyMaterial paints it.
uniform vec3 top : source_color = vec3(0.06, 0.09, 0.25);
uniform vec3 horizon : source_color = vec3(0.56, 0.82, 0.85);
uniform float curve = 0.16;
varying vec3 way;
// As in the included file, and how little of the sky shows through (a).
varying flat vec4 part;

void vertex() {
	way = mat3(MODEL_MATRIX) * VERTEX;
	part = COLOR;
	// Half as far and half as large looks the same and ends before the end of what the camera sees.
	VERTEX = mat3(VIEW_MATRIX) * (way * 0.5);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	// And still it lies behind everything else.
	POSITION.z *= 0.004;
}

void fragment() {
	vec3 to = normalize(way);
	float high = to.y / length(to.xz);
	vec3 color = cloud_color(part.rgb, high, to);
	vec3 sky = mix(horizon, top, 1.0 - pow(acos(clamp(to.y, 0.0, 1.0)) / (PI * 0.5), 1.0 / curve));
	color = mix(mist, color, smoothstep(-0.04, 0.22, high) * 0.94 + 0.06 * smoothstep(0.22, 0.7, high));
	// A fog bank lies over the sky as well (SkyBodies.GONE), and the cloud goes into it bit by bit.
	sky = mix(sky, mist, (1.0 - there) * 0.45);
	color = mix(sky, color, part.a * there);
	ALBEDO = color;
}
