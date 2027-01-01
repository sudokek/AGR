// For what is further away than the camera draws (8,000 m): from NEAR_ENOUGH on, depth is squeezed
// together, so that it is never cut off and still hides what is behind it.
const float NEAR_ENOUGH = 5500.0;
const float ROOM = 2300.0;

vec4 far_position(mat4 projection, vec4 seen) {
	vec4 at = projection * seen;
	float away = -seen.z;
	if (away > NEAR_ENOUGH) {
		float past = (away - NEAR_ENOUGH) / ROOM;
		vec4 close = projection * vec4(0.0, 0.0, -(NEAR_ENOUGH + ROOM * past / (1.0 + past)), 1.0);
		at.z = close.z / close.w * at.w;
	}
	return at;
}
