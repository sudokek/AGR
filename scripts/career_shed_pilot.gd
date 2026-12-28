class_name CareerShedPilot
extends Node3D
## The player in person, at home in their shed: they watch the grand final on their stool, think
## about the bare frame, hold every part while it hangs over its place and fix it there, and
## clean the ship once it is whole. Only here can their face be seen. At the mirror, where the
## player says who they are (CareerShedSign), they wear what everybody will know them by, and
## they put it on before they climb in and leave.
##
## This node turns along with the ship, so whoever stands at it goes along when it is turned.

## What they do to each slot's part once it is on.
const FIXES := {"body": "weld", "engine": "wrench", "mount": "weld", "wings": "weld", "cockpit": "wrench", "nose": "weld"}
## Meters each second on the way to the next place, at least and at most, the seconds that should
## take, and how fast they are where nobody sees it.
const SLOWEST := 1.5
const FASTEST := 3.2
const ON_THE_WAY := 1.3
const UNSEEN := 14.0
## Nearer than this they stay where they are (m).
const STAYS := 0.4
## How far from the shoulders the hands get, and how high at most. A strap makes up for the rest.
const REACH := 0.62
const HIGHEST := 1.98
## Seconds of wiping, and of standing back and looking at the ship, by turns.
const WIPES := 9.0
const LOOKS := 6.0
## From here on the ship is tilted so far that they let go of it (radians).
const TILTED := 0.1
## Seconds before the ship lifts off: the helmet or mask goes on, and then they get in.
const DRESSES := 0.9
const JUMPS := 0.34

var ship: CareerShedShip
var look: GarageLook
var figure: PilotFigure
## Their helmet or mask, lying on the bench while they don't wear it.
var cover := MeshInstance3D.new()

## Whether they are without it at the mirror too, for their face to be picked.
var bare := false

var _spots := CareerShedSpots.new()
var _who := {}
var _strap := MeshInstance3D.new()
## What it is all about now: "sit", "frame", "work", "mirror" or "leave".
var _about := ""
var _slot := ""
## Where they should be and what they do there: {at, way, act, spot}, and `hold` if a strap is
## tied to that spot.
var _goal := {}
## Which way is out from the ship where they stand.
var _way := Vector3.LEFT
var _route: Array[Vector3] = []
var _pace := SLOWEST
## They will be somewhere else as soon as nobody can see it.
var _jumps := false
var _ready_ship := false
var _wipes := false
var _change := 0.0
var _let_go := false
var _jump_from := Vector3.INF
var _asked := 0


## Makes the shapes ahead, on any thread, and what these pilots wear (see PilotFigure).
static func make_ahead(who: Dictionary) -> void:
	PilotFigure.make_ahead([who])
	PilotLooks.loose(str(who.pilot))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cover.material_override = GarageKit.paint()
	var rope := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = GarageKit.AMBER.darkened(0.15)
	rope.material = paint
	_strap.mesh = rope
	_strap.hide()
	add_child(_strap)


# --- Who it is ---

## Dresses them as this pilot, in what the place they are at asks for.
func dress(pilot: String, woman: bool, head := "") -> void:
	_who = {"pilot": pilot, "woman": woman, "head": head}
	_wear()


func _wear() -> void:
	var covered := _about == "mirror" and not _jumps and not bare
	var who := _who.merged({"covered": covered})
	if figure == null:
		figure = PilotFigure.make(who)
		# The ship is turned faster than anybody could walk round it, so it takes them along.
		figure.ground = self
		add_child(figure)
	elif figure.look != who:
		figure.wear(who)
	cover.visible = not covered and _who.pilot not in Portraits.OWN_HEAD
	if cover.visible:
		_lay_down()


## A helmet stands on the bench. A mask leans against the tool chest.
func _lay_down() -> void:
	cover.mesh = PilotLooks.loose(str(_who.pilot))
	var box := cover.mesh.get_aabb()
	var at := CareerShedPlace.COVER
	if box.size.z < 0.17:
		var turn := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.3)
		cover.transform = Transform3D(turn, at + Vector3(0, -box.position.y * 0.96, -0.24))
	else:
		cover.transform = Transform3D(Basis(Vector3.UP, PI - 0.35), at + Vector3(0, -box.position.y, 0))


## Gets the clothes of these pilots ready, so that they change at once at the mirror. The nearest
## to the one who is picked comes first, and a later call puts an earlier one off.
func prepare(pilots: Array[String], now: String, woman: bool) -> void:
	_asked += 1
	var mine := _asked
	var at := pilots.find(now)
	var next: Array[Dictionary] = []
	for by: int in [1, -1, 2, -2, 3]:
		next.append({"pilot": pilots[posmod(at + by, pilots.size())], "woman": woman})
	WorkerThreadPool.add_task(func() -> void:
		for who in next:
			if mine == _asked:
				make_ahead(who), false, "Pilots for the mirror")


# --- Where they are and what they do there ---

