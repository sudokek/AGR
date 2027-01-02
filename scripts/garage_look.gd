class_name GarageLook
extends Node
## Looking around in a place instead of going through a menu. A direction turns the player's
## eyes to the next real thing that way, and the camera goes along. What can be done stands next
## to the thing it is done to. It works in any 3D place, with that place's own camera: spots are
## in the space of the node given to start().

## Seconds the camera needs at least and at most. It can be sent on at any moment.
const QUICK := 0.34
const SLOW := 0.62
## Seconds until a held direction moves on, and between the steps from then on.
const HOLD_WAIT := 0.38
const HOLD_STEP := 0.32
## Turning the ship by hand, as the garage always did it.
const BY_MOUSE := 0.008
const BY_STICK := 3.0
## Radians for each pixel the ship is pulled, round and up or down.
const PULLS := Vector2(0.0055, 0.005)
## A ship that is let go while it turns turns on as fast as in these last seconds.
const FLING_OVER := 0.08
## The whole ship, where it is turned on a page about a part: how far the camera goes back for it (m),
## and where the ship's middle is then, right of the middle of the screen and below it, in heights of it.
const STEPS_BACK := 10.5
const STEPS_TO := Vector2(-0.3, 0.02)
## The mouse has to move this far with its button down before that is a pull and not a click.
const PULL := 7.0
## How far the mouse goes in one move at least to take over from a controller (pixels).
const NUDGE := 5.0
## A node with more meshes than this is a whole place and no thing in it.
const MOST_LIT := 90
## Swinging the camera round the ship, in spots with `swing`: how fast it comes closer where
## something is in the way and goes back where there is room (m each second), how near to the
## ship it gets (m), how fast it rises over things (radians each second), and how low and how high it goes (radians above the ship).
const CLOSER := 26.0
const FARTHER := 7.0
const NEAREST := 5.1
const OVER := 1.8
const LOWEST := -0.1
const HIGHEST := 0.85
## How far ahead of a swing it looks for things in the way (radians).
const AHEAD := 0.42
## Zooming in and out on a part: how near and how far it goes, as shares of the usual distance,
## how fast that is while a button is held (each second), a step of the wheel, and how quickly the
## camera follows.
const ZOOM := Vector2(0.7, 2.0)
## As far as it goes at a spot of a place, where the camera stands far off already.
const SPOT_ZOOM := 1.5
const ZOOMS := 0.9
const ZOOM_STEP := 0.09
const ZOOM_FOLLOWS := 9.0
## Past this distance from the ship the camera flies straight and not round it.
const ROUND := 26.0
const WAYS := {Vector2i.LEFT: "left", Vector2i.RIGHT: "right", Vector2i.UP: "up", Vector2i.DOWN: "down"}
const KEYS := {Vector2i.LEFT: KEY_A, Vector2i.RIGHT: KEY_D, Vector2i.UP: KEY_W, Vector2i.DOWN: KEY_S}

## The player looks at another spot now, or at another thing in it.
signal moved(spot: String, index: int)
## Back was pressed on the first spot, and nothing is planned for that.
signal left

## Every spot by its name. add_spot() says what is in one.
var spots := {}
## What the room itself changes about spots, by their names. It wins over what is added.
var changes := {}
## The spot that back leads to.
var home := ""
var at := ""
## Which of the spot's things is picked.
var index := 0
var camera: Camera3D
var space: Node3D
var notes: GarageNotes
## The ship that turns as spots say, and by hand. May be left out.
var ship: GarageShip
## Whether the player may turn the ship by hand here.
var by_hand := true
## Turned off while something else has the buttons, such as a page over the place.
var active := true
var hand: GarageHand
## The places next to each other along the top while there are real buttons, see CareerBar. Left
## and right go along them then.
var row: Array[String] = []
## Goes to one of those places, as (spot, index), where it takes more than go().
var visit := Callable()
## Whether what the player does is surely meant, as with a click on a button that says it.
var sure := false
## What is lit as the mouse is on it.
var _glowing: Node3D
var _glow: StandardMaterial3D
## What the camera bumps into while it is swung. Without it, it can't be.
var bumps: GarageBumps
## The view of the whole ship, as a Callable that gives its pose, and whether it is on.
var whole := Callable()
var _is_whole := false
## The camera stays in here when it is zoomed or stands further off, in the space of the spots.
## Without a size there is no limit but what it bumps into.
var walls := AABB()
## Whether every spot and every page can be zoomed, and not only those that say so.
var zooms := false
## How far it is zoomed out, as a share of the usual distance, and how much of that is there yet.
var _zoom := 1.0
var _zoomed := 1.0
## How far a part may move (m) before the camera goes along.
const BEHIND := 0.6
## How far the camera is swung round the ship and up (radians), and how much of its distance
## from there is left.
var _swing := Vector2.ZERO
var _close := 1.0
## Where the camera stood in that spot before it was swung.
var _still := Vector3.BACK
var _things: Array[Dictionary] = []
var _frames := {}
var _pose := {}
var _from := {}
var _to := {}
var _t := 1.0
var _long := QUICK
var _held := Vector2i.ZERO
var _wait := 0.0
var _press := Vector2.INF
var _pulling := false
## Whether there is no room to step back while the ship is turned. -1 before that is known.
var _tight := -1
## The last moves of a pull, each with its time and how far it turned the ship.
var _pulled := []
var _lens := CameraAttributesPractical.new()
var _before := {}


