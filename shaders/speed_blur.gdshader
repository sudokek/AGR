shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// At high speed whatever stands close beside the road smears past, as it does for an eye or a
// film. How far each thing smears goes by how near it is, so the far end of the road, the sky and
// the middle of the picture stay sharp. The road and the ships never smear at all.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
// How far the camera flies while one picture is taken (m), in the directions of the world.
uniform vec3 flies = vec3(0.0);
// 0 is off, 1 all of it.
uniform float strength = 0.0;
// The longest a smear gets, 2 being the whole width or height of the picture.
uniform float longest = 0.2;
// From how far out of the middle it begins and is all there: 1 is the edge of the picture.
uniform vec2 edge = vec2(0.45, 1.1);
// The road under the ship: a point on it, its way up and its way across, and half its width (m).
uniform vec3 road_at = vec3(0.0);
uniform vec3 road_up = vec3(0.0, 1.0, 0.0);
uniform vec3 road_side = vec3(1.0, 0.0, 0.0);
uniform float road_half = 31.0;
// The ships nearby, and how much room each gets (m).
uniform vec3 ships[6];
uniform int ship_count = 0;
uniform float ship_room = 5.5;

// The most looks a pixel takes along its smear, and how many pixels apart they are before that.
uniform int looks = 40;
uniform float apart = 4.0;

varying flat vec3 way;
varying flat vec2 aim;
varying flat vec3 at_seen;
varying flat vec3 up_seen;
varying flat vec3 side_seen;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
	way = (VIEW_MATRIX * vec4(flies, 0.0)).xyz;
	// Looking back it is the same smear the other way round.
	way *= way.z > 0.0 ? -1.0 : 1.0;
	aim = way.xy * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
	at_seen = (VIEW_MATRIX * vec4(road_at, 1.0)).xyz;
	up_seen = (VIEW_MATRIX * vec4(road_up, 0.0)).xyz;
	side_seen = (VIEW_MATRIX * vec4(road_side, 0.0)).xyz;
}

float metres(vec2 at, mat4 inv_projection) {
	float raw = texture(depths, at * 0.5 + 0.5).r;
	return -inv_projection[3][2] / max(inv_projection[2][3] * raw + inv_projection[3][3], 0.00001);
}

// Whether what is seen there is the road or a ship.
bool stays(vec2 at, float away, mat4 inv_projection, mat4 inv_view) {
	vec3 seen = vec3(at * vec2(inv_projection[0][0], inv_projection[1][1]) * away, -away);
	vec3 off = seen - at_seen;
	if (abs(dot(off, up_seen)) < 0.5 + away * 0.025 && abs(dot(off, side_seen)) < road_half) {
		return true;
	}
	if (ship_count > 0 && away < 90.0) {
		vec3 there = (inv_view * vec4(seen, 1.0)).xyz;
		for (int i = 0; i < ship_count; i++) {
			vec3 off_ship = there - ships[i];
			if (dot(off_ship, off_ship) < ship_room * ship_room) {
				return true;
			}
		}
	}
	return false;
}

void fragment() {
	vec2 at = SCREEN_UV * 2.0 - 1.0;
	float share = smoothstep(edge.x, edge.y, length(at)) * strength;
	float ahead = -way.z;
	// Outwards from the point it all comes from, whatever is there.
	vec2 pull = at * ahead - aim;
	float reach = length(pull);
	if (share < 0.01 || ahead < 0.1 || reach < 0.001) {
		discard;
	}
	vec2 along = pull / reach;
	float most = longest * share;
	float away = metres(at, INV_PROJECTION_MATRIX);
	if (stays(at, away, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX)) {
		discard;
	}
	float own = min(reach / (away + ahead) * share, most);
	// Something near may smear over what is far behind it.
	float nearest = away;
	for (int i = -1; i <= 1; i += 2) {
		nearest = min(nearest, metres(clamp(at + along * most * 0.45 * float(i), -1.0, 1.0), INV_PROJECTION_MATRIX));
		nearest = min(nearest, metres(clamp(at + along * most * 0.2 * float(i), -1.0, 1.0), INV_PROJECTION_MATRIX));
	}
	float widest = min(reach / (nearest + ahead) * share, most);
	if (widest * VIEWPORT_SIZE.y < 3.0) {
		discard;
	}
	// Each pixel looks at slightly other places, so that few looks give a smooth smear.
	vec3 mixed = fract(vec3(FRAGCOORD.xyx) * 0.1031 + fract(TIME) * 0.37);
	mixed += dot(mixed, mixed.yzx + 33.33);
	float grain = mix(0.2, 0.8, fract((mixed.x + mixed.y) * mixed.z));
	int steps = clamp(int(length(along * VIEWPORT_SIZE) * 0.5 * widest / apart), 4, looks);
	float soft = widest * 0.5 / float(steps) + 0.002;
	vec3 sum = texture(screen, SCREEN_UV).rgb * 0.6;
	float weight = 0.6;
	for (int i = 0; i < steps; i++) {
		float off = ((float(i) + grain) / float(steps) - 0.5) * widest;
		vec2 there = at + along * off;
		if (max(abs(there.x), abs(there.y)) > 1.0) {
			continue;
		}
		float far = metres(there, INV_PROJECTION_MATRIX);
		// What is nearer has to smear this far itself. What is behind shows if this here does.
		float gets = far < away - 0.5 ? min(reach / (far + ahead) * share, most) : own;
		// It thins out towards both ends of the smear.
		float counts = 1.0 - smoothstep(gets * 0.3, gets * 0.5 + soft, abs(off));
		if (counts <= 0.0 || stays(there, far, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX)) {
			continue;
		}
		sum += texture(screen, there * 0.5 + 0.5).rgb * counts;
		weight += counts;
	}
	ALBEDO = sum / weight;
}
