class_name GarageShop
extends GarageHand
## Changing a ship on the ship itself. Everything that fits a place of it lies along the bottom of
## the screen in pictures (GarageTray): left and right go through them, up and down go along the
## ship from its engines to its nose and on to its colors, and a click goes to any of them. What
## is looked at hangs over its place on a crane until the player takes it, with what the ship is
## like before and after.
## Without more being said everything is free, and the ship with its changes is in `fitted`.

const PARTS: Array[String] = ["engine", "mount", "wings", "extra", "body", "cockpit", "nose"]
const COLORS: Array[String] = ["main", "accent", "glass", "flame"]
## Every stop there is. near: the part it is about. eye: where the camera stands, from there (m).
## aside: how far left of the middle of the picture the part is, so that its words have room.
const STOPS := {
	"engine": {"name": "Engines", "near": "engine", "eye": Vector3(5.4, 1.7, 3.2), "aside": 1.9},
	"mount": {"name": "Engine position", "near": "engine", "eye": Vector3(5.2, 2.9, 2.6), "aside": 1.9},
	"wings": {"name": "Wings", "near": "wings", "eye": Vector3(4.9, 3.9, 0.8), "aside": 1.9},
	"extra": {"name": "Extra", "near": "extra", "eye": Vector3(4.9, 3.9, 1.4), "aside": 1.9},
	"body": {"name": "Body", "near": "body", "eye": Vector3(6.6, 1.9, 0.4), "aside": 1.9},
	"cockpit": {"name": "Cockpit", "near": "cockpit", "eye": Vector3(4.6, 2.2, -1.2), "aside": 1.2},
	"nose": {"name": "Nose", "near": "nose", "eye": Vector3(4.8, 1.3, -2.6), "aside": 1.3},
	"main": {"name": "Main color", "near": "cockpit", "eye": Vector3(8.4, 3.2, -2.9), "aside": 1.9},
	"accent": {"name": "Accent color", "near": "cockpit", "eye": Vector3(8.4, 3.2, -2.9), "aside": 1.9},
	"glass": {"name": "Cockpit color", "near": "cockpit", "eye": Vector3(4.6, 2.2, -1.2), "aside": 1.2},
	"flame": {"name": "Flame color", "near": "engine", "eye": Vector3(5.6, 1.8, 4.6), "aside": 1.9},
	"pilot": {"name": "Pilot", "near": "cockpit", "eye": Vector3(4.6, 2.2, -1.2), "aside": 1.2},
	"number": {"name": "Racing number", "near": "body", "eye": Vector3(8.4, 3.2, -2.9), "aside": 1.9},
	"name": {"name": "Name", "near": "body", "eye": Vector3(8.4, 3.2, 2.9), "aside": 1.9},
}
const LONGEST_NAME := 16
## How many times as far off the camera stands for a part, so that the crane is in the picture,
## and how much higher it looks for that (m).
const FARTHER := 1.32
const LOOKS_UP := 0.3
## Where the note stands, as a share of the screen.
const NOTE := Vector2(0.695, 0.1)
## Seconds a part comes down in, and seconds it goes onto the ship in.
const COMES := 0.22
const GOES := 0.2
## How close to a part (px at 900 lines) a click still means it.
const CLICK := 170.0
## A held direction goes along the ship slower than through the parts.
const STEP_ALONG := 0.22
const STEP_PARTS := 0.11

## Something was put on: which stop, and what.
signal took(stop: String, id: Variant)

