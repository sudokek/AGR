class_name Ship
extends Node3D
## A ship, flown by the player or by one of the racers. It lives in track space: how far along (s), how far right
## of the centre line (x) and how high above the road (h). The track bends
## underneath it, so it holds the road through loops at any speed and can never
## pass through a wall.

signal hit_wall(strength: float)
signal hit_ship(strength: float)
signal lap_line_crossed
signal died(speed: Vector3)
signal took_off
## In the air: there is no way any more that it gets onto the landing.
signal comes_short
## lost: share of the speed it cost. Only the nose's angle counts, not how far it flew.
signal landed(lost: float)
## Came down onto the next of some stairs.
signal dropped
## Past the edge of a road without walls, with a moment left to get back.
signal went_over_edge
## It left the road for the strip beside it.
signal went_onto_strip
## Past saving, and falling from here on.
signal started_falling(clear: bool)
## It is now going by another path of a split. Says how far its place across the
## road and its heading changed with that; its place in the world did not.
signal changed_road(aside: float, turned: float)

## What the one at the controls is holding, 0 to 1 or -1 to 1.
class Controls:
	var throttle := 0.0
	var brake := 0.0
	var left := 0.0
	var right := 0.0
	var steer := 0.0
	var tilt := 0.0
	var boost := false
	var drift := false
	## Seconds both strafes have been held together.
	var together := 0.0

	func let_go() -> void:
		throttle = 0.0
		brake = 0.0
		left = 0.0
		right = 0.0
		steer = 0.0
		tilt = 0.0
		boost = false
		drift = false
		together = 0.0

	func read_player(delta: float) -> void:
		brake = Input.get_action_strength("brake")
		throttle = Input.get_action_strength("accelerate")
		if Settings.of("auto_throttle") and brake == 0.0:
			throttle = 1.0
		left = Input.get_action_strength("airbrake_left")
		right = Input.get_action_strength("airbrake_right")
		steer = Input.get_axis("steer_left", "steer_right")
		boost = Input.is_action_pressed("boost")
		together = together + delta if left > 0.0 and right > 0.0 else 0.0
		drift = Input.is_action_pressed("drift") or together > BOTH_DRIFT
		tilt = Input.get_axis("nose_down", "nose_up")


## Every driving number lives here. See docs/STATS.md. Each ship has its own: see
## ShipTune.
@export var stats: ShipStats = ShipTune.BASE

## Holding both strafes for this many seconds is a drift. Swapping from one to the
## other overlaps for less.
const BOTH_DRIFT := 0.08
## The models are built this much larger than the ships are.
const SIZE := 0.6
## A ship far off only has new flames every so many steps, and a flame's strength is only passed on
## once it has changed by this much.
const FAR_FLAMES := 3
const LEAST_CHANGE := 0.004
## A ship lives this much faster than the world around it: every second of its own clock takes
## 1 / RUSH of a real one. All the numbers in ShipStats, `velocity` and everything the racers
## go by are in the ship's own seconds, so corners, jumps and hits stay as they are however fast
## the game gets. Whatever needs the speed over the ground takes `velocity` x RUSH.
const RUSH := 1.175
const HALF_WIDTH := 3.1 * SIZE
const LENGTH := 11.0 * SIZE
## What hits things is as wide and as long as the ship is (m), but never less or more than
## this: next to nothing would be too hard to ram, and too much would get stuck everywhere.
const BOX_WIDE := Vector2(3.0, 4.2)
const BOX_LONG := Vector2(4.5, 8.0)
## Everything drawn on the ship also sits on this layer, so the 1st person view
## can leave it out.
const LAYER := 1 << 9
## All the others are on this one, so that their flames light up the road and not their neighbors.
const OTHERS := 1 << 11
## How much brighter their light is, as they are further away, and how far it goes (m).
const OTHERS_SHINE := 2.8
const OTHERS_REACH := 13.0
## m. From here on it fades, and so much further on it is gone.
const SHINE_FADES := Vector2(150.0, 60.0)
## Seconds of burning and spinning between the fatal hit and the explosion.
const SPIN_TIME := 0.55
## How far a wingtip may dip into a wall before that counts as a hit.
const WING_GRACE := 0.25
## What is left when the energy bar counts as empty: boosting, scraping and embers stop here.
const EMPTY := 10.0
## Seconds after a crash into a wall in which bumps from other ships cost nothing.
const WALL_SPARES := 2.0
## How a drift looks: the ship turns about a spot so far ahead of its middle (m), by so much at
## most (radians), and leans over by so much more. The tail swings like on a spring, this stiff
## and this damped. Seconds the drift may be let go of and go on as if it hadn't been, and how long
## it has to have lasted for the engines to flare up at its end.
const DRIFT_NOSE := 2.4
const DRIFT_OUT := 0.54
const DRIFT_LEAN := 0.12
const DRIFT_SPRING := Vector2(110.0, 13.0)
const DRIFT_KEEPS := 0.12
const DRIFT_FLARES := 0.45
## How hard the engines flare up once as boost opens.
const BOOST_FLARES := 2.0
## m. How far the tail may seem to go past the edge of the road.
const TAIL_PAST := 0.6
## How much harder than a wall the things on the road hit.
const THING := 10.0 / 7.0
## And how much sooner such a hit costs the most one can.
const THING_SOONER := 2.6
const WALL_X := Track.ROAD_HALF_WIDTH - HALF_WIDTH + WING_GRACE
## A landing this far past the edge of the road still counts.
const LANDING_SLACK := 1.0
## Nobody makes it back from this far out over a gap.
const TOO_FAR_OUT := 90.0
## m. A ship that left the ramp too slowly comes in at least this far under the edge of the
## m/s. How much the edge of one of the stairs throws the ship up, and below which speed it
## doesn't get across to the next one.
const STAIR_HOP := 3.0
const STAIR_SLOW := 40.0
## landing. The slower it was, the further.
const SHORT_BY := 6.0
## The share of fall_gravity that pulls on such a ship once it is lower than any landing,
## as it goes on down the way it was thrown.
const SHORT_FALL := 0.3
## m. Up to this far under it, a ship still gets onto the landing. Any lower, and it hits
## the edge.
const EDGE := 2.0
## A ship that dived comes back up to the landing at this many m/s, as long as its nose
## points no more than this far below the landing's slope. With the nose further down it
## goes right into the edge.
const COMES_UP := 13.0
const LINED_UP := deg_to_rad(10.0)
## In the air: how far the ship can get above or below the way it was thrown, in
## metres.
const MOST_LIFT := 24.0
const MOST_DIVE := 10.0
## It looks this many seconds ahead, to be eased off those limits, not stopped.
const EASE_OFF := 0.35
## The nose has its full effect in the air from this angle on (45°).
const FULL_TILT := PI / 4.0
## From this much strain on the ship slides wide.
const SLIDES_FROM := 0.3
## m. What stays between the road and the lowest part of a leaning ship.
const CLEAR := 0.12
## Higher up than this the ship clears the walls.
const WALL_TOP := 3.0
## m/s. The push forward that a perfect landing gives, about 230 km/h on the dial. It fades like
## the speed from a boost.
const PERFECT_PUSH := 8.0
## m. With another jump this close ahead there is none, as it would still be felt there.
const PUSH_CLEAR := 1000.0
## Seconds a fall can last, if there is no ground to hit before then.
const LONGEST_FALL := 3.0
## Seconds nothing harms a ship that is back on the road after a wreck.
const BACK_SAFE := 2.5
## How much of the bar it comes back with. With a full one it would pay to burn it all and then crash.
const BACK_WITH := 0.5

## Who flies it instead of the player.
var pilot: Pilot
## Which of the racers this is, and what it looks like. Without a look it is the ship
## the player picked.
var racer := ""
var look := {}
## Whether it drives like the ship it is, or like the plain one.
var tuned := true
var controls := Controls.new()
## The light hand on the wheel in the career's learning races, or null.
var help: SteerHelp
## Flown on somebody else's computer, which says where it is: see follow().
var remote := false
## Kept on its spot until the race starts.
var held := false
## The lap it is on. 0 before the start line.
var lap := 0
## Where it is in the race, 1 being the lead. 0 when there is no race.
var place := 0
## Done with the race. From then on nothing hurts or destroys it: see take_hit(),
## _lost() and _float().
var finished := false:
	set(value):
		finished = value
		if value:
			critical = false