# --- What there is to look at ---

## Starts looking around with this camera. `where` is the node whose space the spots are in.
func start(new_camera: Camera3D, where: Node3D, new_notes: GarageNotes) -> void:
	camera = new_camera
	space = where
	notes = new_notes
	notes.groups.picked.connect(func(to: String) -> void:
		if hand and not is_busy():
			hand.pick_group(to))
	active = true
	_before = {"attributes": camera.attributes, "h_offset": camera.h_offset, "fov": camera.fov, "process": camera.is_processing(), "at": camera.global_transform}
	# A camera that glides by itself would pull at this one.
	camera.set_process(false)
	camera.attributes = _lens
	_lens.dof_blur_amount = 0.04
	_pose = _pose_of_camera()
	notes.start(camera, space)
	notes.clicked.connect(_on_clicked)
	notes.pointed_at.connect(_on_pointed_at)
	# Not at once: the press that changed the device may be for a button of the note.
	Prompts.device_changed.connect(retell, CONNECT_DEFERRED)
	Settings.changed.connect(_follow)
	_follow("")


## Gives the camera back to the place, where it was before start() or where it is now.
func stop(put_back := false) -> void:
	if hand:
		give_back(true)
	_leave_thing()
	notes.clear()
	notes.set_names([])
	camera.attributes = _before.attributes
	camera.h_offset = _before.h_offset
	camera.set_process(_before.process)
	if put_back:
		camera.fov = _before.fov
		camera.global_transform = _before.at
	notes.clicked.disconnect(_on_clicked)
	notes.pointed_at.disconnect(_on_pointed_at)
	Prompts.device_changed.disconnect(retell)
	Settings.changed.disconnect(_follow)
	active = false
	at = ""


## There is no setting for things out of focus. The lowest quality goes without.
func _follow(_id: String) -> void:
	_lens.dof_blur_far_enabled = Settings.of("glow")


## Adds a spot, or changes what is said about one. All of it may be left out but `eye` and `aim`:
##   name    what it is called where the player looks elsewhere: a text, or a Callable for one
##   eye, aim  where the camera stands and looks (m)
##   fov, turn, soft  how wide it sees (degrees), how the ship is turned meanwhile (radians),
##           and from how far away things are out of focus (m)
##   on_ship  whether eye and aim are about the ship, see GarageShip.nearer()
##   left, right, up, down  the spot that lies that way
##   tag     where its name hangs: a Vector3, or a Callable for one. GarageNotes.BY_STRIP puts it
##           after the line along the top, for what that line is about
##   news    a Callable for whether its name should stand out
##   count   how many things are in it: a number, or a Callable for one
##   across  whether left and right go through them (up and down if false)
##   next    a Callable (index, way) for the next thing that way, or -1. Instead of `count`
##   first   a Callable (way) for the thing the eye lands on
##   hold    seconds between two steps while a direction is held, if not HOLD_STEP
##   pose    a Callable (index) for a Dictionary with another eye, aim and so on for a thing
##   tell    a Callable (index) that writes the note with `notes`
##   select, extra, third  a Callable (index) for the first button, the second and the third
##   free    with real buttons: a Callable (index) for whether a click on the thing itself does it
##           at once, with -1 for the spot as a whole. Otherwise that click only shows it. Nothing
##           that costs money is free
##   hovers  with real buttons: true if a thing is picked as soon as the mouse is on it
##   beside  with real buttons: a Callable (index) for what a thing is called, where the others can't
##           be seen from one. Then the one before and the one after are buttons with an arrow
##   hung    with real buttons: a Callable for buttons right on the things, as GarageNotes.hang()
##           takes them. Their word is "at" with the thing's index, as in "at 2"
##   back    the spot back leads to, or a Callable. Otherwise `home`
##   strip   false to hide the line along the top there
##   spin    true if the ship may turn by itself there, for those who have that on (garage_spin)
##   far     how many times as far from `about` as `eye` the camera stands, where there is room.
##           Without the room it sees wider instead
##   zooms   true if the player may zoom in on `about` and out
##   swing   true if the right stick and the mouse move the camera round the ship there, and not
##           the ship. Needs `bumps`
##   tilts   true if up and down tilt the ship all the same where the camera swings
func add_spot(id: String, what: Dictionary) -> void:
	if not spots.has(id):
		spots[id] = {}
	spots[id].merge(what, true)
	spots[id].merge(changes.get(id, {}), true)


## Something in a spot that can be clicked: a box in the space of `node`. An index of -1 is the
## spot as a whole. `frame` is shown while the thing is picked.
func add_thing(spot: String, thing: int, node: Node3D, box: AABB, frame: Node3D = null) -> void:
	_things.append({"spot": spot, "index": thing, "node": node, "box": box})
	if frame:
		frame.hide()
		_frames["%s %d" % [spot, thing]] = frame


func clear_things(spot: String) -> void:
	_things = _things.filter(func(thing: Dictionary) -> bool: return thing.spot != spot)
	_light(null)
	for id: String in _frames.keys():
		if id.begins_with(spot + " "):
			_frames.erase(id)


## A value of a spot, whether it is written there or has to be asked for.
func _of(spot: String, key: String, otherwise: Variant) -> Variant:
	var value: Variant = spots.get(spot, {}).get(key, otherwise)
	return (value as Callable).call() if value is Callable else value