var ship: GarageShip
## May be left out: then the part floats, or there is no wall to pick from.
var crane: GarageCrane
var wall: GarageWall
## The stops in order. Add "pilot", "number" or "name", or take some away, before open().
var stops: Array[String] = PARTS + COLORS
## Those of them that this ship has, and which of them the player is at.
var here: Array[String] = []
var stop := 0
## What the parts are picked for, one of GarageGroups.GROUPS.
var group := ""
## The ship as it is, and as it would be with what is looked at.
var fitted := {}
var trial := {}
## What a thing costs, as a Callable (stop, id), 0 if nothing. Left out if everything is free.
var price := Callable()
## Whether a part is the player's already, as a Callable (stop, id).
var owned := Callable()
## How much money there is, as a Callable.
var money := Callable()
## What happens when something is picked, as a Callable (stop, id, trial) that says whether it
## was put on. Left out, it always is.
var take := Callable()
## What back does, as a Callable. Left out, the shop closes. Otherwise whoever is called closes
## it with GarageLook.give_back(), at once or after a question.
var leave := Callable()
## Writes more under the numbers, as a Callable (note, fitted, trial).
var more := Callable()
## Stops of the caller's own, see add_stop().
var own_stops := {}
## Closer than 1 brings the camera nearer, for places with little room. `side` -1 looks at the
## ship from its other side.
var reach := GarageShip.NEARER
var side := 1.0
var _lifting: Tween
var _last_step := 0


func _init(on_ship: GarageShip, with_crane: GarageCrane = null, with_wall: GarageWall = null) -> void:
	ship = on_ship
	crane = with_crane
	wall = with_wall
	hold_step = STEP_PARTS


## Adds a stop that isn't a part or a color, after all others: something else that can be done
## to this ship. `what` is as in STOPS, and also
##   says  a line under its name, if there is something to say
##   act   what the first button does there, in words, and `does`, the Callable that does it
func add_stop(id: String, what: Dictionary) -> void:
	own_stops[id] = {"near": "cockpit", "eye": Vector3(8.4, 3.2, -2.9), "aside": 1.9}.merged(what, true)
	stops.append(id)


func _about(at: String) -> Dictionary:
	return own_stops.get(at, STOPS.get(at, {}))


## A ship nobody has touched yet, for open(). It has no name until one is given.
static func new_ship() -> Dictionary:
	return ShipBuild.START.merged({"ship": "custom"})


## The name a ship gets if nobody names it: "Ship 1", or the next number that is free.
static func next_name() -> String:
	var taken := ShipBuild.ships().values().map(func(one: Dictionary) -> String: return one.name)
	var n := 1
	while "Ship %d" % n in taken:
		n += 1
	return "Ship %d" % n


## Starts with this ship. A ready-made one only has colors to change. `first` is the stop it
## opens at.
func open(with: GarageLook, choice: Dictionary, first := "") -> void:
	fitted = choice.duplicate()
	var ready_made := GarageShip.is_ready_made(choice)
	here.assign(stops.filter(func(one: String) -> bool: return one in COLORS or not ready_made and (_is_plain(one) or values(one).size() > 1)))
	stop = maxi(here.find(first), 0)
	with.take(self)


func begin() -> void:
	var tray := look.notes.tray
	tray.picked.connect(_on_picked)
	tray.turned_to.connect(_on_turned)
	tray.rolled.connect(roll)
	_start_stop()


func end() -> void:
	var tray := look.notes.tray
	tray.picked.disconnect(_on_picked)
	tray.turned_to.disconnect(_on_turned)
	tray.rolled.disconnect(roll)
	tray.hide()
	tray.over = 0.0
	look.notes.groups.hide()
	if _lifting:
		_lifting.kill()
	ship.show_ship(fitted)
	if crane:
		crane.pull_up()
	if wall:
		wall.show_parts(fitted, owned)


# --- What there is at a stop ---

func values(at: String) -> Array:
	if ShipBuild.SLOTS.has(at):
		return ShipBuild.SLOTS[at].keys()
	match at:
		"pilot":
			return Portraits.to_pick(trial.get("pilot", Portraits.MASKED))
		"number":
			return range(ShipBuild.NUMBERS)
		"name":
			return []
	return ShipPaint.SLOTS[at].keys() if ShipPaint.SLOTS.has(at) else []


## Those of them that are in the group the player picked, the best first.
func in_group(at: String) -> Array:
	var all := values(at)
	return GarageGroups.of(all, group, func(id: String) -> Dictionary: return ShipTune.part(at, id), 1) if _grouped(at, all) else all