var layout: TrackLayout
## What the road is like where the ship is, looked up once for each place it gets to, as nearly
## everything it does in a step asks for it. Ask _look_here() first.
var _here_s := NAN
var _here_on: TrackLayout
var _here := Transform3D.IDENTITY
var _here_piece := {}
var _here_closed := 0.0
var _here_wide := 0.0
var _here_gap := Vector2.ZERO
var _here_ground := 0.0
var _here_venue := false
var s := 0.0
var x := 0.0
var h := 1.1
## Angle between the nose and the track's direction, positive to the right. Half a
## turn (PI) means it is driving the wrong way round, which is allowed.
var heading := 0.0
## Speed along (x) and across (y) the track.
var velocity := Vector2.ZERO
var energy := 1000.0
var boosting := false
## On ground instead of road: what that drives like (see Scenery.feel_of), and how much of
## it there is by now, 0 to 1.
var feel := ""
var _feel_of := ""
var _bogged := 0.0
var _ground_speed := 1.0
var _traction := 1.0
## How much of it is on the strip beside the road, 0 to 1.
var _on_strip := 0.0
## The share of its speed that ground and dust leave the ship.
var _kept := 1.0
## In another ship's wake: how much of a tow that gives, 0 to 1, and which ship it is.
## Racers sees to it.
var tow := 0.0
var towed_by: Ship
## How much of the speed is owed to boosting, in m/s.
var _boosted := 0.0
## Boost is locked until the first lap is done.
var boost_ready := false
## Whether it has its boost from the start, and not only once a lap is behind it.
var boost_at_once := false
var recharging := false
var controls_enabled := true
## False once the ship is destroyed, until the race restarts.
var alive := true
## All the energy it has lost to hits, scraping, landings and the weather. The career's
## repairs go by it, so boosting costs nothing there.
var harmed := 0.0
## A hit has emptied the energy bar. One more, after the grace time, is fatal.
var critical := false
var turn_input := 0.0
## From the end of a ramp until it touches down.
var airborne := false
## In the air: how far above (or below) the way it was thrown the ship is, and how
## fast that grows, in m/s.
var lift := 0.0
var _rise := 0.0
## How hard the engine pushes it upwards there, in m/s².
var _push_up := 0.0
## Which way along the track it jumped, 1 or -1.
var _way := 1.0
## The gap it is flying over, or last did.
var _gap := Vector2.ZERO
## Metres to the next tunnel, where it has to be down again.
var _roof_in := INF
## In the air: the nose's own angle to the horizon in radians, up being positive.
## Whoever flies the ship has to bring it to the landing's slope.
var nose := 0.0
## How far the nose points above or below where the ship is going.
var nose_tilt := 0.0
## What the ship touches things with while it falls, a little smaller than it looks.
var _hull_box := BoxShape3D.new()
## Half of how wide this ship is, how long it is, and how far ahead of `position` its middle
## is (m). See BOX_WIDE.
var half_wide := HALF_WIDTH
var long := LENGTH
var middle := 0.0
## Where on the lap it was at the last step of a race, NAN before the first: see Racers.
var around := NAN
## How far the ship has lost its hold in a hard turn: 0 is none at all, from
## SLIDES_FROM on it slides, and at 1 it can't slide any further.
var strain := 0.0
## It left the ramp too slowly, so there is no saving this jump.
var _too_slow := false
## Whoever flies it knows by now that it comes in under the landing.
var _told := false
## The ship keeps at least this speed until it lands or drops.
var _jump_speed := 0.0
## Which way its weight is thrown and how far, -1 to 1.
var _weight := 0.0
## On the road: how far the stick holds the nose up (1) or down (-1).
var _trim := 0.0
var _nose_speed := 0.0
## Falling, or lying in pieces after it.
var fell := false
var fall_velocity := Vector3.ZERO
## Says how high the ground is at a place.
var ground := Callable()
var _fall_left := 0.0
## The share of fall_gravity that pulls on it.
var _falls_like := 1.0
var _off_edge := 0.0
## How often it went back over the start line. Those laps have to be made up first.
var _owed := 0
## It left a flat crossing by the other road. That is the wrong way, and it gets
## no further in the race until it is back on the road it left, pointing along it.
var strayed := false
## How long that has been, in seconds.
var strayed_for := 0.0
## Where on the lap it left, how far the crossing reaches from there, and how far
## it had raced by then.
var _left_at := 0.0
var _left_reach := 0.0
var _left_raced := 0.0
## Where the walls stop the ship. After an open stretch or a jump it starts from
## where the ship is, so it gets eased back between them.
var _wall := WALL_X

## How fast the camera carries on after the ship is destroyed, in m/s.
var _coast := 0.0
## Where on the lap it was lost, how far it had raced by then, and what it owed.
var _lost_at := 0.0
var _lost_raced := 0.0
var _lost_owed := 0
## The pieces the ship breaks into, worked out once while loading.
var parts: Array[Dictionary] = []
var _spin_left := 0.0
var _spin_side := 1.0
var _fire: CPUParticles3D
var _smoke: CPUParticles3D
## What it throws up from the ground, and of which kind of scenery that is.
var _spray: CPUParticles3D
## On sand, the wake of dust that stays behind it.
var _dust: CPUParticles3D
var _dust_tint := Color.WHITE
var _sprays := ""
## Follows the stick slowly, to tell a turn that was thrown in from one eased into.
var _eased := 0.0
var _thrown_in := 0.0
## How quickly it is letting go, how long it has slid, how much longer it spins, and
## which way.
var _slip := 0.0
var _slid := 0.0
var _loose := 0.0
var _loose_way := 1.0
var _spins_there := false
var _grace_left := 0.0
## Seconds in which bumps only shove, after a crash into a wall.
var _spared := 0.0
## Sideways speed from the airbrakes, in m/s, positive to the right.
var _strafe := 0.0
## How far the strafe has built up, from -1 (full left) to 1 (full right).
var _strafe_build := 0.0
var _blocked_side := 0.0
## m/s. How fast it was before it braked, or 0, and how much of that is still to come
## back quickly.
var _before_brake := 0.0
var _brake_owes := 0.0
var _braking := false
## The speed this time the brakes went on, and what was still to come back then.
var _brake_from := 0.0
var _brake_kept := 0.0
## How far into a drift the ship is, 0 to 1.
var _drift := 0.0
## m/s. How fast it was when this drift began, or 0, and what the drift has cost since.
var _before_drift := 0.0
var _drift_cost := 0.0
## How far the tail hangs out in a drift, -1 to 1 and a bit past that, above 0 in one to the right.
## Only how it looks, the ship drives by `_drift`.
var swung := 0.0
var _swings := 0.0
## The drift as it is seen, 0 to 1, the seconds since it was let go of, and those it has lasted.
var _slides := 0.0
var _let_go := 1.0
var _lasted := 0.0
var _yaw_rate := 0.0
var _climb := 0.0
var _lean := 0.0
## How far the tail has come round in a slide, -1 to 1.
var _tail := 0.0
## For a ship flown elsewhere: how far it has raced, by how much it is drawn away from
## where it is now said to be, while it eases over there, and the seconds since then.
var _raced := 0.0
var _apart := Vector3.ZERO
var _turned := 0.0
var _unheard := 0.0
var _model: Node3D
var _body: MeshInstance3D
var _low_points: PackedVector3Array
## How far those go out from the middle, to each side, up or down and lengthways.
var _low_reach := Vector3.ZERO
var _flames: Array[MeshInstance3D] = []
## What each of them keeps: the side it is on, and how wide and high it is.
var _flame_kinds := PackedVector3Array()
## So far off that its flames may take turns with flickering, see Racers.
var far_away := false
var _step := get_instance_id() % FAR_FLAMES
var _glow := -1.0
var _rush := -1.0
static var _flicker := RandomNumberGenerator.new()
## Where each flame starts, front to back.
var _power := 0.0
## What the power was meant to be a tick ago, and how much of a burst is left.
var _wanted_power := 0.0
var _burst := 0.0
## How hard the engines burn at least. Only looks, and only at the start of a race: see RaceStart.
var spool := 0.0
## The light its flames throw on the road.
var _shine: OmniLight3D
var _brighter := 1.0
var _air: DriftAir


## Whether it will be flown by a racer, for one that is made before there is a race.
var is_rival := false


func _ready() -> void:
	var choice := look if look else ShipBuild.load_choice()
	if tuned:
		stats = ShipTune.stats_for(choice, Net.keeps_in_bounds())
		if Career.racing():
			stats = Career.tuned(stats, Career.steps_of(racer))
	_model = ShipBuild.model(choice)
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	_body = _model.get_child(0)
	var box := _body.mesh.get_aabb()
	half_wide = clampf(box.size.x * SIZE, BOX_WIDE.x, BOX_WIDE.y) * 0.5
	long = clampf(box.size.z * SIZE, BOX_LONG.x, BOX_LONG.y)
	middle = -box.get_center().z * SIZE
	_hull_box.size = Vector3(half_wide * 2.0 - 0.6, 1.0, long - 1.0)
	_low_points = ShipBuild.low_points(choice)
	_low_reach = Vector3.ZERO
	for at in _low_points:
		_low_reach = _low_reach.max(at.abs())
	for flame in ShipBuild.flames(choice):
		_model.add_child(flame)
		_flames.append(flame)
		_flame_kinds.append(Vector3(signf(flame.position.x), flame.scale.x, flame.scale.z))
	_make_smoke("smoke")
	Settings.changed.connect(_make_smoke)
	_fire = ShipWreck._particles(Color(1.0, 0.5, 0.12, 0.9), 90, 0.4, 0.6, 3.0, 10.0, false)
	_fire.emitting = false
	add_child(_fire)
	var others := pilot != null or remote or is_rival
	_shine = OmniLight3D.new()
	_shine.light_color = ShipBuild.fire_color(choice)
	_shine.omni_range = 11.0
	_shine.position = Vector3(0.0, 1.0, LENGTH * 0.5 + 1.0)
	if others:
		_brighter = OTHERS_SHINE
		_shine.light_cull_mask = 1
		_shine.omni_range = OTHERS_REACH
		# A wet road would show a dot for each. It mirrors the flames anyway.
		_shine.light_specular = 0.0
		_shine.distance_fade_enabled = true
		_shine.distance_fade_begin = SHINE_FADES.x
		_shine.distance_fade_length = SHINE_FADES.y
		_light_up("bounce")
		Settings.changed.connect(_light_up)
	add_child(_shine)
	for part: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
		if not part is Light3D:
			part.layers = OTHERS if others else LAYER
	parts = ShipBuild.wreck_parts(choice, stats)
	_air = DriftAir.new(self)
	add_child(_air)