func _call(key: String) -> void:
	var what: Variant = spots.get(at, {}).get(key)
	if what is Callable:
		(what as Callable).call(index)


# --- Going there ---

## Turns to a spot, and to one of its things.
func go(spot: String, thing := 0, at_once := false) -> void:
	if not spots.has(spot):
		return
	if hand:
		_let_go()
	if spot != at:
		_zoom = 1.0
	at = spot
	index = thing
	_leave_thing()
	_travel(_pose_for(spot), at_once)
	_mark()
	_tell(at_once)
	moved.emit(at, index)


## Goes to what the hand wants to see now.
func follow_hand(stay := false) -> void:
	if hand:
		if not stay:
			_travel(_hand_pose(), false)
		_tell(stay)


## What the hand wants to see, or the whole ship if the player asked for that.
func _hand_pose() -> Dictionary:
	if not _is_whole:
		return hand.pose()
	var pose := _whole_pose()
	return pose.merged({"about": _ship_at(), "zooms": true}, true) if ship else pose


func _whole_pose() -> Dictionary:
	if whole.is_valid():
		return whole.call()
	# The player's own ship, and not one of those that are parked.
	return _pose_with(spots.hangar) if spots.has("hangar") else _pose_for(home)


## Puts the camera and the ship back as they are to begin with. On a page about a part it goes to
## the view of the whole ship, and the next time back to the part.
func reset_view() -> void:
	if camera == null or not active:
		return
	_zoom = 1.0
	if hand:
		_is_whole = not _is_whole and hand is GarageShop and (whole.is_valid() or spots.has(home))
		_travel(_hand_pose(), false)
	elif spots.has(at):
		_travel(_pose_for(at), false)
	if ship:
		ship.settle()


## Whether what the hand wants to see is somewhere else by now than where the camera went.
func is_behind() -> bool:
	return hand != null and not _is_whole and (_pose_with(hand.pose()).eye as Vector3).distance_to(_to.eye) > BEHIND


## Writes the note again, after something about it changed. Not while a name is being typed in it:
## the first letter from a keyboard changes the buttons too.
func retell() -> void:
	if (at != "" or hand) and is_inside_tree() and not get_viewport().gui_get_focus_owner() is LineEdit:
		_tell(true)


## Gives the buttons to somebody, such as GarageShop.
func take(new_hand: GarageHand) -> void:
	if hand:
		_let_go()
	_zoom = 1.0
	hand = new_hand
	_is_whole = false
	_leave_thing()
	hand.look = self
	_mark()
	hand.begin()
	follow_hand()


## Takes them back, and looks at the spot from before again.
func give_back(quietly := false) -> void:
	if hand == null:
		return
	_let_go()
	if at == "":
		notes.clear()
		notes.set_names([])
	elif not quietly:
		go(at, index)


func _let_go() -> void:
	var was := hand
	hand = null
	was.end()


## Where the camera is on its way to, as {eye, aim, fov, turn, soft}.
func _pose_for(spot: String) -> Dictionary:
	var pose := _pose_with(spots[spot])
	var more: Variant = spots[spot].get("pose")
	if more is Callable:
		pose.merge((more as Callable).call(index), true)
	return GarageShip.nearer(pose, ship.high) if ship and spots[spot].get("on_ship", false) else pose


static func _pose_with(what: Dictionary) -> Dictionary:
	return {"eye": what.get("eye", Vector3.BACK), "aim": what.get("aim", Vector3.ZERO), "fov": float(what.get("fov", 48.0)), "turn": float(what.get("turn", 0.0)), "soft": float(what.get("soft", 200.0)), "side": 0.0, "spin": bool(what.get("spin", false)), "swing": bool(what.get("swing", false)), "tilts": bool(what.get("tilts", false)),
		"about": what.get("about", what.get("aim", Vector3.ZERO)), "far": float(what.get("far", 1.0)), "zooms": float(what.get("zooms", false))}


## The place of the camera now, which may be anywhere.
func _pose_of_camera() -> Dictionary:
	var there := space.global_transform.affine_inverse() * camera.global_transform
	return {"eye": there.origin, "aim": there.origin - there.basis.z * 12.0, "fov": _fov(camera.fov, true), "turn": ship.heading if ship else 0.0, "soft": 400.0, "side": camera.h_offset, "about": there.origin - there.basis.z * 12.0, "far": 1.0, "zooms": 0.0}


func _travel(to: Dictionary, at_once: bool) -> void:
	_from = _pose.duplicate()
	_to = _pose_with(to)
	if zooms:
		_to.zooms = 1.0
	var far := (_from.eye as Vector3).distance_to(_to.eye) + (_from.aim as Vector3).distance_to(_to.aim) * 0.6
	_long = clampf(0.26 + far * 0.02, QUICK, SLOW)
	_t = 1.0 if at_once or far < 0.01 else 0.0
	if ship:
		ship.settle()
		ship.spins = _to.spin and Settings.of("garage_spin")
	if _t == 1.0:
		_swing = Vector2.ZERO
		_close = 1.0
		_pose = _to
		_stand()


## Whether the camera is where it was sent.
func arrived() -> bool:
	return _t >= 1.0


