class_name CareerShedPilot
extends Node3D
## The player in person, at home in their shed: they watch the grand final on their stool, think
## about the bare frame, hold every part while it hangs over its place and fix it there, and
## clean the ship once it is whole, or repair it if it isn't well. Now and then they have a
## coffee or some other break. Only here can their face be seen. At the mirror, where the player
## says who they are (CareerShedSign), they wear what everybody will know them by, and they put
## it on before they climb in and leave.
##
## This node turns along with the ship, so whoever stands at it goes along when it is turned.

## What they do to each slot's part once it is on.
const FIXES := {"body": "weld", "engine": "wrench", "mount": "weld", "wings": "weld", "cockpit": "wrench", "nose": "weld"}
## Meters each second on the way to the next place, and to a part that hangs there for them, how
## fast they get there, and how fast they are where nobody sees it.
const STROLLS := 1.35
const HURRIES := 1.7
const SPEED_UP := 3.2
const UNSEEN := 14.0
## Nearer than this they stay where they are (m).
const STAYS := 0.4
## How far from the shoulders the hands get, and how high at most. A strap makes up for the rest.
const REACH := 0.62
const HIGHEST := 1.98
## What they do beside a bare frame and beside a whole ship: [act, hands, what they hold]. It is one
## of these for as long as the player is there, as they live here and it is no show. "coffee" is
## over by the stool, where it stands, "sit" is on it, and "fix" is some work at the ship. At a
## whole ship it goes by the last race, see PlayerHabits.mood().
const AT_FRAME: Array[Array] = [["sit"], ["easy", "write", "sketch"], ["easy", "write", "sketch"], ["coffee"], ["think"], ["stand"], ["tablet"]]
const AT_SHIP := {
	"ready": [["sit"], ["easy", "write", "sketch"], ["coffee"], ["stand"], ["tablet"], ["fix"]],
	"won": [["sit"], ["sit"], ["coffee"], ["coffee"], ["stand"], ["tablet"]],
	"hurt": [["fix"], ["fix"], ["fix"], ["easy", "read", "bill"], ["think"], ["coffee"]],
	"broke": [["easy", "read", "bill"], ["easy", "read", "bill"], ["think"], ["sit"], ["fix"]],
}
## Where they can stand with the coffee.
const AT_CUP: Array[Vector3] = [Vector3(2.75, 0, -1.3), Vector3(2.3, 0, -1.8), Vector3(3.0, 0, -0.3)]
## From here on the ship is tilted so far that they let go of it (radians).
const TILTED := 0.1
## Seconds before the ship lifts off: the helmet or mask goes on, and then they get in.
const DRESSES := 0.9
## The longest that may take if they aren't by the ship and have to run there.
const RUNS := 2.2
const JUMPS := 0.34

var ship: CareerShedShip
var look: GarageLook
var figure: PilotFigure
## Their helmet or mask, lying on the bench while they don't wear it.
var cover := MeshInstance3D.new()
## Their coffee, on the floor by the stool while they don't have it.
var mug := MeshInstance3D.new()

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
var _pace := STROLLS
## How fast they are by now.
var _fast := 0.0
## They will be somewhere else as soon as nobody can see it.
var _jumps := false
var _ready_ship := false
## What it is this time, from one of the lists above, and which list that was.
var _doing: Array = []
var _list := ""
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
	mug.mesh = PilotProps.mesh("mug")
	mug.material_override = GarageKit.paint()
	mug.position = CareerShedPlace.CUP + Vector3.DOWN * mug.mesh.get_aabb().position.y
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
	_goal = {"at": CareerShedPlace.STOOL, "way": Vector3.LEFT, "act": "sit", "spot": CareerShedPlace.SCREEN, "hands": "sip", "prop": "mug"}
	_be_there()


## At the ship as a whole, with whatever they do this time. Whoever sits on the stool stays there.
func at_frame(whole: bool, at_once := false) -> void:
	var from := _about
	_ready_ship = whole
	_choose(from in ["", "sit", "mirror"])
	if _doing[0] == "sit":
		if from != "sit":
			sit()
		return
	_leave_for("frame", at_once)
	if from == "mirror" or at_once:
		_wear()
	_go_to_frame()


## Picks one thing for as long as the player is here. Nobody walks over to the stool just to sit
## down: they sit there already when the player comes in, or get up from it for good.
func _choose(may_sit: bool) -> void:
	var list := _mood() if _ready_ship else "frame"
	if _about == "sit" and _list != "":
		_doing = ["sit"]
	elif _list != list or _doing[0] == "sit" and not may_sit:
		var all := (AT_SHIP[list] if _ready_ship else AT_FRAME) as Array
		_doing = all.filter(func(what: Array) -> bool: return may_sit or what[0] != "sit").pick_random()
	_list = list


