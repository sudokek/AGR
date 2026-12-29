// Colored light that comes back off the world, see scripts/bounced_light.gd. The first picture is
// what glows by itself, the second what the sun and the sky light up.
global uniform sampler2DArray bounce_map : filter_linear_mipmap, repeat_enable;
// Where its corner is, one through how wide it is, and how strong it is: 0 is off.
global uniform vec4 bounce_area;

// Inside a drum (the Liner, a ring world) the picture is of its floor laid out flat. How far the
// drum's middle line is from its floor (0: not in a drum), 1 if the lap goes round it, one through
// how far the picture goes along the drum, and how light the day is there.
global uniform vec4 bounce_drum;

// In a room (scripts/room_light.gd) x is less than 0: how far off things still color a face. The
// rest is the room's own color, which everything in the second picture has.
vec3 bounced_in_room(vec3 place, vec3 facing) {
	vec2 at = (place.xz - facing.xz * bounce_drum.x - bounce_area.xy) * bounce_area.z;
	vec2 edge = min(at, 1.0 - at);
	float here = smoothstep(0.0, 0.08, min(edge.x, edge.y));
	vec3 all = textureLod(bounce_map, vec3(at, 0.0), 1.0).rgb * 0.7 + textureLod(bounce_map, vec3(at, 0.0), 3.0).rgb;
	all += (textureLod(bounce_map, vec3(at, 1.0), 1.0).r * 0.7 + textureLod(bounce_map, vec3(at, 1.0), 3.0).r) * bounce_drum.yzw;
	// Most of it comes from the floor, so it is less the higher up a face is.
	float high = max(place.y, 0.0) / 7.0;
	all *= here * (0.65 - 0.35 * facing.y) / (1.0 + high * high);
	all = max(mix(vec3(dot(all, vec3(0.3, 0.5, 0.2))), all, 1.6), vec3(0.0)) * 4.0;
	return all / (1.0 + max(all.r, max(all.g, all.b))) * bounce_area.w;
}

// What reaches a face at a place in the world. It looks up what lies on the side the face looks
// to. What glows stands about, so faces that look up get some of that too, but none off the land.
vec3 bounced(vec3 place, vec3 facing) {
	if (bounce_area.w <= 0.0) {
		return vec3(0.0);
	}
	if (bounce_drum.x < 0.0) {
		return bounced_in_room(place, facing);
	}
	vec2 at = (place.xz + facing.xz * 60.0 - bounce_area.xy) * bounce_area.z;
	float day = 1.0;
	if (bounce_drum.x > 0.0) {
		bool ring = bounce_drum.y > 0.5;
		vec2 out_to = vec2(ring ? -place.z : place.x, bounce_drum.x - place.y);
		float turned = atan(out_to.x, out_to.y);
		vec2 way = out_to / max(length(out_to), 0.01);
		vec2 looks = vec2(ring ? -facing.z : facing.x, facing.y);
		at = vec2(turned * bounce_drum.x + dot(looks, vec2(way.y, way.x)) * 60.0, (ring ? place.x : place.z) + (ring ? facing.x : facing.z) * 60.0);
		at = (at - bounce_area.xy) * vec2(bounce_area.z, bounce_drum.z);
		facing.y = dot(looks, vec2(-way.x, way.y));
		day = bounce_drum.w;
	}
	vec3 shines = textureLod(bounce_map, vec3(at, 0.0), 0.0).rgb * 1.3 + textureLod(bounce_map, vec3(at, 0.0), 2.5).rgb * 0.7;
	vec3 lit_up = textureLod(bounce_map, vec3(at, 1.0), 1.5).rgb * day;
	vec3 all = shines * (0.7 - 0.3 * facing.y) + lit_up * (0.25 - 0.25 * facing.y);
	// Its colors a little stronger than they are, and never so bright that they turn white.
	all = max(mix(vec3(dot(all, vec3(0.3, 0.5, 0.2))), all, 1.5), vec3(0.0)) * 5.0;
	return all / (1.0 + max(all.r, max(all.g, all.b))) * bounce_area.w;
}