func _process(delta: float) -> void:
	if camera == null or _pose.is_empty() or not active:
		return
	if _t < 1.0:
		_t = minf(_t + delta / _long, 1.0)
		var share := smoothstep(0.0, 1.0, _t) * 0.55 + (1.0 - pow(1.0 - _t, 3.0)) * 0.45
		_pose = _between(_from, _to, share)
		# A swung camera comes back round the ship on the way.
		if _t == 1.0:
			_swing = Vector2.ZERO
			_close = 1.0
	if _t > 0.62:
		notes.arrive()
	# A button, or anything else over the place, has the mouse now.
	if notes.pointed and get_viewport().gui_get_hovered_control():
		_leave_thing()
	_zoomed = lerpf(_zoomed, _zoom, 1.0 - exp(-ZOOM_FOLLOWS * delta))
	_stand()
	if not is_busy():
		_zoom_by_hand(delta)
		_keep_moving(delta)
		_turn_by_stick(delta)


## Between two places of the camera, round the ship and not through it.
func _between(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var pose := {}
	for key: String in ["aim", "fov", "soft", "side", "about", "far", "zooms"]:
		pose[key] = lerp(a[key], b[key], share)
	pose.turn = lerp_angle(a.turn, b.turn, share)
	var middle := space.global_transform.affine_inverse() * ship.global_position if ship else Vector3.ZERO
	var from: Vector3 = a.eye - middle
	var till: Vector3 = b.eye - middle
	var near := Vector2(from.x, from.z).length()
	var far := Vector2(till.x, till.z).length()
	if near > ROUND or far > ROUND or ship == null:
		pose.eye = (a.eye as Vector3).lerp(b.eye, share)
		return pose
	var turn := lerp_angle(atan2(from.x, from.z), atan2(till.x, till.z), share)
	var radius := lerpf(near, far, share)
	pose.eye = middle + Vector3(sin(turn) * radius, lerpf(from.y, till.y, share), cos(turn) * radius)
	return pose


func _stand() -> void:
	var time := Time.get_ticks_msec() * 0.001
	# Somebody stands there and breathes.
	var sway := Vector3(sin(time * 0.43) * 0.025, sin(time * 0.61) * 0.018, 0.0) * Settings.share("shake")
	var eye: Vector3 = _pose.eye
	var aim: Vector3 = _pose.aim
	var about: Vector3 = _pose.about
	var fov := _fov(_pose.fov)
	var turned := 0.0
	if hand and not _is_whole:
		turned = hand.is_turned()
		# It stays with the part that is being changed, as long as the ship is only turned a little.
		var along := hand.drift() * smoothstep(0.0, 1.0, _t) * (1.0 - turned)
		for step in 8:
			if bumps == null or not bumps.is_inside(space.to_global(eye + along)):
				break
			along *= 0.8
		eye += along
		aim += along
		about += along
		if turned > 0.0:
			# Further round, the ship turns about its own middle, and the camera goes back to see all of it.
			var middle := space.global_transform.affine_inverse() * (ship.global_transform * (ship.spot("body") * Vector3.UP))
			var back := (eye - about).normalized() * STEPS_BACK
			var right := Vector3.UP.cross(back).normalized()
			var high := tan(deg_to_rad(_pose.fov * 0.5)) * 2.0 * STEPS_BACK
			var seen_from := middle + back
			var seen_at := middle - right * STEPS_TO.x * high + back.cross(right).normalized() * STEPS_TO.y * high
			if _tight < 0:
				_tight = 0 if _can_be(seen_from) else 1
			if _tight:
				# No room for that: from where the whole ship is looked at otherwise.
				var other := _whole_pose()
				seen_from = other.eye
				seen_at = other.aim
				fov = lerpf(fov, _fov(other.fov), turned)
			eye = eye.lerp(seen_from, turned)
			aim = aim.lerp(seen_at, turned)
			about = about.lerp(middle, turned)
			for step in 8:
				if _can_be(eye):
					break
				eye = eye.lerp(about, 0.08)
		else:
			_tight = -1
	if _swing or _close < 1.0:
		var left := 1.0 - smoothstep(0.0, 1.0, _t) if _t < 1.0 else 1.0
		eye = _swung(eye, _swing * left, lerpf(1.0, _close, left))
		aim = _swung(aim, _swing * left, lerpf(1.0, _close, left))
		# On its way back it goes round what stands there on the ship's side.
		for step in 8 if _t < 1.0 else 0:
			if not bumps.is_inside(space.to_global(eye)):
				break
			eye = eye.lerp(_ship_at(), 0.08)
	notes.stand_at(space.to_global(eye), space.to_global(aim), fov)
	var far: float = lerpf(_pose.far, 1.0, turned) * lerpf(1.0, _zoomed, _pose.zooms)
	if not is_equal_approx(far, 1.0):
		var share := _room_for(about, eye, far)
		eye = about + (eye - about) * share
		aim = about + (aim - about) * share
		fov = rad_to_deg(atan(tan(deg_to_rad(fov * 0.5)) * far / share) * 2.0)
	camera.look_at_from_position(space.to_global(eye + sway), space.to_global(aim + sway * 0.4))
	camera.fov = fov
	camera.h_offset = _pose.side
	# What is near the ship stays sharp from further off.
	var sharp: float = _pose.soft * maxf(1.0 + turned, lerpf(1.0, _zoomed, _pose.zooms))
	_lens.dof_blur_far_distance = sharp
	_lens.dof_blur_far_transition = sharp * 0.9
	if ship:
		ship.heading = _pose.turn
		ship.tilt_round = (ship.global_basis.inverse() * camera.global_basis.x * Vector3(1, 0, 1)).normalized()


# --- Zooming ---

## Whether the player may zoom here.
func can_zoom() -> bool:
	return not (hand and hand.holds()) and bool(_to.get("zooms", 0.0))


## Further out by this much of the usual distance, or closer.
func zoom_by(more: float) -> void:
	if can_zoom():
		_zoom = clampf(_zoom + more, ZOOM.x, ZOOM.y if hand else SPOT_ZOOM)


func _zoom_by_hand(delta: float) -> void:
	var out := Input.get_joy_axis(Prompts.pad, JOY_AXIS_TRIGGER_LEFT) - Input.get_joy_axis(Prompts.pad, JOY_AXIS_TRIGGER_RIGHT)
	if absf(out) < 0.15:
		out = 0.0
	if Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT):
		out = 1.0
	elif Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_PLUS) or Input.is_key_pressed(KEY_KP_ADD):
		out = -1.0
	if out:
		zoom_by(out * ZOOMS * delta)