func _grouped(at: String, all: Array) -> bool:
	return ShipBuild.SLOTS.has(at) and all.size() >= GarageGroups.WORTH_IT


func groups() -> bool:
	return _grouped(now_at(), values(now_at()))


## Only the pictures change, and the part that is looked at stays.
func pick_group(to: String) -> void:
	group = to
	look.retell()
	_prepare()


static func word(at: String, id: Variant) -> String:
	if ShipBuild.SLOTS.has(at):
		return ShipBuild.SLOTS[at][id].name
	match at:
		"pilot":
			return Portraits.PILOTS[id]
		"number":
			return ShipBuild.plate(id)
		"name":
			return id
	return ShipPaint.SLOTS[at][id][0]


## Whether there is nothing to go through at a stop, only something to do.
func _is_plain(at: String) -> bool:
	return at == "name" or own_stops.has(at)


func now_at() -> String:
	return here[stop]


## What is on the ship at a stop.
func _on_ship(at: String) -> Variant:
	return ShipBuild.number() if at == "number" else fitted[at]


func _is_part() -> bool:
	return ShipBuild.SLOTS.has(now_at())


func is_fitted() -> bool:
	return _is_plain(now_at()) or trial[now_at()] == _on_ship(now_at())


# --- Going through them ---

func move(way: Vector2i) -> void:
	if way.y:
		hold_step = STEP_ALONG
		stop = posmod(stop + way.y, here.size())
		_start_stop()
		look.follow_hand()
		return
	var all := in_group(now_at())
	if all.is_empty():
		return
	hold_step = STEP_PARTS
	var at := all.find(trial[now_at()])
	show_value(all[posmod(at + way.x, all.size()) if at >= 0 else 0])


## The wheel goes through what there is, as left and right do.
func roll(way: int) -> void:
	if not look.is_busy():
		move(Vector2i(way, 0))


## Hangs this part or shows this color, at the stop where the player is.
func show_value(id: Variant) -> void:
	if now_at() in COLORS:
		trial = ShipPaint.under_can(trial, now_at())
	trial[now_at()] = id
	_hang(true)
	# Another engine position can be at the other end of the ship.
	look.follow_hand(not look.is_behind())
	_prepare()


## At the pilot the second button changes from men to women and back.
func extra() -> void:
	if now_at() == "pilot":
		show_value(Portraits.swap_picks())


func _start_stop() -> void:
	trial = fitted.duplicate()
	trial.number = ShipBuild.number()
	_hang(false)
	_prepare()


## Works out the next few parts ahead, the nearest first, so that none is late.
func _prepare() -> void:
	# This also makes M or F go by the pilot who is shown, see Portraits.to_pick().
	var all := in_group(now_at())
	if not _is_part():
		return
	var at := all.find(trial[now_at()])
	var ahead := []
	for by in range(1, all.size() / 2 + 1):
		for way: int in [1, -1]:
			ahead.append(trial.merged({now_at(): all[posmod(at + by * way, all.size())]}, true))
	GarageShip.prepare(ahead)


## Puts what is looked at on the crane, over its place on the ship. A part that is on the ship
## sits where it belongs, without chains.
func _hang(new: bool) -> void:
	var other := _is_part() and not is_fitted()
	ship.show_ship(trial, now_at() if other else "")
	if wall:
		wall.show_parts(fitted, owned, [now_at(), trial[now_at()]] if other else [])
	if _lifting:
		_lifting.kill()
	if not other:
		if crane:
			crane.pull_up()
		return
	# It comes down from above and stops short of the ship. In a hurry it is there at once.
	var hurry := Time.get_ticks_msec() - _last_step < 300
	_last_step = Time.get_ticks_msec()
	if not new or hurry:
		_lift(1.0)
		return
	_lift(2.6)
	_lifting = look.create_tween()
	_lifting.tween_method(_lift, 2.6, 1.0, COMES).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _lift(to: float) -> void:
	if crane:
		crane.hang(ship, to)
	else:
		ship.lift = to