func reset(start_s: float, start_x := 0.0) -> void:
	if layout.parent:
		layout = layout.parent
	s = fposmod(start_s, layout.length)
	x = start_x
	h = stats.hover_height
	heading = 0.0
	velocity = Vector2.ZERO
	energy = stats.max_energy
	harmed = 0.0
	boosting = false
	tow = 0.0
	towed_by = null
	feel = ""
	_feel_of = ""
	_bogged = 0.0
	_ground_speed = 1.0
	_traction = 1.0
	_on_strip = 0.0
	_kept = 1.0
	_boosted = 0.0
	boost_ready = boost_at_once
	lap = 0
	place = 0
	finished = false
	controls.let_go()
	_raced = (lap - 1) * layout.length + s
	_apart = Vector3.ZERO
	_turned = 0.0
	alive = true
	critical = false
	_smoke.emitting = false
	_fire.emitting = false
	_spin_left = 0.0
	_grace_left = 0.0
	_spared = 0.0
	visible = true
	_strafe = 0.0
	_strafe_build = 0.0
	_blocked_side = 0.0
	_before_brake = 0.0
	_brake_owes = 0.0
	_braking = false
	_drift = 0.0
	_before_drift = 0.0
	_drift_cost = 0.0
	swung = 0.0
	_swings = 0.0
	_slides = 0.0
	_let_go = 1.0
	_lasted = 0.0
	_yaw_rate = 0.0
	_climb = 0.0
	# The road may have been built anew since.
	_here_s = NAN
	airborne = false
	lift = 0.0
	_rise = 0.0
	_push_up = 0.0
	_way = 1.0
	_gap = Vector2.ZERO
	_owed = 0
	strayed = false
	strayed_for = 0.0
	nose_tilt = 0.0
	_trim = 0.0
	_weight = 0.0
	strain = 0.0
	_slip = 0.0
	_slid = 0.0
	_loose = 0.0
	_tail = 0.0
	_nose_speed = 0.0
	fell = false
	_fall_left = 0.0
	_off_edge = 0.0
	_wall = WALL_X
	_place(0.0)


## m/s over the ground.
func real_speed() -> float:
	return speed() * RUSH * (layout.big if layout else 1.0)


func speed() -> float:
	return velocity.length()


## Metres since the start line, all laps together. Below 0 on the grid. What a wreck glides on
## doesn't count.
func raced() -> float:
	if remote:
		return _raced
	if not alive:
		return _lost_raced
	if strayed:
		return _left_raced
	return (lap - 1 - _owed) * layout.lap().length + lap_s()


## How far round the lap it is, by whichever path.
func lap_s() -> float:
	return lerpf(layout.from_s, layout.to_s, s / layout.length) if layout.parent else s


func _physics_process(delta: float) -> void:
	if layout == null:
		return
	if not alive:
		if _fall_left > 0.0:
			_fall_on(delta * RUSH)
		elif _spin_left > 0.0:
			_spin_out(delta * RUSH)
		elif not fell:
			_follow_wreck(delta)
		return
	if remote:
		_carry_on(delta)
		return
	var real := delta
	delta *= RUSH
	_grace_left = maxf(_grace_left - real, 0.0)
	_spared = maxf(_spared - real, 0.0)
	if held or not controls_enabled and pilot == null:
		controls.let_go()
		controls.brake = float(held)
	elif pilot:
		pilot.fly(delta)
	else:
		controls.read_player(real)
	if _loose > 0.0:
		_loose -= delta
		var brakes := controls.brake
		controls.let_go()
		controls.brake = brakes
	var throttle := controls.throttle
	var brake := controls.brake
	var left := controls.left
	var right := controls.right
	var tilt := controls.tilt
	var steer := _swing(help.stick(delta) if help else clampf(controls.steer, -1.0, 1.0), delta)
	turn_input = steer
	boosting = controls.boost and boost_ready and energy > EMPTY
	_drift = lerpf(_drift, float(controls.drift), 1.0 - exp(-stats.drift_response * delta))
	if airborne:
		# Nothing to brake against.
		brake = 0.0
	_trim = lerpf(_trim, 0.0 if airborne else tilt, 1.0 - exp(-stats.trim_response * delta))
	_touch_ground(delta)
	_steer(steer, delta)
	_slide(right - left, delta)
	_strain(delta)
	_push(throttle, brake, left, right, delta)
	_move(delta)
	_fly(tilt, throttle, delta)
	if alive and _lost(delta):
		_fall()
	if fell:
		return
	_update_energy(delta)
	_hover(delta)
	_place(delta)
	_animate_flames(throttle, delta)
	_kick_up()
	_smoke.emitting = critical


## Looks up the road where the ship is now.
func _look_here() -> void:
	_here_s = s
	_here_on = layout
	_here = layout.frame_at(s)
	_here_closed = layout._closed_at(s)
	_here_wide = layout.half_width(s) if _here_closed > 0.0 else Track.ROAD_HALF_WIDTH
	if layout.parent:
		_here_piece = layout.piece_at(s)
		_here_gap = layout.gap_at(s)
	else:
		_here_piece = layout.pieces[layout.piece_index(s)]
		_here_gap = layout.gap_at(s) if _here_piece.get("type", "") == "jump" else Vector2.ZERO
	_here_ground = layout.ground_at(s)
	_here_venue = not layout.venue().is_empty()


## How far out the road goes on the side the ship is on, as TrackLayout.edge_at().
func _edge_here() -> float:
	return maxf(_here_wide, layout.strip_at(s, x).x) if _here_venue else _here_wide


## Whether the road has no walls where the ship is, as TrackLayout.open_at().
func _open_here() -> bool:
	return _here_piece.get("open", false) and not _here_piece.get("tunnel", false) and _here_ground < 0.5


## The ship has some weight to throw into a turn, so turning builds up like a
## strafe does. A turn has to run out before the opposite one builds up.
func _swing(wanted: float, delta: float) -> float:
	# Whether this turn was thrown in, and not eased into.
	_eased = move_toward(_eased, wanted, delta / stats.snap_time)
	if absf(wanted) <= stats.safe_steer:
		_thrown_in = 0.0
	else:
		_thrown_in = maxf(_thrown_in, smoothstep(0.25, 0.75, absf(wanted - _eased)))
	if wanted * _weight < 0.0:
		_weight = move_toward(_weight, 0.0, delta / stats.turn_stop_time)
	else:
		var building := absf(wanted) > absf(_weight)
		_weight = move_toward(_weight, wanted, delta / (stats.turn_build_time if building else stats.turn_stop_time))
	return _weight


## Ground slows a ship down bit by bit, and road gives that speed back the same way.
func _touch_ground(delta: float) -> void:
	if s != _here_s or layout != _here_on:
		_look_here()
	var share := 0.0 if airborne else _here_ground
	if share > 0.0:
		var kind := Scenery.kind_on(layout.lap(), s)
		if kind != _feel_of:
			_feel_of = kind
			feel = Scenery.feel_of(kind)
			if feel:
				_ground_speed = stats.get(feel + "_speed")
	_traction = lerpf(1.0, stats.get(feel + "_traction"), share) if feel and share > 0.0 else 1.0
	_bogged = move_toward(_bogged, share if feel else 0.0, delta / stats.ground_time)
	var was := _on_strip
	_on_strip = smoothstep(Track.ROAD_HALF_WIDTH - 2.0, Track.ROAD_HALF_WIDTH + 4.0, absf(x)) if not airborne and absf(x) > Track.ROAD_HALF_WIDTH - 2.0 and _here_venue and layout.strip_at(s, x).x > 0.0 else 0.0
	if _on_strip >= 0.5 and was < 0.5:
		went_onto_strip.emit()


## How much a ship ahead helps, 0 to 1. On sand there is only its dust.
func helped() -> float:
	return tow * (1.0 - _bogged) if feel == "sand" else tow


## How deep the ship is in the dust of the one ahead, 0 to 1.
func dusty() -> float:
	return tow * _bogged if feel == "sand" else 0.0


## A hard turn at high speed pulls the ship to the side. More than it can hold, and it
## lies right over and slides wide, gently at first and then quicker and quicker, and
## sooner if the stick was thrown over. It can be steered all the while, until that has
## gone on for too long: then it spins. A ship that strafes never slides. Drifting,
## boosting and a banked road help, and so do turning less and slowing down.
func _strain(delta: float) -> void:
	if _loose > 0.0:
		strain = 1.0
		return
	var way := signf(_yaw_rate)
	# It takes both a hard turn and a high speed, however hard the pull.
	var over := clampf((absf(turn_input) - stats.safe_steer) * 10.0, 0.0, 1.0) * clampf((velocity.length() / stats.balance_speed - stats.slide_above) * 20.0, 0.0, 1.0)
	if over > 0.0:
		var banked := pow(maxf(-layout.lean_at(s, x) * way * cos(heading), 0.0), stats.bank_late)
		var held_on := stats.hold * (1.0 + _drift * stats.drift_hold + float(boosting) * stats.boost_hold + banked * stats.bank_hold)
		over *= absf(_yaw_rate) * speed() / held_on - 1.0
	if over <= 0.0 or _strafe_build != 0.0 or airborne or finished:
		_slip = 0.0
		_slid = maxf(_slid - delta, 0.0)
		strain = maxf(strain - stats.slip_recover * delta, 0.0)
		return
	_slip = minf(_slip + over * stats.slip_build * (1.0 + _thrown_in * stats.snap_slip) * delta, stats.most_slip)
	strain = minf(strain + _slip * delta, 1.0)
	# The further into the slide, the more it counts.
	_slid += sliding() * delta
	if _slid >= stats.spin_after:
		spin(way)


## Slid for too long: it goes round once, out of anybody's hands, on the way it was going.
func spin(way: float) -> void:
	_loose = stats.spin_time
	_loose_way = way
	_slid = 0.0
	_slip = 0.0


## How much of its hold the ship has lost by now, from 0 to 1.
func sliding() -> float:
	return smoothstep(SLIDES_FROM, 1.0, strain)


## How quickly it turns at full steering, without the nose: more the slower it is.
func turning() -> float:
	return lerpf(stats.steer_rate, stats.drift_steer_rate, _drift) * (1.0 + stats.slow_turn * (1.0 - smoothstep(stats.pivot_below, stats.fast_speed, velocity.length())))


