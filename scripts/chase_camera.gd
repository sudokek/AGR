class_name ChaseCamera
extends Camera3D
## Follows the ship, and does most of the work of making it feel fast.
## Four views to switch between, and the right stick looks around in all of them. Whoever only
## watches has a fifth: from where the audience is, see CrowdSeats.

const WALLED := Track.ROAD_HALF_WIDTH - 0.3
## How far before a split the view turns to the way the ship really flies, and for how long after
## the roads are apart (m).
const PART_FROM := 150.0
const PART_ON := 200.0

enum View { FIRST, THIRD, FAR, CROWD, NEAR }
## One after the other, with the button for it.
const ROUND: Array[View] = [View.FIRST, View.NEAR, View.THIRD, View.FAR, View.CROWD]

## How quickly somebody in the audience turns after a ship, and how quickly they zoom.
const TURNS := 20.0
const ZOOMS := 9.0
## Seconds behind the ship at least before the next seat, when none sees it.
const BETWEEN := 1.2

## Where it is behind the ship and over the road, in the far view.
@export var distance := 10.0
@export var height := 3.3
## The share of that distance from the far view which the others keep: standing still, and from
## `fast_speed` on. They are as much closer to a spot this far over the ship (m).
@export var near_share := Vector2(0.8, 0.55)
@export var middle_share := Vector2(0.9, 0.65)
@export var over_ship := 2.0
## Where the 1st person view sits on the ship: up, and ahead of its middle.
@export var first_height := 0.55
@export var first_ahead := 0.6
@export var slow_fov := 84.0
@export var fast_fov := 121.0
## On from there at `balance_speed`, and what SpeedFeel.TO adds to any of these.
@export var cruise_fov := 127.0
@export var mach_wider := 4.0
## In a boost, up to SpeedFeel.FROM and at SpeedFeel.TO.
@export var boost_fov := 139.0
@export var mach_boost_fov := 143.0
## No wider than this, whatever the player's own settings add.
@export var widest_fov := 138.0
## How early the view widens: 1 is evenly up to `fast_speed`, less is sooner.
@export var fov_early := 0.6
## How much closer to the road the 3rd person views sink by `fast_speed`, as a share of
## their height. The road rushes past faster the closer it is.
@export var sink := 0.25
## How far the ship draws ahead of the camera by SpeedFeel.TO (m).
@export var draw_ahead := 1.0
## A boost widens the view so far that the ship would shrink to half its size. So the camera
## is only knocked back for a moment and then comes in as the view widens: 1 keeps the ship as
## big as it is at `fast_speed`, 0 stays out.
@export var keep_size := 1.0
## m and s. How far a boost knocks the camera back, and for how long.
@export var kick_back := 2.5
## How much further than that at SpeedFeel.TO, as a share.
@export var kick_on := 0.3
@export var kick_time := 0.3
## m. How far the air shoves the camera about at SpeedFeel.TO, and how much more in a boost.
@export var buffet := 0.03
@export var buffet_boost := 0.02
## In a drift (radians): how far round the ship it goes, how much it looks the way the ship goes
## and how far it leans over. From the cockpit, how far it looks into the turn and leans.
@export var drift_aside := 0.16
@export var drift_looks := 0.1
@export var drift_leans := 0.09
@export var drift_seat := Vector2(0.06, 0.16)
## Where two roads part, how much the 3rd person views point the way the ship really flies, and
## not where its nose points: 0 is not at all, 1 is all the way. Whoever turns hard there sees
## whether they still get past the wall between the roads, and not the free road beside it.
@export var split_flies := 1.0
## How far the right stick turns the view, in degrees.
@export var look_side := 150.0
@export var look_tilt := 35.0
## How quickly the view follows the stick, and swings back when it is let go.
@export var look_response := 12.0

