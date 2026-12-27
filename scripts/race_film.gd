class_name RaceFilm
extends RefCounted
## How the broadcast films ships that fly: never right beside them, but from cameras beside the
## road, from quick drones, and from chasers, which are scramjets with a camera of their own.
## Used by RaceIntro, RaceReplay and CareerShedRace.

## A camera beside the road: how far from the middle and how high (m), and about how much of
## the height at the ship its picture shows (m).
const POST := Vector2(31.0, 14.0)
const POST_SHOWS := 19.0
const POST_FOV := Vector2(5.0, 48.0)
## How far it is from a gate at least (m).
const CLEAR := 45.0
## What flies along stays this near the middle of the road (m), so that it hits no wall, and
## is this high where there is a roof.
const WITHIN := 27.0
const UNDER_ROOF := 4.6
## In a tube the road's sides are the walls: a drone and a chaser are only so far beside the
## ship there (m).
const IN_TUBE := Vector2(7.0, 5.0)
## Where the road curls up, a camera behind or in front of a ship may lose so much height to it (m).
const LOSES := 5.0


## Where a drone (or else a chaser) is, seen from the ship it films, what it looks at, and its
## angle: [from, to, fov]. `share` is how much of the shot is over, `side` on which side it
## flies, `across` how far the ship is from the middle of the road.
static func beside(drone: bool, share: float, side: float, across: float, roofed := false, tube := false) -> Array:
	var high := UNDER_ROOF if roofed else 8.0
	if drone:
		# It overtakes them.
		var aside := side * IN_TUBE.x if tube else clampf(across + side * 27.0, -WITHIN, WITHIN) - across
		return [Vector3(aside, high, lerpf(17.0, -31.0, share)), Vector3(0.0, 0.5, lerpf(-3.0, 2.0, share)), 31.0]
	var off := side * IN_TUBE.y if tube else clampf(across + side * 9.0, -WITHIN, WITHIN) - across
	return [Vector3(off, high + (0.0 if roofed else 1.5), lerpf(50.0, 40.0, share)), Vector3(0.0, 0.0, -12.0), 32.0]


## How far behind (or in front of) a ship at s a camera can be without going through the road
## where that curls up, as in a loop: `back` (m), or less.
static func reach(road: TrackLayout, s: float, back: float) -> float:
	var bend := 0.0
	for i in 9:
		bend = maxf(bend, road.pitch_curve(fposmod(s - back * i / 8.0, road.length)))
	var most := sqrt(LOSES * 2.0 / maxf(bend, 0.001))
	return clampf(back, -most, most)


## Where a camera beside the road is, at this spot of it and on this side, or a bit further on
## if one of the gates over the road would be right in front of it.
static func post(road: TrackLayout, s: float, side: float) -> Vector3:
	var every := road.length / maxi(int(road.length / Track.GANTRY_SPACING), 1)
	var past := fposmod(s, every) - every * 0.5
	if absf(past) < CLEAR:
		s += (CLEAR if past >= 0.0 else -CLEAR) - past
	return road.point(fposmod(s, road.length), side * POST.x, POST.y)


## The angle with which something this far away fills enough of the picture. `more` shows
## that much more around it.
static func zoom(away: float, more := 1.0) -> float:
	return clampf(rad_to_deg(2.0 * atan(POST_SHOWS * more * 0.5 / maxf(away, 1.0))), POST_FOV.x * more, POST_FOV.y)