func _go_to_frame() -> void:
	_spots.read(ship)
	_do(_doing)


static func _mood() -> String:
	return PlayerHabits.mood() if Career.now else "ready"


## One of the things in the lists above. They stand so far from the ship that it can be tilted.
func _do(what: Array) -> void:
	if what[0] == "fix":
		var part := _spots.beside()
		_head_for(part, "wrench" if _mood() in ["hurt", "broke"] else "wipe", part.fix, part.at)
		return
	var place := _spots.away([-0.6, -2.7], 1.7)
	if what[0] == "coffee":
		var there := _at_cup()
		if there:
			_head_for(there, "easy", there.fix, there.at, "sip", "mug")
			return
		what = ["stand"]
	_head_for(place, what[0], place.fix, place.at, what[1] if what.size() > 1 else "", what[2] if what.size() > 2 else "")


## A free place by the coffee, looking at the ship, or {} if the ship is over it.
func _at_cup() -> Dictionary:
	for spot in AT_CUP:
		var at := spot.rotated(Vector3.UP, -ship.table.rotation.y)
		var way := Vector3(signf(at.x), 0, 0)
		if _spots.is_free(at, way):
			return {"at": at, "way": way, "hold": null, "fix": Vector3(0, 1.55, -0.6)}
	return {}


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


func _head_for(place: Dictionary, act: String, spot: Vector3, at: Vector3, hands := "", prop := "") -> void:
	_goal = {"at": at, "way": place.way, "act": act, "spot": spot, "hands": hands, "prop": prop}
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
	# There is no hurry, unless a part hangs there for them.
	_pace = HURRIES if act == "lift" else STROLLS
	if far > 0.5:
		figure.act("stand", spot)
		_take("", "")


## What they came for.
func _begin() -> void:
	_way = _goal.way
	var act: String = _goal.act
	var new := figure._act != act
	figure.surface = _spots.faces(figure.position + Vector3.UP * 1.5, _goal.spot) if act in ["wipe", "wrench"] else Vector3.ZERO
	figure.act(act, _goal.spot)
	_take(_goal.get("hands", ""), _goal.get("prop", ""))
	if act == "weld" and new:
		# There isn't much time to see it.
		figure._burn_left = 0.0
		figure._mask_up = 0.45


## Does something with their hands, or nothing with "".
func _take(hands: String, prop: String) -> void:
	figure.hold(hands, PilotProps.mesh(prop) if prop else null)
	mug.visible = prop != "mug"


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
		var before := global_transform
		rotation.y = turn
		figure.global_transform = was
		figure.keep_feet(before)
	rotation.y = turn


# --- Every frame ---

func _process(delta: float) -> void:
	if figure == null or _about == "leave":
		return
	if _about in ["frame", "work"]:
		rotation.y = ship.table.rotation.y
		_mind_tilt()
	var seen := figure._seen.is_on_screen()
	if _jumps and (not seen or look.arrived() or look._t > 0.5):
		_be_there()
	if _route:
		_fast = move_toward(_fast, _pace * figure.readiness(), SPEED_UP * delta)
		_walk(delta * (UNSEEN if not seen else _fast))
	else:
		_fast = 0.0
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
		# They leave it alone.
		_do(["stand"] if _about == "work" or _doing[0] == "fix" else _doing)
		_let_go = true
	elif _about == "work":
		work(_slot, ship.held_slot != "")
	else:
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
	_route = _spots.route(figure.position, _way, place.at, place.way)
	_way = place.way
	var long := 0.0
	var last := figure.position
	for corner in _route:
		long += last.distance_to(corner)
		last = corner
	var time := DRESSES if _who.pilot not in Portraits.OWN_HEAD else DRESSES * 0.6
	time = clampf(long / 3.4, time, RUNS)
	_pace = maxf(long / (time * 0.85), STROLLS)
	figure.act("cover")
	_take("", "")
	return time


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
	while _route and far > 0.0:
		var left := figure.position.distance_to(_route[0])
		if left > far:
			var way := _route[0] - figure.position
			if left > 0.3:
				figure._goal_yaw = atan2(-way.x, -way.z)
			figure.position = figure.position.move_toward(_route[0], far)
			return
		figure.position = _route[0]
		far -= left
		_route.remove_at(0)