## How many times as far from `about` as `eye` the camera can really stand, up to `wanted`.
func _room_for(about: Vector3, eye: Vector3, wanted: float) -> float:
	if wanted <= 1.0 or _can_be(about + (eye - about) * wanted):
		return wanted
	var near := 1.0
	var far := wanted
	for step in 7:
		var middle := (near + far) * 0.5
		if _can_be(about + (eye - about) * middle):
			near = middle
		else:
			far = middle
	return near


func _can_be(there: Vector3) -> bool:
	if walls.size and not walls.has_point(there):
		return false
	return bumps == null or not bumps.is_inside(space.to_global(there))


# --- Swinging the camera ---

func _can_swing() -> bool:
	return hand == null and ship != null and bumps != null and bumps.is_whole and _to.get("swing", false) and arrived()


## The middle of the ship, in the space of the spots.
func _ship_at() -> Vector3:
	return space.global_transform.affine_inverse() * ship.global_position + Vector3.UP * 1.6


## A point of the spot's view after the swing: round the ship, then up, and closer.
func _swung(at: Vector3, by: Vector2, close: float) -> Vector3:
	var middle := _ship_at()
	var from := _still - middle
	var across := Vector3.UP.cross(from).normalized()
	return middle + (at - middle).rotated(across, -by.y).rotated(Vector3.UP, by.x) * close


## Moves the camera by this much. Where up and down tilt the ship, only left and right do.
func _swing_or_tilt(by: Vector2, tilt: float, delta: float) -> void:
	if _to.get("tilts", false):
		by.y = 0.0
		if tilt and by_hand:
			ship.turn_by(Vector2(0.0, tilt))
	if by:
		ship.turn_by(Vector2.ZERO)
		_swing_by(by, delta)


## Moves the camera by this much (radians). Where something is in the way it comes closer to the
## ship, or else goes up over it. Where nothing helps it stops.
func _swing_by(by: Vector2, delta: float) -> void:
	_still = _to.eye
	var from: Vector3 = _to.eye - _ship_at()
	var high := asin(from.y / from.length())
	var to := Vector2(wrapf(_swing.x + by.x, -PI, PI), clampf(_swing.y + by.y, LOWEST - high, HIGHEST - high))
	var on := by.normalized() * AHEAD
	var near := minf(NEAREST / from.length(), 1.0)
	var closer := maxf(_close - CLOSER * delta / from.length(), near)
	var farther := minf(_close + FARTHER * delta / from.length(), 1.0)
	# It comes closer before it is at what is in the way, and only goes back where there is room.
	var clear := _can_stand(to, to + on, _close)
	if clear and farther > _close and _can_stand(to, to + on, minf(farther + 0.06, 1.0)) and _try(to, farther):
		return
	# Slower meanwhile, so that it is close enough in time.
	if not clear and closer < _close and (_try(_swing + (to - _swing) * 0.35 if absf(to.x - _swing.x) < PI else to, closer) or _try(to, closer)):
		return
	if _try(to, _close) or _try(to, closer):
		return
	if by.x:
		var over := minf(_swing.y + OVER * delta, HIGHEST - high)
		if _try(Vector2(to.x, over), _close) or _try(_swing, closer) or _try(Vector2(_swing.x, over), _close):
			return
		# In a corner: a little back first, and then past it.
		if _try(_swing - Vector2(by.x, 0.0), closer):
			return
	if not _try(Vector2(to.x, _swing.y), _close):
		_try(Vector2(_swing.x, to.y), _close)


## Whether the camera could go from one swing to another at this share of its distance, with the
## ship in view.
func _can_stand(from: Vector2, till: Vector2, close: float) -> bool:
	var there := space.to_global(_swung(_to.eye, till, close))
	return bumps.is_free(space.to_global(_swung(_to.eye, from, close)), there) and bumps.can_see(there, space.to_global(_ship_at()))


func _try(to: Vector2, close: float) -> bool:
	if to == _swing and close == _close:
		return false
	var there := space.to_global(_swung(_to.eye, to, close))
	if not bumps.is_free(space.to_global(_swung(_to.eye, _swing, _close)), there) or not bumps.can_see(there, space.to_global(_ship_at())):
		return false
	_swing = to
	_close = close
	return true


