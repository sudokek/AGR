class_name CareerShedShop
extends GarageShop
## Putting the first ship together: the garage's shop, but it starts with nothing on. At a slot
## without a part one hangs ready. Once that is on, the next empty slot comes by itself, and when
## none is left the player is shown the whole ship. All of it is old stuff and nothing has a
## price: one part for each slot, changed as often as they like. What money they have is gone
## with it anyway, see Career.build_first().

## The order in which empty slots come up.
const ORDER: Array[String] = ["body", "engine", "mount", "wings", "cockpit", "nose"]
## Seconds a part is seen on the ship before the next one, and between two if all go on at once.
const LOOK_AT_IT := 0.9
const ALL := 0.13
## The camera goes no higher than this, and looks no higher than that, so that whoever works there
## is in the picture (m).
const UNDER_ROOF := 3.45
const LOOKS_AT := 2.55
## Where it stands from a part. As in STOPS, but lower, as the shed's roof is.
const EYES := {
	"engine": Vector3(5.6, 1.6, 2.6), "mount": Vector3(5.7, 2.1, 2.0), "wings": Vector3(5.9, 2.0, 0.8), "body": Vector3(6.4, 1.8, 0.3), "cockpit": Vector3(5.2, 1.6, -1.0), "nose": Vector3(5.4, 1.2, -2.0),
	"main": Vector3(7.0, 2.0, -2.0), "accent": Vector3(7.0, 2.0, -2.0), "glass": Vector3(5.2, 1.6, -1.0), "flame": Vector3(5.6, 1.7, 3.6),
}

## Every slot has its part now.
signal finished

## Whoever holds the parts and fixes them.
var pilot: CareerShedPilot
var _going_on: Tween
## What is still to go on by itself, as [slot, id].
var _rest := []


func _init(on_ship: GarageShip, with_crane: GarageCrane, with_wall: GarageWall) -> void:
	super(on_ship, with_crane, with_wall)
	stops.erase("extra")
	# From the other side, so that the old screen is behind the ship.
	side = -1.0


## Opens where the first part is missing, or at the body of a ship that has all of them. With a
## part from the wall, as {slot, id}, that one hangs ready.
func start(with: GarageLook, choice: Dictionary, part := {}) -> void:
	var first := next_empty(choice)
	open(with, choice, str(part.get("slot", first if first else ORDER[0])))
	if part:
		show_value(part.id)


static func next_empty(choice: Dictionary) -> String:
	for slot in ORDER:
		if choice[slot] == "":
			return slot
	return ""


func _about(at: String) -> Dictionary:
	return super(at).merged({"eye": EYES[at]}, true) if EYES.has(at) else super(at)


func pose() -> Dictionary:
	var there := super()
	there.eye.y = minf(there.eye.y, UNDER_ROOF)
	there.aim.y = minf(there.aim.y, LOOKS_AT)
	return there


# --- Going through them ---

## Only the old kinds: what comes off the racers' own ships is worth more than all they have.
func values(at: String) -> Array:
	return super(at).filter(func(id: Variant) -> bool: return not ShipBuild.is_from_racer(at, id))



func _start_stop() -> void:
	_stop_going_on()
	trial = fitted.duplicate()
	trial.number = ShipBuild.number()
	if trial[now_at()] is String and trial[now_at()] == "" and _is_part():
		trial[now_at()] = CareerShed.cheap[now_at()]
	_hang(false)
	_prepare()


func _hang(new: bool) -> void:
	var bare := ship as CareerShedShip
	bare.over = now_at() if _is_part() and fitted[now_at()] == "" else ""
	# There is no color to see in an engine that is off.
	bare.alive = now_at() == "flame"
	super(new)
	if pilot == null:
		return
	if _is_part():
		pilot.work(now_at(), not is_fitted())
	elif pilot._about != "frame":
		pilot.at_frame(next_empty(fitted) == "")