func _steer(steer: float, delta: float) -> void:
	var rate := turning() * (1.0 + _trim * stats.trim_turn)
	# Nearly stopped, it swings round on the spot.
	rate = lerpf(maxf(stats.pivot_rate, rate), rate, clampf(velocity.length() / stats.pivot_below, 0.0, 1.0))
	_yaw_rate = lerpf(_yaw_rate, steer * rate, 1.0 - exp(-stats.steer_response * delta))
	heading = wrapf(heading + _yaw_rate * delta, -PI, PI)
	if _loose > 0.0:
		# It comes out of a spin pointing the way it goes.
		heading = wrapf(lerp_angle(heading, velocity.angle(), 1.0 - exp(-4.0 * delta)), -PI, PI)


## The nearest way straight along the track: ahead, or back where it came from.
func _along() -> float:
	return 0.0 if absf(heading) <= PI / 2.0 else signf(heading) * PI


## Sideways speed across the track from strafing. Facing back, left is right.
func _aside() -> float:
	return _strafe * cos(heading)


## How steeply the road climbs the way the ship is facing, in radians.
func _climb_ahead() -> float:
	return layout.climb_at(s) * cos(heading)


## Where the walls stop the ship. Turned right across the road it is longer.
func _wall_limit() -> float:
	return _edge_here() - half_wide + WING_GRACE - maxf(long * 0.5 - half_wide, 0.0) * smoothstep(0.6, 1.0, absf(sin(heading)))


## One airbrake moves the ship straight sideways without turning it.
func _slide(input: float, delta: float) -> void:
	# After hitting a wall, that side is off until the button is let go, so
	# holding it doesn't hammer the ship against the wall.
	if input * _blocked_side <= 0.0:
		_blocked_side = 0.0
	var target := 0.0 if _blocked_side != 0.0 else input
	# Swapping sides stops the old strafe first, at the quicker rate.
	var building := target * _strafe_build >= 0.0 and absf(target) > absf(_strafe_build)
	_strafe_build = move_toward(_strafe_build, target, delta / (stats.strafe_build_time if building else stats.strafe_stop_time))
	_strafe = signf(_strafe_build) * smoothstep(0.0, 1.0, absf(_strafe_build)) * stats.strafe_speed


## Speed gained per second at full throttle, before air resistance. Strong off the
## line. Past `punch_until` the engine runs at full power, which pushes less the
## faster it goes, and is worn down by the air until the two balance out.
func _engine_push(pace: float) -> float:
	var full_power := stats.air_drag * pow(stats.balance_speed, 3.0) / maxf(pace * stats.fast_speed, 1.0)
	return lerpf(stats.thrust * (1.0 - pace), full_power, smoothstep(stats.punch_until, stats.punch_until + 0.05, pace))


## Part of the speed that braking took comes back quickly, once the brakes are off and
## the engines on. Returns how much of it does now.
func _after_braking(pace: float, braking: bool, throttle: float, delta: float) -> float:
	if braking:
		if not _braking:
			_before_brake = maxf(_before_brake, pace)
			_brake_from = pace
			_brake_kept = _brake_owes
		_brake_owes = _brake_kept + maxf(_brake_from - pace, 0.0) * stats.brake_back
	_braking = braking
	if braking or _brake_owes <= 0.0:
		return 0.0
	_brake_owes = minf(_brake_owes, _before_brake - pace)
	var now := clampf(_brake_owes, 0.0, stats.brake_back_push * throttle * delta)
	_brake_owes -= now
	if _brake_owes <= 0.0:
		_brake_owes = 0.0
		_before_brake = 0.0
	return now


## Keeps count of what a drift costs. Once it is let go of, a share of that comes back the way it
## does after braking, and never makes the ship faster than it was when the drift began.
func _end_drift(pace: float, delta: float) -> void:
	if controls.drift:
		if _before_drift <= 0.0:
			_before_drift = pace
			_drift_cost = 0.0
		_drift_cost += pace * absf(turn_input) * _drift * stats.drift_drag * delta
	elif _before_drift > 0.0:
		if _drift_cost > 0.0 and _before_drift > pace:
			_before_brake = _before_drift
			_brake_owes = minf(_brake_owes + _drift_cost * stats.drift_back, _before_drift - pace)
		_before_drift = 0.0


## One airbrake slows the ship a little. Both together are a drift, which has a drag of
## its own.
func _push(throttle: float, brake: float, left: float, right: float, delta: float) -> void:
	var one := absf(right - left)
	# In the ship's own directions: x forward, y to its right.
	var own := velocity.rotated(-heading)
	var kept := (1.0 - (1.0 - _ground_speed) * _bogged) * (1.0 - stats.dust_loss * dusty())
	own.x *= kept / _kept
	_kept = kept
	# What it would do on road. The engines and the air go by that, so it settles there.
	var free := own.x / kept
	var pace := free / stats.fast_speed
	if s != _here_s or layout != _here_on:
		_look_here()
	var road := _here.basis
	var engine := _engine_push(pace) * throttle
	var push := -(stats.air_coast if airborne else stats.coast_drag) * own.x * (1.0 - throttle)
	var kick := stats.boost_thrust * minf(pow(maxf(pace / stats.boost_reach, 0.1), -8.0), 1.0) if boosting else 0.0
	_push_up = 0.0
	if airborne:
		# The engine pushes where the nose points, and so does the air on the hull.
		var tilt := clampf(nose_tilt, -FULL_TILT, FULL_TILT)
		_push_up = (engine + kick) * sin(tilt)
		engine *= cos(tilt)
		kick *= cos(tilt)
		push -= stats.air_push * sin(tilt)
	push += engine
	push -= stats.air_drag * free * free * (1.0 - stats.tow * helped())
	push -= _trim * stats.trim_push * pace * pace
	# Forward is -Z, so this is how steeply the road climbs.
	var up := layout.up_at(position)
	push -= stats.gravity * -road.z.dot(up) * cos(heading)
	var on_side := smoothstep(0.87, 1.0, absf(road.x.dot(up)))
	if on_side > 0.0:
		push += stats.bank_push * on_side * smoothstep(0.0, 0.002, layout.pitch_curve(s) * layout.big) * throttle
	own.x += push * delta
	if boosting:
		own.x += kick * delta
		_boosted += kick * delta
	else:
		var faded := _boosted * (1.0 - exp(-stats.boost_fade * delta))
		own.x -= faded
		_boosted -= faded
	_end_drift(own.x, delta)
	own.x -= own.x * (absf(turn_input) * (stats.turn_drag + _drift * stats.drift_drag) + one * stats.airbrake_drag) * delta
	var slid := sliding() if strain > 0.0 else 0.0
	own.x -= own.x * slid * stats.slide_drag * delta
	own.x -= maxf(own.x - stats.balance_speed * stats.strip_speed, 0.0) * stats.strip_drag * _on_strip * delta
	own.x = maxf(own.x - brake * stats.brake_force * delta, 0.0)
	own.x += _after_braking(own.x, brake > 0.1, throttle, delta)
	_boosted = clampf(_boosted, 0.0, maxf(own.x - stats.fast_speed * stats.punch_until, 0.0))
	# Grip swings the slide round to where the nose points, keeping most of the speed.
	var before := own.length()
	var grip := lerpf(stats.grip, stats.drift_grip, _drift)
	var straightened := own.y * (1.0 - exp(-lerpf(grip, minf(stats.slide_grip, grip), slid) * delta))
	if _traction < 1.0:
		# Ground only gives it a share of the pull a hard turn needs, and the ship keeps
		# going the old way with the rest. A gentle turn needs less than there is.
		var most := maxf(stats.hold, absf(_yaw_rate) * own.x) * _traction * delta
		straightened = clampf(straightened, -most, most)
	own.y -= straightened
	if own.x > 1.0:
		own.x = lerpf(own.x, sqrt(maxf(before * before - own.y * own.y, 0.0)), stats.turn_speed_kept)
	velocity = own.rotated(heading)