## On a screen less wide than 16 to 9 the camera sees more above and below, so that nothing is
## cut off at the sides. `back` turns that round.
func _fov(high: float, back := false) -> float:
	var full := camera.get_viewport().get_visible_rect().size
	var more := maxf(1.0, 16.0 / 9.0 * full.y / full.x)
	return rad_to_deg(atan(tan(deg_to_rad(high * 0.5)) * (1.0 / more if back else more)) * 2.0)


# --- What is said ---

func _tell(stay: bool) -> void:
	notes.clear()
	if hand:
		hand.tell()
		notes.set_names(hand.names())
	elif at != "":
		_call("tell")
		notes.set_names(_names())
		if notes.has_buttons() and spots[at].has("hung"):
			notes.hang(_of(at, "hung", []))
	notes.show_strip(hand != null or bool(_of(at, "strip", true)))
	if stay and _t >= 1.0:
		notes.arrive(true)


func _names() -> Array[Dictionary]:
	var names: Array[Dictionary] = []
	if notes.has_buttons():
		for step: int in [-1, 1] if spots[at].has("beside") else []:
			if index + step >= 0 and index + step < int(_of(at, "count", 1)):
				names.append({"spot": "left" if step < 0 else "right", "text": spots[at].beside.call(index + step), "way": "left" if step < 0 else "right", "at": Vector3.DOWN * 500.0})
		return names
	for way: String in WAYS.values():
		var to: String = spots[at].get(way, "")
		if spots.has(to):
			names.append({"spot": to, "text": _of(to, "name", to), "way": way, "at": _of(to, "tag", _of(to, "aim", Vector3.ZERO)), "news": _of(to, "news", false)})
	return names


## Lights the frame of what is picked.
func _mark(pointed := "") -> void:
	var wanted := "%s %d" % [at, index] if hand == null else ""
	for id: String in _frames:
		var frame: Node3D = _frames[id]
		if is_instance_valid(frame):
			frame.visible = id == wanted or id == pointed
			if frame is GeometryInstance3D:
				(frame as GeometryInstance3D).transparency = 0.0 if id == wanted else 0.6


# --- What the player does ---

func _exit_tree() -> void:
	if notes and notes.buttons:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## Whether something else has the buttons now: a question, or a name being typed.
func is_busy() -> bool:
	return not active or AskBox.showing or get_viewport().gui_get_focus_owner() is LineEdit


## To the next thing in a direction: inside the spot as long as there is one, then on to the
## neighbor.
func move(way: Vector2i) -> void:
	if hand:
		hand.move(way)
		return
	if at == "":
		return
	var next := _next_thing(way)
	if next >= 0:
		index = next
		_mark()
		var goes: bool = spots[at].has("pose")
		if goes:
			_travel(_pose_for(at), false)
		_tell(not goes)
		moved.emit(at, index)
		return
	var to: String = _beside(way) if notes.has_buttons() else spots[at].get(WAYS[way], "")
	if spots.has(to):
		go(to, _first(to, way))


## The place next to this one in the row along the top.
func _beside(way: Vector2i) -> String:
	var to := row.find(at) + way.x
	return row[to] if way.x and at in row and to >= 0 and to < row.size() else ""


func _next_thing(way: Vector2i) -> int:
	var spot: Dictionary = spots[at]
	if spot.has("next"):
		return (spot.next as Callable).call(index, way)
	var step := way.x if spot.get("across", true) else way.y
	var to := index + step
	return to if step != 0 and to >= 0 and to < int(_of(at, "count", 1)) else -1


func _first(spot: String, way: Vector2i) -> int:
	var first: Variant = spots[spot].get("first")
	return (first as Callable).call(way) if first is Callable else 0


func select() -> void:
	if hand:
		hand.select()
	else:
		_call("select")


func extra() -> void:
	if hand:
		hand.extra()
	else:
		_call("extra")


func back() -> void:
	if hand:
		hand.back()
		return
	var to: Variant = spots.get(at, {}).get("back")
	if to is Callable:
		(to as Callable).call()
	elif to is String and spots.has(to):
		go(to, _first(to, Vector2i.ZERO))
	elif at != home and spots.has(home):
		go(home)
	else:
		left.emit()


func _on_clicked(what: String) -> void:
	if is_busy():
		return
	sure = notes.has_buttons()
	_do(what)
	sure = false


func _do(what: String) -> void:
	if what.begins_with("at "):
		index = int(what.trim_prefix("at "))
		_mark()
		select()
		return
	match what:
		"select":
			select()
		"extra":
			extra()
		"back":
			back()
		"up", "down", "left", "right":
			move(WAYS.find_key(what))
		_:
			if hand:
				hand.asked(what)
			elif what == "third":
				_call("third")


