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
## How much faster than somebody who strolls they are on the way to the next place, and to a part
## that hangs there for them.
const STROLLS := 1.15
const HURRIES := 1.35
## Nearer than this they stay where they are, and nearer than this to where they go already they
## just go on (m).
const STAYS := 0.4
const SAME := 0.3
## Seconds they work on a part at least before they go on to the next one.
const FIXES_FOR := 5.0
## How far from the shoulders the hands get, and how high at most. A strap makes up for the rest.
const REACH := 0.62
const HIGHEST := 1.98
## What they do beside a bare frame and beside a whole ship: [act, hands, what they hold]. It is one
## of these for as long as the player is there, as they live here and it is no show. "coffee" is
## over by the stool, where it stands, "sit" is on it, and "fix" is some work at the ship. At a
## whole ship it goes by the last race, see PlayerHabits.mood().
const AT_FRAME: Array[Array] = [["sit"], ["stand", "write", "sketch"], ["stand", "write", "sketch"], ["coffee"], ["think"], ["stand"], ["stand", "tablet"]]
const AT_SHIP := {
	"ready": [["sit"], ["stand", "write", "sketch"], ["coffee"], ["stand"], ["stand", "tablet"], ["fix"]],
	"won": [["sit"], ["sit"], ["coffee"], ["coffee"], ["stand"], ["stand", "tablet"]],
	"hurt": [["fix"], ["fix"], ["fix"], ["stand", "read", "bill"], ["think"], ["coffee"]],
	"broke": [["stand", "read", "bill"], ["stand", "read", "bill"], ["think"], ["sit"], ["fix"]],
}
## Where they can stand with the coffee.
const AT_CUP: Array[Vector3] = [Vector3(2.75, 0, -1.3), Vector3(2.3, 0, -1.8), Vector3(3.0, 0, -0.3)]
## From here on the ship is tilted so far that they let go of it (radians).
const TILTED := 0.1
## Seconds before the ship lifts off: the helmet or mask goes on, and then they get in.
const DRESSES := 1.1
## They walk to the ship briskly, so many times as fast as they stroll. If that takes longer than so
## many seconds, it goes dark for a moment, and they are there.
const MARCHES := 1.55
const LONGEST := 2.5
const DARK := 0.2
## Seconds before its lamps come on that they begin to climb in.
const CLIMBS := 0.6

var ship: CareerShedShip
var look: GarageLook
var figure: PilotPerson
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
## They finish what they are at before they go on with this part: [slot, whether it hangs], or
## before they are done with all of them: ["", whether the ship is whole].
var _next: Array = []
## Seconds until they have put their coffee down and get up, or -1.
var _puts := -1.0
## They will be somewhere else as soon as nobody can see it.
var _jumps := false
var _ready_ship := false
## What it is this time, from one of the lists above, and which list that was.
var _doing: Array = []
var _list := ""
var _let_go := false
var _climbs := false
## Where they are once it has gone dark, and the seconds until then, or nothing.
var _cut: Array = []
var _asked := 0


## Makes the shapes ahead, on any thread, and what these pilots wear (see PilotPerson).
static func make_ahead(who: Dictionary) -> void:
	PilotPerson.make_ahead([who])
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
		# The ship is turned faster than anybody could walk round it, so it takes them along.
		figure = PilotPerson.make(who)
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
	_puts = -1.0
	mug.position = CareerShedPlace.CUP + Vector3.DOWN * mug.mesh.get_aabb().position.y
	_be_there()


## At the ship as a whole, with whatever they do this time. Whoever sits on the stool stays there.
func at_frame(whole: bool, at_once := false) -> void:
	_next.clear()
	if _is_fixing() and not at_once:
		_next = ["", whole]
		return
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
			_head_for(there, "stand", there.fix, there.at, "sip", "mug")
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


## At one slot's part: holding it while it hangs there, or fixing it once it is on. The player may
## be faster, but they don't drop their tools after a second.
func work(slot: String, hangs: bool) -> void:
	_next.clear()
	if _is_fixing():
		_next = [slot, hangs]
		return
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


## Whether they have only just begun to fix a part, and somebody sees it.
func _is_fixing() -> bool:
	return _about == "work" and figure.hands.does in PilotHands.WORKS and figure.hands.does != "lift" and figure.hands._time < FIXES_FOR and figure.is_seen()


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
	if not figure.is_going() and not _jumps and _puts < 0.0:
		_begin()


## In front of the mirror, turned to whoever looks, and as everybody else sees them.
func at_mirror(at_once := false) -> void:
	_leave_for("mirror", at_once)
	_goal = {"at": CareerShedPlace.MIRROR_SPOT, "way": Vector3.BACK, "act": "stand", "spot": CareerShedPlace.MIRROR_EYE}
	_jumps = true
	_puts = -1.0
	figure.stops()


## Turns to something else. From the mirror and back they don't walk: it is far away.
func _leave_for(about: String, at_once: bool) -> void:
	_jumps = at_once or _about == "mirror" and about != "mirror"
	_next.clear()
	_about = about
	_goes_along(about != "mirror")


func _head_for(place: Dictionary, act: String, spot: Vector3, at: Vector3, hands := "", prop := "") -> void:
	var before := _goal
	_goal = {"at": at, "way": place.way, "act": act, "spot": spot, "hands": hands, "prop": prop}
	_let_go = false
	if _jumps or _puts >= 0.0:
		return
	if figure.is_going() and before.get("at", Vector3.INF).distance_to(at) < SAME:
		# They are on their way there.
		_goal.at = before.at
		return
	if figure.position.distance_to(at) < 0.1 and not figure.is_going():
		_begin()
	elif figure.hands.does == "sip" and not figure.is_going():
		# The coffee doesn't come along.
		_puts = PilotHands.PUTS_ALL
		if figure._act != "sit":
			mug.global_position = figure.to_global(Vector3(0.24, 0.0, -0.36)) + Vector3.DOWN * mug.mesh.get_aabb().position.y
		figure.act(figure._act, to_local(mug.global_position))
		figure.hold("put", mug.mesh)
	else:
		_go()