## It is fixed from the moment on when it is taken.
func _put_on() -> void:
	super()
	if pilot:
		pilot.work(now_at(), false)


func _prepare() -> void:
	if not _is_part():
		return
	var all := values(now_at())
	var at := all.find(trial[now_at()])
	var full := CareerShedShip.whole(trial)
	var ahead := []
	for by in range(1, all.size() / 2 + 1):
		for way: int in [1, -1]:
			ahead.append(full.merged({now_at(): all[posmod(at + by * way, all.size())]}, true))
	GarageShip.prepare(ahead)


func end() -> void:
	_stop_going_on()
	(ship as CareerShedShip).alive = false
	super()


func _stop_going_on() -> void:
	if _going_on:
		_going_on.kill()
		_going_on = null
	_rest.clear()


func select() -> void:
	# A second press doesn't wait for the camera.
	if _rest:
		_put_rest()
		return
	if _going_on:
		_go_on()
		return
	var was_empty: bool = _is_part() and fitted[now_at()] == ""
	super()
	if was_empty and fitted[now_at()] != "":
		_going_on = look.create_tween()
		_going_on.tween_interval(GOES + LOOK_AT_IT)
		_going_on.tween_callback(_go_on)


func _go_on() -> void:
	_stop_going_on()
	var next := next_empty(fitted)
	if next:
		_go_to(next)
	else:
		finished.emit()


## Some part for everything that is still missing, one after the other. What hangs there goes on
## first. Another press puts all of them on at once.
func extra() -> void:
	if _rest:
		_put_rest()
		return
	var hangs := now_at()
	var ready: bool = _going_on == null and _is_part() and fitted[hangs] == ""
	_stop_going_on()
	for slot in ORDER:
		if fitted[slot] == "":
			_rest.append([slot, trial[slot] if ready and slot == hangs else values(slot).pick_random()])
	if _lifting:
		_lifting.kill()
	crane.pull_up()
	look.notes.clear()
	look.notes.set_names([])
	_going_on = look.create_tween()
	for i in _rest.size():
		_going_on.tween_callback(_put_next)
		_going_on.tween_interval(ALL)
	_going_on.tween_callback(_put_rest)


func _put_next() -> void:
	var one: Array = _rest.pop_front()
	fitted[one[0]] = one[1]
	ship.show_ship(fitted)
	fitted.logos = ship.settled()
	took.emit(one[0], one[1])


func _put_rest() -> void:
	while _rest:
		_put_next()
	_stop_going_on()
	finished.emit()


func back() -> void:
	_stop_going_on()
	super()


## The roof is low there.
func _view_by_hand() -> Callable:
	return func() -> Dictionary:
		var there := _spot_of("body")
		var eye := there + _stand().basis * Vector3(-6.6, 1.5, -2.6) * reach
		eye.y = minf(eye.y, UNDER_ROOF)
		return {"eye": eye, "aim": there, "fov": 50.0, "turn": 0.0, "soft": 14.0, "about": there, "zooms": true}


# --- What is said ---

func tell() -> void:
	super()
	if next_empty(fitted) and _is_part():
		look.notes.act(look.notes._note, "stats", "Any parts for the rest", "extra", true, GarageNotes.SMALL)


func _tell_price(note: Node) -> void:
	look.notes.text(note, "On your ship" if is_fitted() else "", GarageNotes.MID, GarageNotes.SOFT)


# --- The pictures along the bottom ---

func _whole(choice: Dictionary) -> Dictionary:
	return CareerShedShip.whole(choice)


## Every part has the paint it came with, until the ship has a color.
func _paint_of(slot: String, id: String, ship_now: Dictionary) -> Material:
	return CareerShedWall.old_paint(slot, id) if ship_now.main == "" else super(slot, id, ship_now)


## The shed is too small for a camera that goes round with the ship.
func drift() -> Vector3:
	return Vector3.ZERO