func _unhandled_input(event: InputEvent) -> void:
	if camera == null or is_busy():
		return
	var way := _way_of(event)
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	if way != Vector2i.ZERO:
		if way != _held:
			_held = way
			_wait = HOLD_WAIT
			move(way)
	elif event.is_action_pressed("ui_accept"):
		select()
	elif event.is_action_pressed("ui_cancel"):
		back()
	elif pad and pad.pressed and pad.button_index == JOY_BUTTON_X or key and key.pressed and not key.echo and key.physical_keycode == KEY_TAB:
		extra()
	elif not hand and spots.get(at, {}).has("third") and (pad and pad.pressed and pad.button_index == JOY_BUTTON_Y or key and key.pressed and not key.echo and key.physical_keycode == KEY_E):
		_call("third")
	elif pad and pad.pressed and pad.button_index == JOY_BUTTON_LEFT_STICK or key and key.pressed and not key.echo and key.physical_keycode == KEY_F:
		reset_view()
	elif hand and hand.deletes() and (pad and pad.pressed and pad.button_index == JOY_BUTTON_Y or key and key.pressed and not key.echo and key.keycode == KEY_DELETE):
		hand.asked("delete")
	elif hand and (pad and pad.pressed and pad.button_index == JOY_BUTTON_Y or key and key.pressed and not key.echo and key.physical_keycode == KEY_E) and hand.can_paint():
		hand.asked("hand")
	elif hand and hand.randomizes() and (pad and pad.pressed and pad.button_index == JOY_BUTTON_RIGHT_STICK or key and key.pressed and not key.echo and key.physical_keycode == KEY_R):
		hand.asked("random")
	elif hand and hand.groups() and (pad and pad.pressed and pad.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] or key and key.pressed and not key.echo and key.physical_keycode == KEY_G):
		hand.pick_group(GarageGroups.next(notes.groups.group, -1 if pad and pad.button_index == JOY_BUTTON_LEFT_SHOULDER or key and key.shift_pressed else 1))
	elif pad and pad.pressed and pad.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] or key and key.pressed and not key.echo and key.physical_keycode == KEY_M:
		Music.skip(-1 if pad and pad.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	elif event.is_action_pressed("change_view") and ship and _to.get("spin", false):
		Settings.set_value("garage_spin", not Settings.of("garage_spin"))
		ship.spins = Settings.of("garage_spin")
	elif event is InputEventMouse:
		# Whoever moves the mouse wants the buttons. A desk that shakes doesn't.
		if notes.buttons and event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > NUDGE:
			Prompts._use("keys")
		_mouse(event)
		return
	else:
		return
	get_viewport().set_input_as_handled()


## Which way an arrow, W A S D, the pad's cross or its stick has just been pushed.
static func _way_of(event: InputEvent) -> Vector2i:
	var stick := event as InputEventJoypadMotion
	if stick:
		if stick.axis > JOY_AXIS_LEFT_Y:
			return Vector2i.ZERO
		return _way_of_stick(stick.device)
	if not event.is_pressed() or event.is_echo():
		return Vector2i.ZERO
	var key := event as InputEventKey
	for way: Vector2i in WAYS:
		if event.is_action_pressed("ui_" + str(WAYS[way])) or key and key.physical_keycode == KEYS[way]:
			return way
	return Vector2i.ZERO


## Only the way it is pushed furthest, so that a slanted push is one step and not two.
static func _way_of_stick(device: int) -> Vector2i:
	var push := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	if maxf(absf(push.x), absf(push.y)) < 0.5:
		return Vector2i.ZERO
	return Vector2i(int(signf(push.x)), 0) if absf(push.x) > absf(push.y) else Vector2i(0, int(signf(push.y)))


## Steps on while a direction is held.
func _keep_moving(delta: float) -> void:
	if _held == Vector2i.ZERO:
		return
	var still := Input.is_action_pressed("ui_" + str(WAYS[_held])) or Input.is_physical_key_pressed(KEYS[_held])
	if not still and _way_of_stick(Prompts.pad) != _held:
		_held = Vector2i.ZERO
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = hand.hold_step if hand else float(_of(at, "hold", HOLD_STEP))
		move(_held)


func _turn_by_stick(delta: float) -> void:
	var push := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if push and _can_swing():
		_swing_or_tilt(Vector2(-push.x, push.y) * BY_STICK * 0.7 * delta, push.y * BY_STICK * delta, delta)
	elif push and ship and by_hand and not (hand and hand.holds()):
		ship.turn_by(push * BY_STICK * delta)


# --- The mouse ---

func _mouse(event: InputEventMouse) -> void:
	var button := event as InputEventMouseButton
	if button == null:
		var motion := event as InputEventMouseMotion
		if _press != Vector2.INF and ship and by_hand and (_pulling or motion.position.distance_to(_press) > PULL):
			_pulling = true
			if _can_swing():
				_swing_or_tilt(Vector2(-motion.relative.x, motion.relative.y) * BY_MOUSE * 0.6, motion.relative.y * BY_MOUSE, get_process_delta_time())
			else:
				ship.turn_by(motion.relative * PULLS)
				_pulled.append([Time.get_ticks_msec() * 0.001, motion.relative.x * PULLS.x])
		elif not _pulling:
			_point(motion.position)
		return
	match button.button_index:
		MOUSE_BUTTON_LEFT:
			if button.pressed:
				_press = button.position
				_pulling = false
				_pulled.clear()
				if ship and by_hand:
					ship.glide(0.0)
			else:
				if _press != Vector2.INF and not _pulling:
					_click(button.position)
				elif _pulling and ship and by_hand:
					var now := Time.get_ticks_msec() * 0.001
					ship.glide(_pulled.reduce(func(all: float, one: Array) -> float: return all + (one[1] if now - one[0] < FLING_OVER else 0.0), 0.0) / FLING_OVER)
				_press = Vector2.INF
				_pulling = false
		MOUSE_BUTTON_RIGHT:
			if button.pressed:
				back()
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				var way := -1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1
				if button.ctrl_pressed:
					zoom_by(way * ZOOM_STEP)
				elif hand:
					hand.roll(way)
				else:
					move(Vector2i(0, way))


## Lights up what the mouse is on.
func _point(spot: Vector2) -> void:
	if notes.has_buttons():
		_point_at_thing(spot)
		return
	notes.hover = notes.name_at(spot)
	if hand:
		hand.point(spot)
		return
	var hit := thing_at(spot) if notes.hover == "" else {}
	if hit.is_empty():
		_mark()
	elif hit.spot != at:
		notes.hover = hit.spot
		_mark()
	else:
		_mark("%s %d" % [hit.spot, hit.index])


## With real buttons: the thing under the mouse is lit and says what it is, as it can be clicked.
func _point_at_thing(spot: Vector2) -> void:
	notes.hover = notes.name_at(spot)
	if hand:
		hand.point(spot)
		return
	var hit := thing_at(spot)
	if hit.is_empty():
		_leave_thing()
		_mark()
		return
	var is_far: bool = hit.spot != at
	notes.pointed = {"text": str(_of(hit.spot, "name", hit.spot)), "at": spot} if is_far else {}
	if not is_far and hit.index >= 0:
		_pick_by_mouse(hit.index)
	_mark("%s %d" % [hit.spot, hit.index])
	var does: bool = is_far or hit.index >= 0 and hit.index != index or _is_free(hit.index)
	_light(hit.node if is_far else null)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if does else Input.CURSOR_ARROW)