func _move(delta: float) -> void:
	if s != _here_s or layout != _here_on:
		_look_here()
	var curve := layout.turn_curve(s)
	var inside := 1.0 - curve * x
	if _here_closed > 0.0:
		var bend := layout.bend_at(s, x)
		curve = bend.x
		inside = bend.y
	else:
		# Rounded as layout.bend_at() does by giving a Vector2.
		var bend := Vector2(curve, inside)
		curve = bend.x
		inside = bend.y
	var step := velocity.x * layout.big / maxf(inside, 0.3) * delta
	# The road turns under the ship, so holding straight means drifting wide.
	heading -= curve * step
	velocity = velocity.rotated(-curve * step)
	var was := absf(x)
	x += (velocity.y + _aside()) * delta
	if _advance(step):
		lap += 1
		# Boost is for whoever has a lap behind them. The engines flare up as it opens.
		if lap > 1 and not boost_ready:
			_burst = maxf(_burst, BOOST_FLARES)
		boost_ready = lap > 1 or boost_at_once
		lap_line_crossed.emit()
	if s != _here_s or layout != _here_on:
		_look_here()
	if _here_closed > 0.0:
		_ride_round(delta)
		return
	var seam := layout.seam_at(s, x)
	var over_gap := _here_gap != Vector2.ZERO
	if absf(x) > seam + 0.2 and not over_gap:
		_change_road()
		_look_here()
		seam = layout.seam_at(s, x)
	var over_walls := airborne and (lift > WALL_TOP or over_gap)
	var limit := _wall_limit()
	if not layout.flats.is_empty() and not finished:
		# With a pilot too, who may have taken it over on the wrong road.
		strayed = strayed and not _is_back()
		strayed_for = strayed_for + delta if strayed else 0.0
		# Where the lap crosses itself on the flat, the way onto the other road is open.
		if pilot == null and layout.flat_through(s, x):
			if absf(x) > Track.ROAD_HALF_WIDTH:
				_stray()
			_wall = clampf(absf(x), limit, Track.ROAD_HALF_WIDTH + LANDING_SLACK)
			return
	var strip := layout.strip_at(s, x) if _here_venue else Vector4.ZERO
	var drops := strip.x > 0.0 and strip.z == 0.0
	if over_walls or _open_here() or seam < Track.ROAD_HALF_WIDTH or drops:
		_wall = clampf(absf(x), limit, _edge_here() + LANDING_SLACK)
		return
	if strip.x > 0.0:
		# The wall is out past the strip.
		_wall = limit
		was = minf(was, _wall)
		if strip.w > 0.0 and absf(x) > _wall:
			# Where the strip ends, the wall across it only leads the ship back onto the road.
			x = signf(x) * _wall
			velocity.y = signf(x) * minf(velocity.y * signf(x), 0.0)
			velocity.x -= velocity.x * stats.scrape_drag * delta
			return
	_wall = move_toward(_wall, limit, 40.0 * delta)
	# From further out it is already on the wrong side of the wall.
	if absf(x) > _wall and was < _wall + 0.5:
		var side := signf(x)
		x = side * _wall
		var impact := (velocity.y + _aside()) * side
		if impact > 0.0:
			if _aside() * side > 0.0:
				_blocked_side = signf(_strafe)
				_strafe = 0.0
				_strafe_build = 0.0
			velocity.y = -side * impact * stats.wall_bounce
			# Slow enough to swing round, it may point at the wall for that.
			if sin(heading) * side > 0.0 and speed() > stats.pivot_below:
				heading = lerpf(_along(), heading, 0.6)
			# Below this it is only leaning on the wall, which counts as scraping.
			if impact > 2.0:
				velocity.x *= 1.0 - minf(impact * stats.wall_speed_loss, stats.most_wall_loss)
				hit_wall.emit(impact)
				take_hit(impact)
				_spared = WALL_SPARES
				if not alive:
					return
		# Scraping wears energy down but can't kill. A finished ship loses none.
		if not finished:
			energy = maxf(energy - stats.scrape_damage * delta, minf(energy, EMPTY))
			harmed += stats.scrape_damage * delta
		velocity.x -= velocity.x * stats.scrape_drag * delta


## In a pipe there are no walls to hit: a ship goes all the way round. Where the pipe opens
## up into road again its edges come down, and bring the ship with them.
func _ride_round(delta: float) -> void:
	_off_edge = 0.0
	if layout.goes_round(s):
		x = layout.across(s, 0.0, x)
		return
	var limit := _wall_limit()
	_wall = limit
	var side := signf(x)
	if absf(x) > limit:
		x = side * maxf(limit, absf(x) - 260.0 * delta)
		velocity.y = side * minf(velocity.y * side, 0.0)


# --- A ship flown on somebody else's computer ---

## Where it was `age` seconds ago, as OnlineRacers has it. It is put where it must be by
## now, and drawn easing over from where it was thought to be.
func follow(there: Dictionary, age: float) -> void:
	var seen := transform
	# Only for whoever has to take it over in the middle of a jump.
	_rise = clampf((there.h - h) / maxf(_unheard, 0.02), -60.0, 60.0) if airborne else 0.0
	layout = there.road
	s = clampf(there.s, 0.0, layout.length - 0.01)
	x = clampf(there.x, -TOO_FAR_OUT, TOO_FAR_OUT)
	h = clampf(there.h, -MOST_DIVE - 5.0, 60.0)
	heading = there.heading
	velocity = Vector2(clampf(there.along, -600.0, 600.0), clampf(there.across, -300.0, 300.0))
	energy = there.energy * stats.max_energy
	lap = there.lap
	_raced = there.raced
	var flags: int = there.flags
	boosting = flags & OnlineRacers.BOOSTING
	airborne = flags & OnlineRacers.AIRBORNE
	recharging = flags & OnlineRacers.RECHARGING
	critical = flags & OnlineRacers.CRITICAL and not finished
	strayed = flags & OnlineRacers.STRAYED
	if strayed:
		# For whoever has to take it over. How far it says it has raced is where the crossing
		# begins that it left the lap at.
		_left_raced = _raced
		var flat := layout.lap().flat_at(_raced + 1.0)
		if not flat.is_empty():
			_left_at = flat.at
			_left_reach = flat.reach
	controls.throttle = float(flags & OnlineRacers.THROTTLE != 0)
	controls.drift = flags & OnlineRacers.DRIFTING
	strain = 1.0 if flags & OnlineRacers.SLIDING else 0.0
	var spinning := flags & OnlineRacers.SPINNING != 0
	if spinning and not _spins_there:
		_loose_way = signf(turn_input) if turn_input != 0.0 else 1.0
		_loose = stats.spin_time
	_spins_there = spinning
	nose_tilt = there.tilt
	turn_input = there.turn
	_yaw_rate = turn_input
	_strafe = there.strafe * stats.strafe_speed
	_unheard = 0.0
	_glide(age)
	var now := layout.under(s, x) * Transform3D(Basis(Vector3.UP, -heading), Vector3(0.0, h, 0.0))
	_apart = seen.origin - now.origin
	_turned = clampf((-seen.basis.z).signed_angle_to(-now.basis.z, now.basis.y), -1.0, 1.0)
	if _apart.length() > 80.0:
		_apart = Vector3.ZERO
		_turned = 0.0


## Whoever flew it has left, so from here on this computer does.
func take_over() -> void:
	remote = false
	velocity.y -= _aside()
	boost_ready = lap > 1
	_climb = 0.0
	nose = _climb_ahead() + nose_tilt
	# Over a gap this makes it look at the jump it is in, without starting it again.
	_gap = Vector2.ZERO
	if airborne:
		lift = h - stats.hover_height
		h -= lift


## Along the road as it was going, to the side too.
func _glide(seconds: float) -> void:
	seconds *= RUSH
	var step := velocity.x * layout.big / maxf(layout.bend_at(s, x).y, 0.3) * seconds
	var was := absf(x)
	x += velocity.y * seconds
	if layout.in_pipe(s):
		x = layout.across(s, 0.0, x) if layout.goes_round(s) else clampf(x, -layout.half_width(s), layout.half_width(s))
	elif not layout.open_at(s) and not airborne:
		var wall := maxf(was, layout.edge_at(s, x) - half_wide + WING_GRACE)
		x = clampf(x, -wall, wall)
	_advance(step)
	_raced += step


func _carry_on(delta: float) -> void:
	_unheard += delta
	if held:
		velocity = Vector2.ZERO
	elif _unheard > 0.7 and not Net.is_getting_back():
		# Its player's connection hangs. With this one's own gone, they all race on.
		velocity *= exp(-1.5 * delta)
	_glide(delta)
	_drift = lerpf(_drift, float(controls.drift), 1.0 - exp(-stats.drift_response * delta))
	_loose = maxf(_loose - delta, 0.0)
	_apart *= exp(-9.0 * delta)
	_turned *= exp(-9.0 * delta)
	_place(delta)
	position += _apart
	rotate(basis.y.normalized(), -_turned)
	_animate_flames(controls.throttle, delta)
	_kick_up()
	_smoke.emitting = critical


## It went off the road there, so it falls here too.
func fall_there(speed: Vector3, clear: bool) -> void:
	if not alive:
		return
	_fall(clear)
	fall_velocity = speed


func _note_loss() -> void:
	_lost_raced = raced()
	_lost_at = fposmod(_left_at - _left_reach, layout.lap().length) if strayed else lap_s()
	_lost_owed = _owed


## Where on the lap it was lost.
func lost_at() -> float:
	return _lost_at


## The same from whoever flew it.
func lose_there(at: float, far: float) -> void:
	_lost_at = at
	_lost_raced = far
	_raced = far


## After a wreck: on the lap again, in the middle of the road with half a bar, and for a
## moment nothing can harm it.
func come_back(at: float) -> void:
	var was := [lap, _lost_owed, harmed]
	var spot := layout.lap().back_on(at)
	reset(spot.x)
	energy = stats.max_energy * BACK_WITH
	lap = was[0]
	_owed = was[1]
	harmed = was[2]
	_raced = (lap - 1 - _owed) * layout.length + s
	boost_ready = boost_at_once or lap > 1
	velocity.x = spot.y
	_grace_left = BACK_SAFE
	reset_physics_interpolation()


## It is gone there. Here it may have blown up already, at the end of its fall.
func end_there(speed: Vector3) -> void:
	if not visible or not alive and not fell:
		return
	alive = false
	boosting = false
	recharging = false
	critical = false
	_fall_left = 0.0
	visible = false
	_smoke.emitting = false
	_fire.emitting = false
	_coast = velocity.x * 0.75
	velocity = Vector2.ZERO
	died.emit(speed)


## Moves along the road, from a path back onto the lap at either end. True if that
## finished a lap: over the start line, and not just after backing over it.
func _advance(step: float) -> bool:
	s += step
	if layout.parent:
		if s >= 0.0 and s < layout.length:
			return false
		s += layout.from_s if s < 0.0 else layout.to_s - layout.length
		layout = layout.parent
	if s < 0.0:
		s += layout.length
		_owed += 1
	elif s >= layout.length:
		s -= layout.length
		_owed -= 1
		if _owed < 0:
			_owed = 0
			# Not for a ship that came the wrong way round.
			return not strayed
	return false


## Goes over to the path beside this one, if that is nearer.
func _change_road() -> void:
	var next := layout.neighbour(s, x)
	if not next.is_empty():
		_go_over(next)


## Over the edge of the road in a flat crossing, and on to the road that crosses.
func _stray() -> void:
	var flat := layout.flat_at(s)
	var there := layout.across_flat(s, x)
	if not strayed:
		# It stays where the crossing begins, as far as the race goes.
		_left_raced = (lap - 1 - _owed) * layout.length + flat.at - flat.reach
		_left_at = flat.at
		_left_reach = flat.reach
		strayed = true
	_go_over({"road": layout, "s": there.x, "x": there.y})


