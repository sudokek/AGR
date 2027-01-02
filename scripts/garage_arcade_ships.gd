class_name GarageArcadeShips
extends GarageShips
## Going through ships in the arcade: the one on the stand is the one that races, so there is
## nothing to press. Left and right bring the next one. What lies above and below is up to whoever
## opens it, as `ways`.

## Where up and down lead, by "up" and "down": {name, at, does}. `at` is where the name hangs,
## `does` a Callable. Left out, there is nothing that way.
var ways := {}
## Things of the place that can be clicked from here, by their spot in GarageLook: a Callable each.
## A thing that a way leads to is named after it: {"spot": "down"}.
var things := {}
var stats: GarageArcadeStats
## What the first button (`pick`) does with one of the player's own and with a ready-made one, in
## words. With "" it does nothing there.
var own_words := "Change it"
var ready_words := "Paint it"
## Where the words stand, right of the ship: in heights of the screen from its middle.
var beside := Vector2(0.37, -0.2)
## Which way the ship's nose points to begin with: to the front, and a bit to the left.
const NOSE := 2.8
## How far the ship moves over for the advanced page (m).
var slides := 2.3
## Gives one of the racers' ships the colors back that it came in, as a Callable. Only with the
## mouse: the buttons are taken, and the paint has it on one too.
var revert := Callable()


func _init(on_ship: GarageShip, with_stats: GarageArcadeStats) -> void:
	super(on_ship)
	stats = with_stats
	hold_step = 0.1
	eye = Vector3(5.6, 3.6, 13.4)
	aim = Vector3(1.1, 2.3, 0)
	turn = NOSE


func begin() -> void:
	stats.turned_over.connect(look.follow_hand)
	super()


func end() -> void:
	stats.turned_over.disconnect(look.follow_hand)
	stats.put_away()
	super()


func move(way: Vector2i) -> void:
	if stats.reading:
		stats.step(way)
	elif way.x:
		super(way)
	elif Garage.is_fresh(look):
		_go("up" if way.y < 0 else "down")


func _go(way: String) -> void:
	if ways.has(way):
		(ways[way].does as Callable).call()


func select() -> void:
	if stats.reading:
		stats.stop_reading()
	elif id_now() == NEW or _pick_words():
		super()


func asked(what: String) -> void:
	if what == "revert":
		revert.call(id_now())


func _pick_words() -> String:
	return own_words if _is_own() else ready_words


## The second button reads the stats, as it always did in the garage.
func extra() -> void:
	if id_now() != NEW:
		stats.toggle_reading()


func back() -> void:
	if stats.reading:
		stats.stop_reading()
	else:
		super()


func click(at: Vector2) -> void:
	var spot := str(look.thing_at(at).get("spot", ""))
	if spot == "ship":
		select()
	elif ways.has(spot):
		_go(spot)
	elif things.has(spot):
		(things[spot].does as Callable).call()


## The name of what the mouse is on lights up, or hangs over it if it had none.
func point(at: Vector2) -> void:
	var lit := look.notes.hover
	var tags := names()
	var spot := str(look.thing_at(at).get("spot", "")) if lit == "" else ""
	if things.has(spot):
		tags.append({"spot": spot, "text": things[spot].name, "way": "", "at": things[spot].at})
	look.notes.set_names(tags)
	look.notes.hover = spot if ways.has(spot) or things.has(spot) else lit


func pose() -> Dictionary:
	return Garage.slid(super(), slides if _is_open() else Garage.crowding(look, beside.x, 390.0) * 11.0)


func names() -> Array[Dictionary]:
	var found := super()
	for one in found:
		one.at = Garage.in_view(pose(), 3.0 if one.way == "right" else -3.0, 0.14)
		one.still = true
		if one.way == "right" and _is_open():
			one.merge({"at": stats.next_to(one.text, pose(), 0.14), "here": true}, true)
	for way: String in ways:
		found.append({"spot": way, "text": ways[way].name, "way": way, "at": ways[way].at, "here": true})
	return found


## Whether the advanced page is there, which a ship that isn't made yet doesn't have.
func _is_open() -> bool:
	return stats.advanced and id_now() != NEW


func tell() -> void:
	_show_groups()
	var notes := look.notes
	var note := notes.begin() if _is_open() else notes.begin(Garage.in_view(pose(), beside.x, beside.y), 1)
	if id_now() == NEW:
		stats.put_away()
		notes.text(note, "New ship", GarageNotes.BIG)
		notes.text(note, "Put together from parts", GarageNotes.MID, GarageNotes.SOFT)
		notes.text(note, "Until then you race %s." % ShipBuild.choice_of(ShipBuild.flying()).name, GarageNotes.SMALL, GarageNotes.SOFT)
		notes.space(note, 6)
		if make.is_valid():
			notes.act(note, "select", "Make it", "select")
		return
	var choice := ship.choice
	var line := notes.row(note, 16)
	if not _is_own():
		notes.face(line, Portraits.in_ship(choice), 84)
	var words := notes.column(line, -4)
	var all := ids.filter(func(one: String) -> bool: return one != NEW)
	notes.text(words, "%s, %d of %d" % ["Your own ship" if _is_own() else "Ready-made", all.find(id_now()) + 1, all.size()], GarageNotes.SMALL, GarageNotes.SOFT)
	Garage.fit(notes.text(words, choice.name, GarageNotes.NAME), 260.0 if stats.advanced else 330.0)
	var driver := "" if _is_own() else str(Pilot.file().ships.get(id_now(), {}).get("driver", ""))
	if driver:
		notes.text(words, driver, GarageNotes.SMALL)
	notes.space(note, 6)
	stats.put_in(note)
	stats.show_ship(choice)
	notes.space(note, 6)
	if pick.is_valid() and _pick_words():
		notes.act(note, "select", _pick_words(), "select")
	if revert.is_valid() and ShipBuild.is_repainted(choice):
		notes.act(note, "", "Revert", "revert", true, GarageNotes.SMALL)