func select() -> void:
	var at := now_at()
	if at == "name":
		_type_name()
		return
	if own_stops.has(at):
		(own_stops[at].does as Callable).call()
		return
	if is_fitted():
		return
	var id: Variant = trial[at]
	if at in COLORS:
		fitted = ShipPaint.under_can(fitted, at)
	if _is_part():
		trial.logos = ship.settled()
	if take.is_valid():
		if not take.call(at, id, trial):
			return
	elif not can_pay():
		return
	if at == "number":
		ShipBuild.set_number(id)
	else:
		fitted[at] = id
	if _is_part():
		fitted.logos = trial.logos
		_put_on()
	elif wall:
		wall.show_parts(fitted, owned)
	took.emit(at, id)
	look.retell()


## Down onto the ship, and the chains go up.
func _put_on() -> void:
	if _lifting:
		_lifting.kill()
	_lifting = look.create_tween()
	_lifting.tween_method(_lift, 1.0, 0.0, GOES).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_lifting.tween_callback(func() -> void: _hang(false))


# --- Painting by hand ---

func can_paint() -> bool:
	return now_at() in COLORS


func asked(what: String) -> void:
	if what == "hand" and can_paint():
		_by_hand()


## Part by part, and with logos, as ShipPainter does it. Back leads to the colors here again.
func _by_hand() -> void:
	var painter := ShipPainter.new(ship)
	painter.view = _view_by_hand()
	painter.painted.connect(func(now: Dictionary) -> void:
		for what: String in ["coats", "logos"]:
			if not take.is_valid() or take.call(what, now[what], now):
				fitted[what] = now[what]
		took.emit("coats", fitted.coats))
	painter.leave = func() -> void: look.take(self)
	painter.open(look, _whole(trial))


## Where the camera stands for that, as a Callable, or none for where it always does.
func _view_by_hand() -> Callable:
	return Callable()


func cost() -> int:
	return price.call(now_at(), trial[now_at()]) if price.is_valid() else 0


func can_pay() -> bool:
	return cost() == 0 or not money.is_valid() or cost() <= int(money.call())


func back() -> void:
	if leave.is_valid():
		leave.call()
	else:
		look.give_back()


# --- The camera ---

## Where a stop's part is, in the space the player looks around in.
func _spot_of(at: String) -> Vector3:
	return _stand() * ship.spot(_about(at).near)


func _stand() -> Transform3D:
	return look.space.global_transform.affine_inverse() * ship.global_transform


func drift() -> Vector3:
	return _stand().basis * ship.drift(_about(now_at()).get("near", "body")) if _is_part() or now_at() in COLORS else Vector3.ZERO


func is_turned() -> float:
	return smoothstep(0.15, 1.1, ship.is_round()) if _is_part() or now_at() in COLORS else 0.0


func pose() -> Dictionary:
	var what := _about(now_at())
	var turn := _stand().basis
	var there := _spot_of(now_at())
	var eye: Vector3 = what.eye * Vector3(side, 1, 1) * reach
	# The part stands left of the middle, so that there is room for its numbers.
	var aside: float = what.aside
	var up := 0.75 + (LOOKS_UP if _is_part() else 0.0)
	return {"eye": there + turn * eye, "aim": there + turn * Vector3(0, up, -aside * side) * reach, "fov": 47.0, "turn": 0.0, "soft": 11.0 * reach,
		"about": there, "far": FARTHER if _is_part() else 1.0, "zooms": true}


# --- What is said ---