## On the stool, with their eyes on the old screen.
func sit() -> void:
	_about = "sit"
	_goes_along(false)
	_goal = {"at": CareerShedPlace.STOOL, "way": Vector3.LEFT, "act": "sit", "spot": CareerShedPlace.SCREEN}
	_be_there()


## At the ship as a whole: they think about what isn't there yet, or clean what is.
func at_frame(whole: bool, at_once := false) -> void:
	var from := _about
	_ready_ship = whole
	_wipes = true
	_change = WIPES
	_leave_for("frame", at_once)
	if from == "mirror" or at_once:
		_wear()
	_go_to_frame()


func _go_to_frame() -> void:
	_spots.read(ship)
	if not _ready_ship:
		var place := _spots.away([0.1, -2.7], 1.1)
		_head_for(place, "think", place.fix, place.at)
	elif _wipes:
		var place := _spots.beside()
		_head_for(place, "wipe", place.fix, place.at)
	else:
		var place := _spots.away([-0.6, -2.7], 1.0)
		_head_for(place, "stand", place.fix, place.at)


## At one slot's part: holding it while it hangs there, or fixing it once it is on.
func work(slot: String, hangs: bool) -> void:
	var from := _about
	_leave_for("work", false)
	if from == "mirror":
		_wear()
	_slot = slot
	_spots.read(ship, slot if hangs else "")
	var place := _spots.work(slot)
	# They don't take a few steps for every other part that is hung up.
	if figure.position.distance_to(place.at) < STAYS and _spots.is_free(figure.position, place.way):
		place = _spots.reach(figure.position, place.way, slot)
	_head_for(place, "lift" if hangs else str(FIXES[slot]), place.fix, place.at)
	if hangs:
		_take_hold(place)


## Puts their hands on what hangs there, or on a strap that is tied to it.
func _take_hold(place: Dictionary) -> void:
	var shoulders: Vector3 = place.at + Vector3.UP * CareerShedSpots.SHOULDERS
	var tied: Vector3 = place.hold if place.hold is Vector3 else shoulders - place.way * 0.5 + Vector3.UP * 0.6
	var most := HIGHEST * (0.94 if Portraits.is_woman(_who) else 1.0)
	var hands := shoulders + (tied - shoulders).limit_length(REACH)
	hands.y = minf(hands.y, most)
	_goal.spot = hands
	if place.hold is Vector3 and hands.distance_to(tied) > 0.1:
		_goal.hold = tied
	if _route.is_empty() and not _jumps:
		_begin()


## In front of the mirror, turned to whoever looks, and as everybody else sees them.
func at_mirror(at_once := false) -> void:
	_leave_for("mirror", at_once)
	_goal = {"at": CareerShedPlace.MIRROR_SPOT, "way": Vector3.BACK, "act": "stand", "spot": CareerShedPlace.MIRROR_EYE}
	_jumps = true
	_route.clear()


## Turns to something else. From the mirror and back they don't walk: it is far away.
func _leave_for(about: String, at_once: bool) -> void:
	_jumps = at_once or _about == "mirror" and about != "mirror"
	var was_sitting := _about == "sit"
	_about = about
	_goes_along(about != "mirror")
	if was_sitting and not at_once:
		# Up from the stool first.
		_way = (CareerShedPlace.SCREEN - CareerShedPlace.STOOL) * Vector3(1, 0, 1)
		_way = _way.normalized()


func _head_for(place: Dictionary, act: String, spot: Vector3, at: Vector3) -> void:
	_goal = {"at": at, "way": place.way, "act": act, "spot": spot}
	_let_go = false
	if _jumps:
		return
	var far := figure.position.distance_to(at)
	if far < 0.05:
		_route.clear()
		_begin()
		return
	_route = _spots.route(figure.position, _way, at, place.way)
	if figure._act == "sit":
		_route.push_front(figure.position + _way * 0.5)
	var long := 0.0
	var last := figure.position
	for corner in _route:
		long += last.distance_to(corner)
		last = corner
	_pace = clampf(long / ON_THE_WAY, SLOWEST, FASTEST)
	if far > 0.5:
		figure.act("stand", spot)


## What they came for.
func _begin() -> void:
	_way = _goal.way
	var act: String = _goal.act
	var new := figure._act != act
	figure.act(act, _goal.spot)
	if act == "weld" and new:
		# There isn't much time to see it.
		figure._burn_left = 0.0
		figure._mask_up = 0.45


func _be_there() -> void:
	_jumps = false
	_route.clear()
	_wear()
	figure.position = _goal.at
	figure.rotation.y = _yaw_to(_goal.spot)
	_begin()


func _yaw_to(spot: Vector3) -> float:
	var way := spot - figure.position
	return atan2(-way.x, -way.z)