## Whether a ship that strayed is where it left the lap again, going along it.
func _is_back() -> bool:
	var ahead := wrapf(s - _left_at, -layout.length / 2.0, layout.length / 2.0)
	return not layout.parent and velocity.x > 1.0 and ahead > -_left_reach and ahead < _left_reach + 60.0


## Carries on from a spot on another road, {road, s, x}, as it is going.
func _go_over(next: Dictionary) -> void:
	var here := layout.frame_at(s).basis
	var there: Basis = next.road.frame_at(next.s).basis
	var ahead := here * Vector3(sin(heading), 0.0, -cos(heading))
	var turned := wrapf(atan2(ahead.dot(there.x), -ahead.dot(there.z)) - heading, -PI, PI)
	changed_road.emit(next.x - x, turned)
	layout = next.road
	s = next.s
	x = next.x
	heading = wrapf(heading + turned, -PI, PI)
	velocity = velocity.rotated(turned)


## Off the ramp, the ship is thrown across the gap, and flies on from there. The
## nose and the throttle decide whether it climbs away from that line or sinks
## under it, and what that does to its speed (see _push). If it is too slow for the
## jump it falls short of the landing, and it hits the edge of it if it dives too long.
## Too fast or too high, and it overshoots the landing. How well it touches down
## decides how much speed that costs.
func _fly(tilt: float, throttle: float, delta: float) -> void:
	if s != _here_s or layout != _here_on:
		_look_here()
	var gap := _here_gap
	var over_gap := gap != Vector2.ZERO
	if over_gap and (not airborne or gap != _gap):
		_gap = gap
		_take_off()
	if not airborne:
		nose_tilt = lerpf(nose_tilt, 0.0, 1.0 - exp(-12.0 * delta))
		return
	_nose_speed = lerpf(_nose_speed, tilt * stats.nose_rate, 1.0 - exp(-stats.nose_response * delta))
	nose = clampf(nose + _nose_speed * delta, -1.2, 1.2)
	nose_tilt = nose - _climb_ahead()
	if over_gap:
		_keep_speed(tilt, throttle, delta)
	_float(over_gap, throttle, delta)
	if over_gap:
		if not _told and _comes_short():
			_told = true
			comes_short.emit()
		if lift < -MOST_DIVE - EDGE:
			_fall()
	elif lift < -EDGE and not finished:
		# Right into the edge of the landing, or past the end of it.
		_fall()
		if absf(x) <= layout.edge_at(s, x) + LANDING_SLACK:
			_fall_left = 0.0
			_explode()
	elif lift <= 0.0:
		_land()


func _take_off() -> void:
	_way = -1.0 if velocity.x < 0.0 else 1.0
	_jump_speed = layout.jump_speed(s)
	_told = false
	_too_slow = absf(velocity.x) < (STAIR_SLOW if layout.on_stairs(s) else _jump_speed) and not finished
	_jump_speed = minf(_jump_speed, maxf(absf(velocity.x), 5.0))
	_roof_in = INF
	for step in range(0, int(_gap.y - _gap.x + 600.0 * layout.big), 20):
		if layout.piece_at(s + step * _way).get("tunnel", false):
			_roof_in = step / layout.big
			break
	if airborne:
		# Still in the air from the jump before.
		return
	airborne = true
	lift = 0.0
	_rise = STAIR_HOP if stats.stair_fall > 0.0 and layout.on_stairs(s) and _way > 0.0 else 0.0
	nose = _climb_ahead() + _trim * deg_to_rad(stats.trim_angle)
	_nose_speed = 0.0
	took_off.emit()


## On the throttle the ship keeps the speed the jump takes. Letting go of it, or holding
## the nose up, can cost it that.
func _keep_speed(tilt: float, throttle: float, delta: float) -> void:
	var along := velocity.x * _way
	if along < _jump_speed:
		var loses := (stats.coast_drag + stats.air_coast) * _jump_speed * (1.0 - throttle)
		if tilt > 0.0 and nose_tilt > 0.0:
			loses += stats.air_push * sin(minf(nose_tilt, FULL_TILT))
		_jump_speed = maxf(along, _jump_speed - loses * delta)
		velocity.x = _jump_speed * _way


## Metres to the edge of the landing, as the ship reads them.
func _to_landing() -> float:
	return (_gap.y - s if _way > 0.0 else s - _gap.x) / layout.big


## How far the nose points below the slope of the landing, in radians.
func _under_landing() -> float:
	return layout.climb_at(_gap.y + 2.0 if _way > 0.0 else _gap.x - 2.0) * _way - nose


## Whether it is clear that the ship comes in too low: it was too slow and is well on its
## way, or it dived and there is no time left to line up the nose and come back up.
func _comes_short() -> bool:
	if finished or layout.on_stairs(s) and not _too_slow:
		return false
	if _too_slow:
		return _to_landing() < (_gap.y - _gap.x) / layout.big * (1.0 - stats.short_fall)
	var needs := (-EDGE - lift) / COMES_UP + maxf(_under_landing() - LINED_UP, 0.0) / stats.nose_rate
	return lift < -EDGE and _to_landing() / maxf(absf(velocity.x), 10.0) < needs


## Whether it is in the air between two of some stairs, falling by itself.
func falls_down_stairs() -> bool:
	return airborne and stats.stair_fall > 0.0 and layout.on_stairs(s) and layout.piece_at(s).get("fall", 0.0) > 0.0


## Up or down from the way the ship was thrown, or from the road once it is past
## the gap.
func _float(over_gap: bool, throttle: float, delta: float) -> void:
	var along := maxf(absf(velocity.x), 10.0)
	var tilt := sin(clampf(nose_tilt, -FULL_TILT, FULL_TILT))
	var push := minf(_push_up, stats.air_lift) + stats.air_lift * pow(along / stats.fast_speed, 2.0) * (tilt - _rise / along)
	push -= stats.air_sink * (1.0 - throttle)
	# What its speed does to it where the road below, or the throw, bends.
	var bend := layout.pitch_curve(s) * layout.big
	var safe := finished or layout.on_stairs(s) and not _too_slow
	var short := 0.0 if safe or not over_gap else maxf(pow(layout.jump_speed(s), 2.0) - along * along, 0.0)
	if falls_down_stairs():
		# It falls by itself, whatever way the line between two steps goes.
		push -= stats.stair_fall + bend * along * along
	elif over_gap:
		push += absf(bend) * maxf(along * along - stats.overshoot_speed * stats.overshoot_speed, 0.0)
		if short > 0.0:
			# Too slow for its line, it falls away from it, and the nose can't hold it up.
			push = minf(push, 0.0) - absf(bend) * short
	else:
		# The nose can stretch a landing, but not hold the ship up for good.
		push = minf(push, stats.air_fall * 0.5) - stats.air_fall - clampf(bend * along * along, -stats.air_fall * 0.3, 200.0)
	_rise += push * delta
	_roof_in -= along * delta
	_rise = minf(_rise, (minf(MOST_LIFT, (_roof_in - along * EASE_OFF) * 0.16) - lift) / EASE_OFF)
	if over_gap:
		var left := maxf(_to_landing() - along * EASE_OFF, 0.0)
		if safe:
			# It can't fly into the edge of the landing.
			_rise = maxf(_rise, (-minf(MOST_DIVE, left * 0.1) - lift) / EASE_OFF)
		elif short == 0.0:
			var lowest := minf(MOST_DIVE, left / along * COMES_UP) if _under_landing() < LINED_UP else MOST_DIVE
			_rise = maxf(_rise, minf((-lowest - lift) / EASE_OFF, COMES_UP))
		if _too_slow:
			_rise = minf(_rise, (-SHORT_BY * pow(1.0 - left * layout.big / (_gap.y - _gap.x), 2.0) - lift) / EASE_OFF)
	lift += _rise * delta


func _land() -> void:
	airborne = false
	h = maxf(h + lift, minf(h, 0.7))
	lift = 0.0
	if absf(x) > layout.edge_at(s, x) + LANDING_SLACK:
		# Missed the road altogether.
		_off_edge = stats.edge_grace
		return
	if layout.on_stairs(s):
		# Only a fall onto the road below, which costs nothing.
		_climb -= 14.0
		dropped.emit()
		return
	var miss := rad_to_deg(absf(nose - _climb_ahead()))
	var cost := _landing_cost(miss)
	var lost := cost.x
	velocity.x *= 1.0 - lost
	if cost.y > 0.0 and not finished:
		energy -= cost.y
		harmed += cost.y
		if energy <= 0.0:
			# Like a hit: it takes another one after this to end the race.
			energy = 0.0
			critical = true
	_climb -= 6.0 + miss * 0.5
	if lost == 0.0 and _gets_push():
		velocity.x += PERFECT_PUSH
		_boosted += PERFECT_PUSH
	landed.emit(lost)


## Like boost, the push of a perfect landing is only for whoever has a lap behind them. And
## a row of jumps is laid out for the speed that ships have without it.
func _gets_push() -> bool:
	if PERFECT_PUSH <= 0.0 or not boost_ready or finished or velocity.x <= 0.0:
		return false
	for ahead in range(0, int(PUSH_CLEAR), 25):
		var road := layout
		var there := s + ahead
		if road.parent and there >= road.length:
			there += road.to_s - road.length
			road = road.parent
		if road.gap_at(there) != Vector2.ZERO:
			return false
	return true


## What landing this many degrees off costs: the share of speed, and the energy.
func _landing_cost(miss: float) -> Vector2:
	var before := Vector3(stats.perfect_angle, 0.0, 0.0)
	for step in stats.landing_costs:
		if miss < step.x:
			var cost := before.lerp(step, clampf(inverse_lerp(before.x, step.x, miss), 0.0, 1.0))
			return Vector2(cost.y, cost.z if before.z > 0.0 else 0.0)
		before = step
	return Vector2(before.y, before.z)