func tell() -> void:
	fill_tray()
	var at := now_at()
	var notes := look.notes
	var note := notes.begin(NOTE)
	if own_stops.has(at):
		notes.text(note, own_stops[at].name, GarageNotes.BIG)
		if own_stops[at].get("says"):
			notes.text(note, own_stops[at].says, GarageNotes.MID, GarageNotes.SOFT)
		notes.act(note, "select", own_stops[at].act, "select")
		return
	notes.text(note, STOPS[at].name, GarageNotes.SMALL, GarageNotes.SOFT)
	if at == "name":
		_tell_name(note)
		return
	if at == "pilot":
		notes.either(note, "stats", "M", "F", Portraits.picks_women, "extra")
	var line := notes.row(note, 14)
	notes.text(line, _title(), GarageNotes.BIG)
	if at in COLORS and trial[at] != ShipPaint.OWN:
		notes.dab(line, ShipPaint.SLOTS[at][trial[at]][1])
	_tell_price(note)
	if _is_part():
		notes.space(note, 6)
		notes.stats(note, ShipTune.points_of(fitted), ShipTune.points_of(trial))
		if more.is_valid():
			more.call(note, fitted, trial)
		notes.space(note, 8)
	_tell_acts(note)


## What is looked at, by its name.
func _title() -> String:
	return word(now_at(), trial[now_at()])


## What the buttons do with what is looked at.
func _tell_acts(note: Node) -> void:
	if not is_fitted():
		look.notes.act(note, "select", _what_select_does(), "select", can_pay())
	if can_paint():
		look.notes.act(note, "third", "Paint by hand", "hand")


func _tell_price(note: Node) -> void:
	var words := "On your ship" if is_fitted() else ""
	var color := GarageNotes.SOFT
	if not is_fitted() and _is_part() and price.is_valid():
		var mine: bool = owned.is_valid() and owned.call(now_at(), trial[now_at()])
		words = "Yours" if mine else "%s credits" % Career.count(cost())
		color = GarageNotes.GOOD if mine else GarageNotes.YOU
	# The line stays there when it is empty, so that nothing jumps.
	look.notes.text(note, words, GarageNotes.MID, color)


func _what_select_does() -> String:
	if now_at() in COLORS:
		return "Paint it"
	if not _is_part():
		return "Take it"
	if not can_pay():
		return "%s credits short" % Career.count(cost() - int(money.call()))
	return "Buy it" if cost() > 0 else "Put it on"


# --- The pictures along the bottom ---

## Fills the tray with what there is at this stop.
func fill_tray() -> void:
	var tray := look.notes.tray
	var at := now_at()
	var names: Array[String] = []
	for one in here:
		names.append(_about(one).name)
	var items: Array[Dictionary] = []
	var all := [] if _is_plain(at) else in_group(at)
	var ship_now := _whole(trial)
	for id: Variant in all:
		var one := _picture_of(at, id, ship_now)
		if _is_part() and price.is_valid():
			one.merge(_price_tag(at, id))
		items.append(one)
	tray.show_tabs(names, stop)
	tray.show_row(_tray_key(at, ship_now), items, all.find(trial.get(at)), all.find(_on_ship(at)) if all else -1)
	tray.over = GarageGroups.OVER if groups() else 0.0
	if groups():
		look.notes.groups.show_at(group, Vector2(tray.position.x + tray.size.x * 0.5, tray.position.y - GarageGroups.OVER), true)
	else:
		look.notes.groups.hide()


## The pictures only change along with the stop and the ship's colors, or with the whole ship
## where they show all of it.
func _tray_key(at: String, ship_now: Dictionary) -> String:
	var key := "%s %s %s" % [at, Portraits.picks_women if at == "pilot" else false, group]
	if ShipBuild.SLOTS.has(at):
		key += " %s %s %s %s" % [ship_now.main, ship_now.accent, ship_now.glass, ship_now.flame]
	return key + " " + GarageShip._fit_name(ship_now.merged({"mount": ""}, true)) + str(ship_now.nose, ship_now.cockpit) if at == "mount" else key


## The ship with something in every slot.
func _whole(choice: Dictionary) -> Dictionary:
	return choice


func _paint_of(_slot: String, _id: String, ship_now: Dictionary) -> Material:
	return ShipPaint.from_tones(ShipPaint.PARTS_PAINT, ship_now)