## Whether they stand on the ship's side of the shed, and turn with it.
func _goes_along(on: bool) -> void:
	var turn := ship.table.rotation.y if on else 0.0
	if figure and not is_equal_approx(turn, rotation.y):
		var was := figure.global_transform
		rotation.y = turn
		figure.global_transform = was
		# Their feet are put down anew, as the ground has turned under them.
		figure._was = PilotFigure.FAR_AWAY
	rotation.y = turn


# --- Every frame ---

func _process(delta: float) -> void:
	if figure == null or _about == "leave":
		return
	if _about in ["frame", "work"]:
		rotation.y = ship.table.rotation.y
		_mind_tilt()
		_take_turns(delta)
	var seen := figure._seen.is_on_screen()
	if _jumps and (not seen or look.arrived() or look._t > 0.5):
		_be_there()
	if _route:
		_walk(delta * (UNSEEN if not seen else _pace))
	_show_strap()


## Goes on along the way, and slows down at its end.
func _walk(far: float) -> void:
	var left := figure.position.distance_to(_route[0])
	if _route.size() == 1:
		far *= clampf(0.45 + left * 1.6, 0.0, 1.0)
	while _route and far > 0.0:
		var next := _route[0]
		left = figure.position.distance_to(next)
		if left > 0.01:
			var way := next - figure.position
			figure._goal_yaw = atan2(-way.x, -way.z)
		if left > far:
			figure.position = figure.position.move_toward(next, far)
			return
		figure.position = next
		far -= left
		_route.remove_at(0)
	if _route.is_empty():
		_begin()


## Nobody holds on to a ship that is being tilted over. They step back until it is level again.
func _mind_tilt() -> void:
	var tilted := absf(ship._tilt) > TILTED
	if tilted == _let_go or _jumps:
		return
	if tilted:
		_let_go = true
		_route = [figure.position + _way * 0.9]
		_pace = SLOWEST
		_goal = {"at": _route[0], "way": _way, "act": "stand", "spot": Vector3(0, 1.6, 0)}
		figure.act("stand", _goal.spot)
	elif _about == "work":
		work(_slot, ship.held_slot != "")
	else:
		_go_to_frame()


## At a whole ship: some wiping, then a look at it from further away, and again.
func _take_turns(delta: float) -> void:
	if _about != "frame" or not _ready_ship or _route or _let_go:
		return
	_change -= delta
	if _change <= 0.0:
		_wipes = not _wipes
		_change = WIPES if _wipes else LOOKS
		_go_to_frame()


## The strap from their hands to a part that hangs too high.
func _show_strap() -> void:
	_strap.visible = _about == "work" and _goal.has("hold") and _route.is_empty() and figure._act == "lift" and not _let_go
	if _strap.visible:
		var hands := (figure._hands[0].global_position + figure._hands[1].global_position) * 0.5 + Vector3.UP * 0.07
		GarageCrane._stretch(_strap, to_local(hands), _goal.hold, 0.03)


# --- Off to the races ---

## They will leave now. Says how many seconds that takes before the ship can lift off, which is
## none if nobody sees them do it.
func leave() -> float:
	_strap.hide()
	cover.hide()
	var inside := look.camera.global_position.z > CareerShedPlace.FRONT
	_spots.read(ship)
	var place := _spots.beside()
	_about = "leave"
	if not inside:
		figure.wear(_who.merged({"covered": true}))
		figure.hide()
		return 0.0
	_goes_along(true)
	if _jumps:
		figure.position = place.at
	_way = place.way
	_route = [place.at]
	_pace = maxf(figure.position.distance_to(place.at) / (DRESSES * 0.75), SLOWEST)
	figure.act("cover")
	return DRESSES if _who.pilot not in Portraits.OWN_HEAD else DRESSES * 0.6


## What they do while the trip begins: `time` is 0 when the ship's lamps come on.
func board(time: float, delta: float) -> void:
	if not figure.visible:
		return
	rotation.y = ship.table.rotation.y
	ship.open_cockpit(smoothstep(-0.7, -0.25, time) * (1.0 - smoothstep(JUMPS - 0.1, JUMPS + 0.18, time)))
	if _route:
		_walk_on(delta * _pace)
	var share := clampf((time + 0.08) / JUMPS, 0.0, 1.0)
	if share <= 0.0:
		return
	if _jump_from == Vector3.INF:
		_jump_from = figure.position
		_route.clear()
		# Whatever is left of it, from here on nobody sees their face.
		figure.wear(_who.merged({"covered": true}))
		figure.act("sit", figure.position - _way * 3.0)
	var seat := to_local(ship.body.global_transform * CareerShedShip.seat_at()) + Vector3.DOWN * 0.5
	figure.position = _jump_from.lerp(seat, share) + Vector3.UP * sin(share * PI) * 0.45
	figure._goal_yaw = 0.0
	if time > JUMPS + 0.06:
		figure.hide()
		ship.open_cockpit(0.0)


func _walk_on(far: float) -> void:
	figure.position = figure.position.move_toward(_route[0], far)
	if figure.position.distance_to(_route[0]) < 0.01:
		_route.clear()