## Off to where the next thing is to do.
func _go() -> void:
	var from := figure.position
	if figure._act == "sit":
		from = figure.up_at()
		_way = (from - figure.position).normalized()
	var route := _spots.route(from, _way, _goal.at, _goal.way)
	var to: Vector3 = _goal.spot - _goal.at
	# There is no hurry, unless a part hangs there for them.
	_take("", "")
	figure.go(route, atan2(-to.x, -to.z), HURRIES if _goal.act == "lift" else STROLLS, _begin)


## What they came for.
func _begin() -> void:
	_way = _goal.way
	var works: bool = _goal.act in PilotHands.WORKS
	figure.surface = _spots.faces(figure.position + Vector3.UP * 1.5, _goal.spot) if works and _goal.act != "lift" else Vector3.ZERO
	figure.act("work" if works else _goal.act, _goal.spot)
	_take(_goal.act if works else _goal.get("hands", ""), _goal.get("prop", ""))


## Does something with their hands, or nothing with "".
func _take(hands: String, prop: String) -> void:
	figure.hold(hands, PilotProps.mesh(prop) if prop else null)
	mug.visible = prop != "mug"


func _be_there() -> void:
	_jumps = false
	_puts = -1.0
	_wear()
	var to: Vector3 = _goal.spot - _goal.at
	figure.be_at(_goal.at, atan2(-to.x, -to.z))
	_begin()


## Whether they stand on the ship's side of the shed, and turn with it.
func _goes_along(on: bool) -> void:
	var turn := ship.table.rotation.y if on else 0.0
	if figure and not is_equal_approx(turn, rotation.y):
		var before := global_transform
		rotation.y = turn
		var by := global_transform.affine_inverse() * before
		figure.transform = by * figure.transform
		figure.moved(by)
	rotation.y = turn


# --- Every frame ---

func _process(delta: float) -> void:
	if figure == null or _about == "leave":
		return
	if _about in ["frame", "work"]:
		rotation.y = ship.table.rotation.y
		_mind_tilt()
	if _jumps and (not figure.is_seen() or look.arrived() or look._t > 0.5):
		_be_there()
	if _next and not _is_fixing():
		if _next[0] == "":
			at_frame(_next[1])
		else:
			work(_next[0], _next[1])
	if _puts >= 0.0:
		_puts -= delta
		mug.visible = PilotHands.PUTS_ALL - _puts >= PilotHands.PUTS
		if _puts < 0.0:
			_go()
	_show_strap()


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
	_strap.visible = _about == "work" and _goal.has("hold") and figure.hands.does == "lift" and figure.hands._time > 0.5 and not _let_go
	if _strap.visible:
		var hands := (figure.hand_at(0) + figure.hand_at(1)) * 0.5 + Vector3.UP * 0.03
		GarageCrane._stretch(_strap, hands, _goal.hold, 0.03)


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
	_next.clear()
	_puts = -1.0
	if not inside:
		mug.show()
		figure.wear(_who.merged({"covered": true}))
		figure.hide()
		return 0.0
	_goes_along(true)
	var route := _spots.route(figure.position, _way, place.at, place.way)
	var time := DRESSES if _who.pilot not in Portraits.OWN_HEAD else DRESSES * 0.6
	var needs := 0.0 if figure.position.distance_to(place.at) < 0.25 else figure.takes(route, MARCHES)
	if _jumps or needs > LONGEST or figure.hands.does == "sip":
		_cut = [place, DARK]
		return DARK + time + CLIMBS
	_way = place.way
	_take("", "")
	if needs > 0.0:
		figure.go(route, INF, MARCHES)
		time = maxf(time, needs)
	else:
		figure.act("cover")
	figure.hold("cover")
	return time + CLIMBS


## How dark it is while they get to the ship from far away.
func dark() -> float:
	return clampf(1.0 - absf(_cut[1]) / DARK, 0.0, 1.0) if _cut else 0.0


## Gets them to the ship in the dark.
func _cuts(delta: float) -> void:
	var before: float = _cut[1]
	_cut[1] -= delta
	if before > 0.0 and _cut[1] <= 0.0:
		var place: Dictionary = _cut[0]
		_way = place.way
		_take("", "")
		figure.be_at(place.at, atan2(_way.x, _way.z))
		figure.act("cover")
		figure.hold("cover")


## What they do while the trip begins: `time` is 0 when the ship's lamps come on.
func board(time: float, delta: float) -> void:
	if not figure.visible:
		return
	if _cut:
		_cuts(delta)
	rotation.y = ship.table.rotation.y
	var ends := PilotPerson.CLIMBS + PilotPerson.SITS_IN - CLIMBS
	ship.open_cockpit(smoothstep(-CLIMBS - 0.4, -CLIMBS * 0.5, time) * (1.0 - smoothstep(ends - 0.1, ends + 0.15, time)))
	if time < -CLIMBS:
		return
	if not _climbs:
		_climbs = true
		figure.hold("")
		figure.climb(to_local(ship.body.global_transform * CareerShedShip.seat_at()) + Vector3.DOWN * 0.5, 0.0)
		# Whatever is left of it, from here on nobody sees their face.
		figure.wear(_who.merged({"covered": true}))
	if time > ends + 0.08:
		figure.hide()
		ship.open_cockpit(0.0)
