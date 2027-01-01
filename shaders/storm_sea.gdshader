shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// What the sea of Thunderhead mirrors, laid over it (scenery.gdshader): the sky of the last light, the
// storm cloud and the path of the sun. Upside down over the sea it is the only place where the cloud
// is seen. Each facet of the waves mirrors a place of its own.
#include "res://shaders/storm_cloud.gdshaderinc"
uniform sampler2D cloud : filter_linear_mipmap, repeat_disable;
// Of the picture: how many degrees it is wide, and how steep the way up is at its top. And which way
// its middle lies.
uniform float wide = 150.0;
uniform float steep = 1.25;
uniform float middle = 270.0;
uniform float there = 1.0;
uniform float wet = 1.0;
uniform vec3 sun = vec3(0.0, 0.15, 1.0);
// The sea itself, where it is looked into, and the haze over it: how much of it each metre adds.
uniform vec3 deep : source_color = vec3(0.045, 0.16, 0.27);
uniform vec3 mist : source_color = vec3(0.4, 0.6, 0.65);
uniform float haze = 0.00028;
uniform vec3 sun_color : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 top : source_color = vec3(0.06, 0.09, 0.25);
uniform vec3 horizon : source_color = vec3(0.56, 0.82, 0.85);
varying vec3 world;
varying float sea;

// As in scenery.gdshader, or it would lie over the waves or under them.
float swell(vec2 place) {
	float high = sin(place.x * 0.021 + TIME * 1.1) + sin(place.y * 0.027 - TIME * 0.9 + place.x * 0.008);
	return high * (2.0 + 2.5 * wet);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV.x > 0.6) {
		VERTEX.y += UV.y * swell(world.xz);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sea = UV.x > 0.6 && UV.x < 0.9 ? 1.0 : 0.0;
	// A little toward the eye.
	VERTEX += (CAMERA_POSITION_WORLD - world) * 0.0006;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	if (sea < 0.99) {
		discard;
	}
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 facet = normalize(cross(dFdx(world), dFdy(world)));
	facet *= sign(facet.y);
	vec3 up = normalize(vec3(facet.x * 0.08, 1.0, facet.z * 0.08));
	vec3 back = reflect(look, up);
	back.y = abs(back.y);
	float high = back.y / length(back.xz);
	vec3 color = mix(horizon, top, 1.0 - pow(1.0 - clamp(back.y, 0.0, 1.0), 4.0));
	// The cloud.
	float round_it = mod(degrees(atan(back.x, -back.z)) - middle + 180.0, 360.0) - 180.0;
	vec2 at = vec2(round_it / wide + 0.5, 1.0 - high / steep);
	vec4 part = textureLod(cloud, at, 1.0);
	if (at.y > 0.0 && abs(at.x - 0.5) < 0.5) {
		// Upside down over the sea all of it is there. From above, the high parts of it would only be pale
		// shreds in the water.
		float whole = mix(1.0 - 0.9 * smoothstep(0.25, 0.6, high), 1.0, smoothstep(0.2, -0.4, INV_VIEW_MATRIX[1].y));
		color = mix(color, cloud_color(part.rgb, high, back), part.a * smoothstep(0.0, 0.16, high) * whole);
	}
	// The path of the sun.
	float off = dot(normalize(back.xz), vec2(-sun.z, sun.x) / length(sun.xz));
	float path = exp(-off * off * 60.0) * step(0.0, dot(back.xz, sun.xz)) * exp(-pow((high - 0.15) / 0.4, 2.0));
	color = mix(color, sun_color, path * 0.85);
	// The flatter one looks at water, the more it mirrors.
	color = mix(deep, color, mix(0.72, 1.0, pow(1.0 - clamp(-look.y, 0.0, 1.0), 1.6)));
	ALBEDO = mix(mist, color, exp(-length(world - CAMERA_POSITION_WORLD) * haze));
	// A little of the foam on the sea still shows.
	ALPHA = 0.9 * there;
}