## Whether there is no saving the ship: too far out over a gap, past the end of a
## wall, or off the edge for longer than the moment it gets to steer back.
func _lost(delta: float) -> bool:
	if s != _here_s or layout != _here_on:
		_look_here()
	if _here_closed > 0.0 and not airborne:
		return false
	if finished:
		# Its race is over, and nothing takes it off the road any more.
		var wall := layout.edge_at(s, x) - HALF_WIDTH + WING_GRACE
		if absf(x) > wall:
			x = clampf(x, -wall, wall)
			velocity.y = 0.0
		_off_edge = 0.0
		return false
	if airborne:
		return absf(x) > TOO_FAR_OUT
	if absf(x) <= _edge_here():
		_off_edge = 0.0
		return false
	if _off_edge == 0.0:
		went_over_edge.emit()
	_off_edge += delta
	var strip := layout.strip_at(s, x)
	var drops := strip.x > 0.0 and strip.z == 0.0
	return _off_edge > stats.edge_grace or not layout.open_at(s) and not drops and absf(x) > _wall


## Not `clear` if nobody could tell yet that it would.
func _fall(clear := true) -> void:
	_note_loss()
	alive = false
	fell = true
	boosting = false
	recharging = false
	critical = false
	airborne = false
	lift = 0.0
	turn_input = 0.0
	_fall_left = LONGEST_FALL
	var frame := layout.frame_at(s)
	var short := layout.gap_at(s) != Vector2.ZERO and not layout.on_stairs(s) and absf(x) < TOO_FAR_OUT
	_falls_like = SHORT_FALL * layout.gravity() if short else 1.0
	fall_velocity = frame.basis.x * (velocity.y + _aside()) - frame.basis.z * velocity.x * layout.big + frame.basis.y * _rise
	started_falling.emit(clear)


## Out of track space and into the world, where there is gravity after all.
func _fall_on(delta: float) -> void:
	_fall_left -= delta
	fall_velocity -= layout.lap().up_at(position) * stats.fall_gravity * _falls_like * delta
	position += fall_velocity * delta
	if _falls_like >= 1.0:
		rotate(fall_velocity.normalized(), signf(x * cos(heading)) * 1.6 * delta)
	rotate(basis.x.normalized(), -0.9 * _falls_like * delta)
	if _hit_scenery() or _fall_left <= 0.0 or ground.is_valid() and position.y < ground.call(position) + 1.5:
		_fall_left = 0.0
		_explode()


## Whether the falling ship has flown into something beside the track. It is moved
## back out, and what is left of its speed goes off the way it bounced.
func _hit_scenery() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _hull_box
	query.transform = Transform3D(global_basis.orthonormalized(), position - global_basis.z.normalized() * middle)
	query.collision_mask = Scenery.LAYER
	var hit := get_world_3d().direct_space_state.get_rest_info(query)
	if hit.is_empty():
		return false
	position -= fall_velocity.normalized() * long * 0.5
	var out: Vector3 = hit.normal
	if out.dot(fall_velocity) > 0.0:
		out = -out
	fall_velocity = fall_velocity.bounce(out)
	return true


## Another ship ran into this one's side, or this one into theirs. `side` is where
## the other one is, 1 for the right, and `after` its new speed across the road.
## `harm` is how much more or less than usual the hit damages it, and `most` how
## much more or less than usual one hit can take at the most: see Racers. `ram` is whether one
## of the two did it on purpose.
func bump_side(side: float, impact: float, overlap: float, after: float, harm := 1.0, most := 1.0, ram := false) -> void:
	if remote:
		return
	x -= side * overlap
	if _aside() * side > 0.0:
		# Like at a wall, that side is off until the button is let go.
		_blocked_side = signf(_strafe)
		_strafe = 0.0
		_strafe_build = 0.0
	velocity.y = after - _aside()
	velocity.x *= 1.0 - minf(impact * stats.ship_speed_loss, stats.most_wall_loss)
	_bump(impact, harm, most, ram)


## Nose to tail: from here on it goes at this speed, and `aside` is added to the side.
func bump_along(speed_after: float, impact: float, harm := 1.0, most := 1.0, aside := 0.0, ram := false) -> void:
	if remote:
		return
	velocity.x = speed_after
	velocity.y += aside
	_bump(impact, harm, most, ram)


## A ship on the other road of a crossing: `push` is what that does to its speed along
## and across its own road.
func bump_across(push: Vector2, impact: float, most := 1.0) -> void:
	if remote:
		return
	var before := velocity.x
	velocity += push
	# Even that never stops it dead.
	velocity.x = maxf(velocity.x, before * (1.0 - stats.most_wall_loss))
	_bump(impact, 1.0, most, true)


## Something on the road that isn't a ship: `way` is the side it goes past on, and `slows`
## the share of its speed that costs.
func hit_thing(way: float, impact: float, slows: float) -> void:
	if remote or finished or _grace_left > 0.0:
		return
	velocity.x *= 1.0 - slows
	velocity.y += way * impact * 0.25
	hit_wall.emit(impact)
	take_hit(impact, THING)


## The road under it is gone.
func drop_through() -> void:
	if alive and not remote and not finished:
		_fall()


## A bump costs little, and nothing right after a wall, where the pack runs into whoever lost
## their speed. A ram costs what it did, whatever the armor.
func _bump(impact: float, harm: float, most: float, ram: bool) -> void:
	if impact <= 2.0:
		return
	hit_ship.emit(impact)
	if ram:
		_take(minf(impact * harm * stats.ram_damage, stats.max_ram_damage * most))
	elif _spared <= 0.0:
		_take(minf(impact * harm * stats.bump_damage, stats.max_bump_damage * most))


## Damage from a wall, by how hard the hit was in m/s, or from something `harder` than one.
func take_hit(strength: float, harder := 1.0) -> void:
	if harder > 1.0:
		strength *= THING_SOONER
	_take(minf(strength * stats.hit_damage, stats.max_hit_damage) * harder)


## It always takes several hits: one can only do so much, a hit that empties the bar leaves
## the ship critical, and only another one after that kills it.
func _take(cost: float) -> void:
	if _grace_left > 0.0 or finished:
		return
	_grace_left = stats.hit_grace
	if critical:
		_die()
		return
	energy -= cost
	harmed += cost
	if energy <= 0.0:
		energy = 0.0
		critical = true


## The fatal hit. The ship is out of control from here and blows up shortly after.
func _die() -> void:
	_note_loss()
	alive = false
	boosting = false
	recharging = false
	turn_input = 0.0
	velocity.y += _aside()
	_strafe = 0.0
	_spin_left = SPIN_TIME * RUSH
	# Spins away from the wall it hit.
	_spin_side = -signf(x) if x != 0.0 else 1.0
	_fire.emitting = true


func _spin_out(delta: float) -> void:
	_spin_left -= delta
	velocity.y *= exp(-2.0 * delta)
	_advance(velocity.x * layout.big * delta)
	x = clampf(x + velocity.y * delta, -_wall_limit(), _wall_limit())
	heading = lerpf(heading, _along(), 1.0 - exp(-4.0 * delta))
	_place(delta)
	# One full turn, so the ship points up the road again as it goes.
	var turn := 1.0 - maxf(_spin_left, 0.0) / (SPIN_TIME * RUSH)
	_model.rotation.y -= _spin_side * TAU * turn
	_model.rotation.z -= _spin_side * sin(turn * PI) * 0.6
	_clear_road()
	if _spin_left <= 0.0:
		_explode()


func _explode() -> void:
	visible = false
	_smoke.emitting = false
	_fire.emitting = false
	var frame := layout.frame_at(s)
	var speed := frame.basis.x * velocity.y - frame.basis.z * velocity.x * layout.big
	_coast = velocity.x * 0.75
	velocity = Vector2.ZERO
	if fell:
		# Most of the speed is gone once it has hit the ground.
		speed = Vector3(fall_velocity.x, absf(fall_velocity.y) * 0.5, fall_velocity.z) * 0.4
	died.emit(speed * RUSH)


## Glides on up the road, so the camera keeps up with the flying parts.
func _follow_wreck(delta: float) -> void:
	_advance(_coast * RUSH * layout.big * delta)
	_coast *= exp(-0.9 * delta)
	x = lerpf(x, 0.0, 1.0 - exp(-2.0 * delta))
	_place(delta)


## Sand, snow or water flies up behind it where the road is ground. It keeps most of the
## ship's speed, or none of it would be seen from behind.
func _kick_up() -> void:
	var beside := _on_strip > 0.5
	if s != _here_s or layout != _here_on:
		_look_here()
	var on := (_here_ground > 0.35 or beside) and not airborne and velocity.x > 50.0
	if on:
		var kind := Venue.at(layout, s, -1 if x < 0.0 else 1).ground as String if beside else Scenery.kind_on(layout.lap(), s)
		if kind != _sprays:
			_sprays = kind
			if _spray:
				_spray.queue_free()
			var made := {"color": Venue.GROUNDS[kind][1], "liquid": false} if beside else Scenery.ground_road(kind)
			# Water is lighter in the air, and mud stays mud.
			_spray = Smoke.spray((made.color as Color).lerp(Color.WHITE, 0.05 + 0.6 * (made.color as Color).v if made.liquid else 0.12), made.liquid)
			_spray.position = Vector3(0.0, -0.9, LENGTH * 0.3)
			add_child(_spray)
			if _dust:
				_dust.queue_free()
				_dust = null
			if not beside and Scenery.feel_of(kind) == "sand":
				_dust_tint = (made.color as Color).lerp(Color.WHITE, 0.25)
				_dust = Smoke.dust(_dust_tint)
				_dust.position = Vector3(0.0, -0.5, LENGTH * 0.6)
				add_child(_dust)
		_spray.initial_velocity_min = velocity.x * RUSH * layout.big * 0.78
		_spray.initial_velocity_max = velocity.x * RUSH * layout.big * 0.93
	if _spray:
		_spray.emitting = on
	if _dust:
		_dust.emitting = on