var ship: Ship
## What else makes high speeds look fast.
var feel := SpeedFeel.new(self)
var view: View = Settings.of("view")
var _x := 0.0
var _heading := 0.0
## The way the ship really flies, as an angle to the road, and how much that counts right now.
var _course := 0.0
var _parting := 0.0
## How far along the road it is from where it belongs, right after the ship went
## over to a road that points another way.
var _along := 0.0
## Follows the ship's height above its jump a little late, so climbing shows.
var _lift := 0.0
## Falling down some stairs, 0 to 1, it goes by the ship and stays level, and how far it is
## above it then, as it comes down a little late.
var _level := 0.0
var _late := 0.0
var _was_high := 0.0
var _shake := 0.0
var _buffeted := 0.0
var _pull_back := 0.0
## Seconds since the boost began.
var _boosted := 0.0
var _sunk := 0.0
var _look := Vector2.ZERO
## How far to either side the camera may go: as far as the walls, if there are any.
var _room := WALLED
## How far into each split the roads have only just parted (m), by its first path.
var _parts := {}
var _fall_from := Vector3.ZERO
var _fall_way := Vector3.FORWARD
var _was_falling := false
var _was_first := false
## The seats of this map, for those who only watch, and the one the picture is from now.
var seats: CrowdSeats
var _seat := {}
var _no_seat := 100.0
## Whether the broadcast has the camera (RaceIntro), and how that moves then (m/s).
var filmed := false
var film_moves := Vector3.ZERO


func _ready() -> void:
	add_child(feel)


## Right behind the ship and calm, or as it is at the ship's speed.
func snap(at_speed := false) -> void:
	settle()
	_seat = {}
	_no_seat = 100.0
	_shake = 0.0
	_look = Vector2.ZERO
	var pace := clampf(ship.speed() / ship.stats.fast_speed, 0.0, 1.0) if at_speed else 0.0
	fov = _fov(lerpf(slow_fov, fast_fov, pow(pace, fov_early)))


## Right behind the ship, wherever it was before.
func settle() -> void:
	_x = ship.x
	_along = 0.0
	_heading = ship.heading
	_course = _flies()
	_parting = split_flies if ship.layout and _roads_part() else 0.0
	_lift = ship.lift
	_level = 0.0
	_late = 0.0
	_was_high = ship.global_position.y


func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount * Settings.share("shake"), 1.0)


