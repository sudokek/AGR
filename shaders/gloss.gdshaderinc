// The gloss in which the world is mirrored while racing. xyz: where the sun is seen from anywhere.
// w: 0 without reflections, 1 with them and 2 in a room, see Weather._show_gloss() and RoomLight.
global uniform vec4 gloss;
// How much of the world cockpits mirror, 0 to 1, and how much the glass road does.
const float COCKPITS = 0.6;
const float GLASS = 0.7;