func dust_color() -> Color:
	return _dust_tint


## The others light up the road only where other colored light is on too.
func _light_up(changed: String) -> void:
	if changed == "bounce":
		_shine.visible = Settings.of("bounce") != "off"


func _make_smoke(changed: String) -> void:
	if changed != "smoke":
		return
	# The next stretch of ground makes the spray and the dust anew.
	_sprays = ""
	if _smoke:
		_smoke.queue_free()
	_smoke = Smoke.make("trail")
	_smoke.position = Vector3(0.0, 0.4, 0.9)
	_smoke.emitting = false
	add_child(_smoke)


## Burning and smoking, whatever state it is in. For getting it ready out of sight.
func show_fire() -> void:
	_smoke.emitting = true
	_fire.emitting = true
	_air.show_at(1.0)


## Where its model is and how it is turned, leaning and all.
func seen_at() -> Transform3D:
	return _model.global_transform


## Lets what is behind it show through, flames and all: 0 is not at all, and at 1 it is gone.
func see_through(gone: float) -> void:
	for part: GeometryInstance3D in _model.find_children("*", "GeometryInstance3D", true, false):
		part.transparency = gone


func body() -> MeshInstance3D:
	return _model.find_children("*", "MeshInstance3D", true, false)[0]


## A full bar at once. That is also a whole ship again.
func refill() -> void:
	if alive:
		energy = stats.max_energy
		critical = false


## The color of the fire out of its engines.
func fire_color() -> Color:
	return _shine.light_color


## With an empty bar the ship still drives, but can't boost until it recharges.
func _update_energy(delta: float) -> void:
	if not alive:
		return
	if s != _here_s or layout != _here_on:
		_look_here()
	var piece := _here_piece
	var side := layout.recharge_of(piece)
	# A wing over the strip is enough.
	recharging = side != 0 and x * side > Track.ENERGY.x - half_wide and x * side < Track.ENERGY.y + half_wide and lift < WALL_TOP
	recharging = recharging or layout.on_roof_strip(s, x, half_wide)
	if recharging:
		energy += stats.recharge_rate * delta
		critical = false
	# Embers and the like that rain on this part of the lap. Like scraping a wall,
	# they wear the ship down but can't kill it, and they can make boosting cost more.
	var over := layout.zone_of(piece)
	if boosting:
		energy = maxf(energy - stats.boost_drain * Weather.boost_cost_of(over) * delta, minf(energy, EMPTY))
	var harm := Weather.harm_of(over) if over else 0.0
	if harm > 0.0 and not finished:
		energy = maxf(energy - harm * delta, minf(energy, EMPTY))
		harmed += harm * delta
	energy = minf(energy, stats.max_energy)


## A spring holds the ship at its height. Hills and loops never pull on it.
func _hover(delta: float) -> void:
	# Past the edge there is less and less road to push against.
	var wanted := stats.hover_height - 3.0 * pow(minf(_off_edge / stats.edge_grace, 1.0), 2.0)
	_climb += ((wanted - h) * stats.hover_spring - _climb * stats.hover_damping) * delta
	h = maxf(h + _climb * delta, minf(h, 0.7))
	if _off_edge > 0.0:
		h = minf(h, wanted + 0.2)


func _place(delta: float) -> void:
	if s != _here_s or layout != _here_on:
		_look_here()
	transform = (layout.under(s, x) if _here_closed > 0.0 or _here_venue and absf(x) > Track.ROAD_HALF_WIDTH else _here.translated_local(Vector3(x, 0.0, 0.0))) * Transform3D(Basis(Vector3.UP, -heading), Vector3(0.0, h + lift, 0.0))
	_lean = lerpf(_lean, turn_input, 1.0 - exp(-16.0 * delta))
	_swing_out(delta)
	var out := swung * DRIFT_OUT * _tail_room()
	var turned := Vector3(clampf(_climb * 0.015, -0.15, 0.15) + nose_tilt + _trim * deg_to_rad(stats.trim_angle), -_lean * 0.12 - out, -_lean * (0.5 + _slides * 0.15) - swung * DRIFT_LEAN - _strafe / stats.strafe_speed * 0.35
			- signf(x * cos(heading)) * 0.6 * minf(_off_edge / stats.edge_grace, 1.0))
	# Turned too hard, the ship lies right over into the turn, before it even slides,
	# and shivers with its tail out.
	_tail = lerpf(_tail, minf(strain * 1.8, 1.0) * signf(_yaw_rate), 1.0 - exp(-12.0 * delta))
	turned.z -= _tail * deg_to_rad(stats.slide_bank) + randf_range(-0.03, 0.03) * absf(_tail)
	turned.y -= _tail * 0.22
	if _loose > 0.0:
		turned.y -= _loose_way * TAU * smoothstep(0.0, 1.0, 1.0 - _loose / stats.spin_time)
	# All at once, as every change goes through all of its parts.
	var leans := Basis.from_euler(turned).scaled(Vector3.ONE * SIZE)
	# In a drift it turns about its nose, so that the tail goes wide.
	_model.transform = Transform3D(leans, Vector3(-sin(out) * DRIFT_NOSE, _off_road(leans), (cos(out) - 1.0) * DRIFT_NOSE))


## The tail goes out as the ship drifts, a little too far and back, and once it is let go the
## engines flare up.
func _swing_out(delta: float) -> void:
	if delta <= 0.0 or _slides == 0.0 and not controls.drift:
		return
	_let_go = 0.0 if controls.drift else _let_go + delta
	var on := _let_go < DRIFT_KEEPS
	_slides = lerpf(_slides, float(on), 1.0 - exp(-stats.drift_response * delta))
	_swings += ((_slides * clampf(_lean * 1.25, -1.0, 1.0) - swung) * DRIFT_SPRING.x - _swings * DRIFT_SPRING.y) * delta
	swung += _swings * delta
	if on:
		_lasted = _lasted + delta if absf(swung) > 0.4 else maxf(_lasted - delta, 0.0)
	else:
		if _lasted > DRIFT_FLARES and not airborne:
			_burst = maxf(_burst, 0.9)
		_lasted = 0.0
		if _slides < 0.001 and absf(swung) + absf(_swings) < 0.001:
			_slides = 0.0
			swung = 0.0
			_swings = 0.0


## How much of its swing the tail has room for before it would be in the wall, 0 to 1.
func _tail_room() -> float:
	if absf(swung) < 0.01 or _here_closed > 0.0 or _open_here():
		return 1.0
	var room := _edge_here() + x * signf(swung) + TAIL_PAST - half_wide
	return clampf(room / ((DRIFT_NOSE + long * 0.5) * sin(DRIFT_OUT)), 0.0, 1.0)


## Leaning far over, the ship rises just enough that no engine or wing goes into the
## road. Only how it looks: it drives at the height it had.
func _clear_road() -> void:
	_model.position.y = _off_road(_model.basis)


func _off_road(leans: Basis) -> float:
	if airborne and lift < 0.0 and _here_gap != Vector2.ZERO:
		# Nor under its line over a gap.
		return 0.0
	var up := leans.transposed().y
	# Most of the time it is well clear, and not even the corner of a box around it all gets there.
	if CLEAR - h - lift + _low_reach.dot(up.abs()) + 0.001 <= 0.0:
		return 0.0
	var lowest := 0.0
	for at in _low_points:
		lowest = minf(lowest, at.dot(up))
	# Past the edge there is no road to stay clear of.
	return maxf(CLEAR - h - lift - lowest, 0.0) * (1.0 - minf(_off_edge / stats.edge_grace, 1.0))


## They shoot up when more is asked of the engines, die down slower, and push the ship
## round: in a turn the outer ones burn longer, and all of them swing out.
func _animate_flames(throttle: float, delta: float) -> void:
	var wanted := maxf(2.0 if boosting else throttle * (1.0 - 0.8 * controls.brake), spool)
	_burst = _burst * exp(-5.0 * delta) + maxf(wanted - _wanted_power, 0.0) * 0.7
	_wanted_power = wanted
	_power = lerpf(_power, wanted, 1.0 - exp(-(18.0 if wanted > _power else 5.0) * delta))
	var length := 0.5 + 3.8 * minf(_power, 1.0) + 6.5 * maxf(_power - 1.0, 0.0) + 2.5 * _burst
	_step += 1
	if far_away and _step % FAR_FLAMES:
		return
	var swing := Basis.from_euler(Vector3(PI / 2.0, -turn_input * 0.16 - _strafe / stats.strafe_speed * 0.12, 0.0))
	for i in _flames.size():
		# Its side, and how wide and high it is.
		var kind := _flame_kinds[i]
		_flames[i].basis = swing * Basis.from_scale(Vector3(kind.y, length * (1.0 - 0.3 * turn_input * kind.x) * _flicker.randf_range(0.93, 1.07), kind.z))
	# Each ship sets these for itself, and only when they change.
	var glow := _power + 0.4 * _burst
	if absf(glow - _glow) > LEAST_CHANGE:
		_glow = glow
		for flame in _flames:
			ShipBuild.fire_up(flame, glow)
		_body.set_instance_shader_parameter("heat", glow)
		_shine.light_energy = (0.4 + 2.2 * _power + 1.5 * _burst) * _brighter
	var rush := smoothstep(SoundBarrier.SPEED, SoundBarrier.SPEED * SoundBarrier.LAST, real_speed())
	if absf(rush - _rush) > LEAST_CHANGE or rush != _rush and (rush == 0.0 or rush == 1.0):
		_rush = rush
		_body.set_instance_shader_parameter("rush", rush)