## The ship went over to another path, which it is somewhere else across.
func change_road(aside: float, turned: float) -> void:
	# What it lagged behind by to the side is partly along the new road.
	var behind := _x - ship.x
	_x = ship.x + aside + behind * cos(turned)
	_along -= behind * sin(turned)
	_heading += turned
	_course += turned
	# Seen from the new road the camera may be further out than its walls allow. It
	# stays where it is and is eased back in from there.
	_room = maxf(_room, 40.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("change_view"):
		view = ROUND[(ROUND.find(view) + 1) % (ROUND.size() if seats and seats.seats else ROUND.size() - 1)]


func _physics_process(delta: float) -> void:
	if ship == null or ship.layout == null:
		return
	if _watch_from_seat(delta):
		return
	if ship.fell:
		_watch_fall(delta)
		return
	_was_falling = false
	var pace := clampf(ship.speed() / ship.stats.fast_speed, 0.0, 1.0)
	# Keeps widening past the usual speeds, but leaves something for a boost to do.
	var above := clampf(inverse_lerp(ship.stats.fast_speed, ship.stats.balance_speed, ship.speed()), 0.0, 1.0)
	var past := SpeedFeel.beyond(ship)
	var on := minf(past, 1.0)
	var target_fov := lerpf(boost_fov, mach_boost_fov, on) if ship.boosting else lerpf(lerpf(slow_fov, fast_fov, pow(pace, fov_early)), cruise_fov, above) + mach_wider * on
	fov = lerpf(fov, _fov(target_fov), 1.0 - exp(-(7.0 if ship.boosting else 4.0) * delta))
	_sunk = lerpf(_sunk, sink * pace, 1.0 - exp(-3.0 * delta))
	_boosted = _boosted + delta if ship.boosting else 0.0
	var kicked := ship.boosting and (_boosted < kick_time or keep_size == 0.0)
	_pull_back = lerpf(_pull_back, draw_ahead * on + (kick_back * (1.0 + kick_on * on) if kicked else 0.0), 1.0 - exp(-(9.0 if kicked else 4.0) * delta))
	# What the ship does goes by its own clock, and so does what follows it.
	var quick := delta * Ship.RUSH
	# In a pipe the ship may just have come past the top.
	_x = ship.x - ship.layout.across(ship.s, _x, ship.x) * exp(-20.0 * quick)
	_along = lerpf(_along, 0.0, 1.0 - exp(-20.0 * quick))
	_heading = lerp_angle(_heading, ship.heading, 1.0 - exp(-14.0 * quick))
	# Calmer than the nose: going over to the other road, the ship flies another way at once.
	_course = lerp_angle(_course, _flies(), 1.0 - exp(-7.0 * quick))
	_parting = move_toward(_parting, split_flies, delta * 2.0) if _roads_part() else move_toward(_parting, 0.0, delta)
	_lift = lerpf(_lift, ship.lift, 1.0 - exp(-12.0 * quick))
	_level = move_toward(_level, 1.0 if ship.falls_down_stairs() else 0.0, delta * 6.0)
	var sinks := clampf((_was_high - ship.global_position.y) / delta, 0.0, 40.0)
	_was_high = ship.global_position.y
	_late = lerpf(_late, sinks * 0.05, 1.0 - exp(-9.0 * delta))
	_shake = maxf(_shake - delta * 2.0, 0.0)
	var free := ship.airborne or ship.layout.in_pipe(ship.s) or ship.layout.open_at(ship.s) or ship.layout.seam_at(ship.s, _x) < TrackLayout.NEAR or ship.layout.strip_at(ship.s, _x).x > 0.0
	_room = lerpf(_room, absf(_x) + 40.0, 1.0 - exp(-6.0 * delta)) if free else lerpf(minf(_room, 40.0), WALLED, 1.0 - exp(-10.0 * delta))
	var stick := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	stick *= Vector2(-1.0 if Settings.of("look_flip_x") else 1.0, -1.0 if Settings.of("look_flip_y") else 1.0)
	_look = _look.lerp(stick, 1.0 - exp(-look_response * delta))

	var yaw := _look.x * deg_to_rad(look_side)
	var tilt := _look.y * deg_to_rad(look_tilt)
	var up := ship.global_basis.y
	var first := view == View.FIRST and ship.alive and not ship.remote
	var straight := -ship.global_basis.z
	if _level > 0.0 and not first:
		# Not down the line between two steps, which only the course of the road knows.
		var dips := -ship.layout.climb_at(ship.s) * cos(ship.heading) * smoothstep(0.0, 1.0, _level)
		up = up.rotated(ship.global_basis.x, dips)
		straight = straight.rotated(ship.global_basis.x, dips)
	# In a drift it looks more the way the ship goes, and from the cockpit into the turn.
	straight = straight.rotated(up, ship.swung * (-drift_seat.x if first else drift_looks))
	if not first:
		straight = straight.rotated(up, angle_difference(_course, _heading) * _parting)
	var ahead := straight.rotated(up, -yaw)
	ahead = ahead.rotated(ahead.cross(up).normalized(), tilt)
	# A destroyed ship is always watched from outside, and so is somebody else's.
	if first:
		# From the cockpit, tilting the nose tilts the view.
		ahead = ahead.rotated(ship.global_basis.x, ship.nose_tilt)
	var eye: Vector3
	var target: Vector3
	if first:
		eye = ship.global_position + up * first_height - ship.global_basis.z * first_ahead
		target = eye + ahead * 18.0
	else:
		eye = _orbit(yaw, tilt)
		if _level > 0.0:
			eye = eye.lerp(_behind(ahead, up, tilt), smoothstep(0.0, 1.0, _level))
		target = ship.global_position + ahead * 18.0 + up * 1.0
	var rattle := _shake * 0.9 + (pace * 0.08 + (0.1 if ship.boosting else 0.0)) * Settings.share("shake")
	if first:
		rattle *= 0.4
	eye += (global_basis.x * randf_range(-1, 1) + global_basis.y * randf_range(-1, 1)) * rattle * 0.5
	# On top of that shiver the air shoves it about, slower and further.
	_buffeted = fposmod(_buffeted + delta, 1000.0)
	var shoved := past * (buffet + (buffet_boost if ship.boosting else 0.0)) * Settings.share("shake") * (0.5 if first else 1.0)
	eye += global_basis.x * _wobble(_buffeted, 0.0) * shoved + global_basis.y * _wobble(_buffeted, 40.0) * shoved
	look_at_from_position(eye, target, up.rotated(-ahead, ship.turn_input * 0.03 + ship.swung * (drift_seat.y if first else drift_leans)))
	set_cull_mask_value(10, not first)
	if first != _was_first:
		_was_first = first
		reset_physics_interpolation()


## Whether the picture is from the cockpit right now.
func in_seat() -> bool:
	return _was_first and not in_crowd()


## Whether the picture is from the audience right now, or from the broadcast.
func in_crowd() -> bool:
	return filmed or not _seat.is_empty()


## From the seat the ship is in front of, or false: then it is seen from behind until it gets
## to the next.
func _watch_from_seat(delta: float) -> bool:
	_no_seat += delta
	var was := _seat
	if view != View.CROWD or seats == null or not ship.alive or ship.fell or ship.layout != ship.layout.lap():
		_seat = {}
	else:
		var s := fposmod(ship.s, ship.layout.length)
		if _seat.is_empty() or not seats.sees(_seat, s):
			_seat = seats.best(s, ship.real_speed()) if not _seat.is_empty() or _no_seat > BETWEEN else {}
	if _seat.is_empty():
		if not was.is_empty():
			_no_seat = 0.0
			settle()
			fov = _fov(fast_fov)
			reset_physics_interpolation.call_deferred()
		return false
	var eye: Vector3 = _seat.eye
	var to := ship.global_position + Vector3.UP * 0.6 - eye
	var wanted := CrowdSeats.fov_at(to.length())
	if _seat != was:
		if _was_first:
			_was_first = false
			set_cull_mask_value(10, true)
		_shake = 0.0
		fov = wanted
		look_at_from_position(eye, eye + to)
		reset_physics_interpolation()
		return true
	fov = lerpf(fov, wanted, 1.0 - exp(-ZOOMS * delta))
	position = eye
	basis = basis.orthonormalized().slerp(Basis.looking_at(to), 1.0 - exp(-TURNS * delta)).orthonormalized()
	return true


## Keeps up with the falling ship, but stays above it and looks down.
func _watch_fall(delta: float) -> void:
	if not _was_falling:
		_was_falling = true
		_fall_from = ship.position
		_fall_way = Vector3(ship.fall_velocity.x, 0.0, ship.fall_velocity.z).normalized()
		if _was_first:
			_was_first = false
			set_cull_mask_value(10, true)
			look_at_from_position(ship.position - _fall_way * distance + Vector3.UP * height, ship.position)
			reset_physics_interpolation()
	_shake = maxf(_shake - delta * 2.0, 0.0)
	var drop := maxf(_fall_from.y - ship.position.y, 0.0)
	var wanted := ship.position - _fall_way * (distance + 3.0) + Vector3.UP * (height + minf(drop * 0.5, 18.0))
	position = position.lerp(wanted, 1.0 - exp(-14.0 * delta)) + (basis.x * randf_range(-1, 1) + basis.y * randf_range(-1, 1)) * _shake * 0.45
	var down := ship.position - position
	if down.cross(Vector3.UP).length() > 1.0:
		basis = basis.orthonormalized().slerp(Basis.looking_at(down), 1.0 - exp(-9.0 * delta))


## A field of view with the player's own settings on top.
func _fov(wanted: float) -> float:
	return minf(slow_fov + (wanted - slow_fov) * Settings.share("widening") + Settings.of("wider"), widest_fov)


## From -1 to 1, about ten times a second and never quite the same.
static func _wobble(time: float, other: float) -> float:
	return sin(time * 41.0 + other) * 0.45 + sin(time * 67.3 + other * 1.7) * 0.35 + sin(time * 17.9 + other * 0.6) * 0.2


## The share of its distance at which the camera sees the ship as big as at `fast_speed`,
## however wide the view is by now.
func _nearer() -> float:
	var usual := tan(deg_to_rad(_fov(fast_fov)) * 0.5)
	return lerpf(1.0, minf(usual / tan(deg_to_rad(fov) * 0.5), 1.0), keep_size)


## How far behind the ship it sits, and how high over the road, in the view there is now.
func _place() -> Vector2:
	var as_big := _nearer()
	var share := 1.0
	if view != View.FAR:
		var kept := near_share if view == View.NEAR else middle_share
		share = lerpf(kept.x, kept.y, clampf(ship.speed() / ship.stats.fast_speed, 0.0, 1.0))
	return Vector2((distance * as_big + _pull_back) * share, lerpf(over_ship, height * (1.0 - _sunk) * as_big, share))


## Where it sits by the ship alone, wherever the road goes.
func _behind(ahead: Vector3, up: Vector3, tilt: float) -> Vector3:
	var place := _place()
	var back := place.x
	var rise := place.y - tilt * back * 0.4
	return ship.global_position - ahead * back + up * (clampf(rise, 1.2, 9.5) + _late)


## The way the ship really flies, as an angle to the road. The road is as many times longer than
## the ship thinks, so it goes far less to the side than its nose points.
func _flies() -> float:
	if ship.layout == null:
		return ship.heading
	var course := atan2(ship.velocity.y + ship._aside(), maxf(ship.velocity.x * ship.layout.big, 1.0))
	# Nearly standing still, or going back, it has no course to speak of.
	return lerp_angle(ship.heading, course, smoothstep(0.1, 0.3, ship.velocity.x / ship.stats.fast_speed))


## Whether two roads are about to part, or have only just done so.
func _roads_part() -> bool:
	if ship.airborne or ship.layout.in_pipe(ship.s):
		return false
	var lap := ship.layout.lap()
	for paths: Array in lap.splits.values():
		var first: TrackLayout = paths[0]
		var along := ship.s if ship.layout.parent else fposmod(ship.s - first.from_s + PART_FROM, lap.length) - PART_FROM
		if ship.layout.parent and not paths.has(ship.layout):
			continue
		if not _parts.has(first):
			# As far as the wall between them stands beside both.
			var far := 0.0
			while far < first.length and first.seam_at(far, 1.0) >= TrackLayout.NEAR and first.seam_at(far, -1.0) >= TrackLayout.NEAR:
				far += 10.0
			while far < first.length and minf(first.seam_at(far, 1.0), first.seam_at(far, -1.0)) < TrackLayout.NEAR:
				far += 10.0
			_parts[first] = far + PART_ON
		if along < _parts[first]:
			return true
	return false


## Where the camera sits outside the ship. Being placed on the track itself, it
## can't cut through hills or loops.
func _orbit(yaw: float, tilt: float) -> Vector3:
	var place := _place()
	var back := place.x
	var angle := lerp_angle(_heading, _course, _parting) + yaw - ship.swung * drift_aside
	var wanted := _x - sin(angle) * back
	var side := clampf(wanted, -_room, _room)
	var rise := place.y
	# Looking up drops the camera and looking down lifts it. When a wall leaves
	# no room beside the ship it goes over the top instead of into the hull.
	rise += -tilt * back * 0.4 + absf(wanted - side) * absf(sin(angle)) * 0.4
	rise = clampf(rise, 1.2, 9.5)
	var road := ship.layout.on_road(ship.s - cos(angle) * back + _along, side)
	var eye := road * Vector3(0.0, rise, 0.0)
	# Where the road tips into a banked corner or a roll, or goes over a crest, it lies lower
	# back there, for somebody at its edge even below the ship. So it is lifted to where it
	# would be on a flat road.
	var under := ship.layout.under(ship.s, ship.x)
	var up := under.basis.y.normalized()
	return eye + road.basis.y * _lift + up * maxf(rise - (eye - under.origin).dot(up), 0.0)