## The same on the button that hangs on a thing.
func _on_pointed_at(what: String) -> void:
	_pick_by_mouse(int(what.trim_prefix("at ")))


func _pick_by_mouse(thing: int) -> void:
	if not is_busy() and hand == null and thing != index and spots[at].get("hovers", false):
		index = thing
		_mark()
		_tell.call_deferred(true)


func _is_free(thing: int) -> bool:
	var free: Variant = spots[at].get("free")
	return free is Callable and (free as Callable).call(thing)


## Nothing is under the mouse any more.
func _leave_thing() -> void:
	if notes.pointed or _glowing or notes.buttons:
		notes.pointed = {}
		_light(null)
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## Makes a thing a little brighter, and the one before as it was.
func _light(node: Node3D) -> void:
	# A thing that is part of the walls has no body of its own.
	if node and node.find_children("*", "MeshInstance3D", true, false).size() > MOST_LIT:
		node = null
	if _glowing == node:
		return
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glow.albedo_color = Color(1.0, 0.9, 0.6, 0.1)
	for one: Node3D in [_glowing, node]:
		if is_instance_valid(one):
			for mesh: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
				if one == node and mesh.material_overlay == null:
					mesh.material_overlay = _glow
				elif one != node and mesh.material_overlay == _glow:
					mesh.material_overlay = null
	_glowing = node


## With real buttons: one click goes to a thing, or does at once what is free.
func _click_thing(hit: Dictionary) -> void:
	if hit.spot != at:
		var thing: int = hit.index if hit.index >= 0 else _first(hit.spot, Vector2i.ZERO)
		if visit.is_valid():
			visit.call(hit.spot, thing)
		else:
			go(hit.spot, thing)
	elif _is_free(hit.index):
		if hit.index >= 0:
			index = hit.index
		_mark()
		sure = true
		select()
		sure = false
	elif hit.index >= 0 and hit.index != index:
		go(at, hit.index)


## A click goes to a thing, and on the thing that is picked already it does what it is for.
func _click(spot: Vector2) -> void:
	var named := notes.name_at(spot)
	if named != "":
		if hand or named in WAYS.values():
			move(WAYS.find_key(named) if named in WAYS.values() else Vector2i(int(named), 0))
		else:
			go(named, _first(named, Vector2i.ZERO))
		return
	if hand:
		hand.click(spot)
		return
	var hit := thing_at(spot)
	if hit.is_empty():
		return
	if notes.has_buttons():
		_click_thing(hit)
		return
	if hit.spot == at and (hit.index == index or hit.index < 0):
		select()
	else:
		go(hit.spot, hit.index if hit.index >= 0 else _first(hit.spot, Vector2i.ZERO))


## The nearest thing under a point of the screen, as {spot, index, node, box}, or {}. Where that
## is a spot as a whole, it is the one in it that is under the point, if there is one.
func thing_at(spot: Vector2) -> Dictionary:
	var from := camera.project_ray_origin(spot)
	var way := camera.project_ray_normal(spot)
	var best := _nearest(from, way)
	var inside := _nearest(from, way, best.spot) if best and best.index < 0 else {}
	return inside if inside else best


## The nearest thing along a line of sight, or of only those in one spot.
func _nearest(from: Vector3, way: Vector3, only := "") -> Dictionary:
	var best := {}
	var near := INF
	for thing in _things:
		if not is_instance_valid(thing.node) or not spots.has(thing.spot) or only and (thing.spot != only or thing.index < 0):
			continue
		var far := ray_to(thing.node, thing.box, from, way) - (0.6 if thing.index >= 0 else 0.0)
		if far < near:
			near = far
			best = thing
	return best


## How far away a box in a node's space is along a line of sight, or INF if it isn't on it.
static func ray_to(node: Node3D, box: AABB, from: Vector3, way: Vector3) -> float:
	var inside := node.global_transform.affine_inverse()
	var hit: Variant = box.intersects_ray(inside * from, inside.basis * way)
	return from.distance_to(node.global_transform * (hit as Vector3)) if hit is Vector3 else INF