func _picture_of(at: String, id: Variant, ship_now: Dictionary) -> Dictionary:
	if ShipBuild.SLOTS.has(at):
		return GarageTray.part(at, id, ship_now, _paint_of(at, id, ship_now))
	match at:
		"pilot":
			return {"kind": "face", "picture": Portraits.of(id)}
		"number":
			return {"kind": "word", "letters": ShipBuild.plate(id)}
	return {"kind": "color", "color": GarageArcadeRack.color_on(ship_now.merged({at: id}, true), at), "word": word(at, id)}


## What a part costs, in small print under its picture.
func _price_tag(at: String, id: Variant) -> Dictionary:
	if fitted[at] == id or owned.is_valid() and owned.call(at, id):
		return {"less": "Yours", "less_color": GarageNotes.GOOD}
	var needs := int(price.call(at, id))
	return {"less": Career.count(needs), "less_color": GarageNotes.YOU if not money.is_valid() or needs <= int(money.call()) else GarageNotes.BAD}


## A click shows it, and one on what is shown already puts it on. Colors are free, so they go on
## with the first one.
func _on_picked(index: int) -> void:
	if look.is_busy():
		return
	var id: Variant = in_group(now_at())[index]
	if trial[now_at()] == id:
		select()
	else:
		show_value(id)
		if now_at() in COLORS:
			select()


func _on_turned(index: int) -> void:
	if not look.is_busy() and index != stop:
		_go_to(here[index])


# --- The name ---

func _tell_name(note: Node) -> void:
	look.notes.text(note, fitted.name if fitted.name else next_name(), GarageNotes.BIG)
	look.notes.act(note, "select", "Change it", "select")


func _type_name() -> void:
	var note := look.notes.begin(NOTE)
	look.notes.text(note, STOPS.name.name, GarageNotes.SMALL, GarageNotes.SOFT)
	var line := look.notes.field(note, fitted.name if fitted.name else next_name(), LONGEST_NAME, _named)
	look.notes.arrive(true)
	line.grab_focus()
	line.edit()


func _named(words: String) -> void:
	if words != "":
		fitted.name = words
		if take.is_valid():
			take.call("name", words, fitted)
		took.emit("name", words)
	if look and look.hand == self:
		look.retell.call_deferred()


# --- The mouse ---

func point(at: Vector2) -> void:
	var part := _part_under(at) if _stop_under(at) == "" else {}
	var tags: Array[Dictionary] = []
	if part:
		tags.append({"spot": "part", "text": word(part.slot, part.id), "way": "", "at": look.space.to_local(part.at)})
	var lit := look.notes.hover
	look.notes.set_names(tags)
	look.notes.hover = lit


func _part_under(at: Vector2) -> Dictionary:
	return wall.part_at(look.camera.project_ray_origin(at), look.camera.project_ray_normal(at)) if wall and not GarageShip.is_ready_made(fitted) else {}


## A click on a part of the ship goes there, or takes what hangs there. One on the wall brings
## that part.
func click(at: Vector2) -> void:
	var part := _part_under(at)
	var best := _stop_under(at)
	if best == now_at() and not is_fitted():
		select()
	elif best and best != now_at():
		_go_to(best)
	elif part and part.slot in here:
		if part.slot != now_at():
			_go_to(part.slot)
		show_value(part.id)


func _go_to(at: String) -> void:
	stop = here.find(at)
	_start_stop()
	look.follow_hand()


func _stop_under(at: Vector2) -> String:
	var best := ""
	var near := CLICK * look.camera.get_viewport().get_visible_rect().size.y / 900.0
	for one in here:
		if one not in PARTS or one == "mount":
			continue
		var there := look.space.to_global(_spot_of(one))
		if look.camera.is_position_behind(there):
			continue
		var far := look.camera.unproject_position(there).distance_to(at)
		if far < near:
			near = far
			best = one
	return "mount" if best == "engine" and now_at() == "mount" else best
