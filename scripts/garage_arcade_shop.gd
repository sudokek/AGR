class_name GarageArcadeShop
extends GarageShop
## Making and changing the player's own ships where every part is free. Along the ship go its
## parts, then paint, pilot, name, and what is done with all of it. Nothing is kept until it is
## saved, and leaving with changes asks first. It works on any stand: open_ship() with an id, or
## without one for a new ship, and `done` says when it is over.

## Over: the id of the ship that should be on the stand now, or NEW if a new one wasn't kept.
signal done(id: String)
## The ship looks different now, such as after a part was put on or a letter was typed.
signal wears(choice: Dictionary)

const NEW := GarageShips.NEW
const PILOT_WIDE := 256
## How far each part moves over for the advanced page (m). Further forward there is less ship to
## the right of it.
const SLIDES := {"engine": 1.9, "mount": 1.9, "wings": 1.9, "extra": 1.9, "body": 1.4, "cockpit": 0.8, "nose": 0.1}

## The ship's id in ShipBuild, NEW until it is saved.
var id := NEW
var stats: GarageArcadeStats
## Goes to the paint, as a Callable. Left out, the colors are stops here like the parts.
var to_paint := Callable()
## The cans that are in view at the paint.
var rack: GarageArcadeRack
## Another view for a stop, by its name, as in GarageLook.spots. With `note` in it, a spot in the
## world, its words stand there.
var views := {}
## Keeps what was changed when the player leaves, without asking.
var saves_itself := false
## The parts and the colors that random ones may replace without asking: what a new ship starts
## with, and the last random ones.
var free := {}
var _rolling := false
var _was := {}
var _typing: LineEdit


func _init(on_ship: GarageShip, with_stats: GarageArcadeStats, with_crane: GarageCrane = null, with_wall: GarageWall = null) -> void:
	super(on_ship, with_crane, with_wall)
	stats = with_stats
	leave = _ask_first
	took.connect(_on_took)


func _on_took(_stop: String, _id: Variant) -> void:
	wears.emit(fitted)


## Opens one of the player's own ships, or a new one.
func open_ship(with: GarageLook, which := NEW, first := "") -> void:
	id = which
	var choice := GarageShips.choice_of(id)
	if id == NEW:
		choice.name = next_name()
	_was = choice.duplicate()
	free = {"parts": ShipRandom.only(choice, PARTS), "colors": ShipRandom.only(choice, COLORS)} if id == NEW else {}
	stops.assign(PARTS)
	if to_paint.is_valid():
		add_stop("paint", {"name": "Paint", "act": "Pick colors", "does": to_paint})
	else:
		stops.append_array(COLORS)
	stops.append_array(["pilot", "name"])
	add_stop("save", {"name": "Save", "act": "Save", "does": save, "aside": 1.6})
	open(with, choice, first)
	wears.emit(fitted)


## Back from the paint with these colors on.
func wear_colors(choice: Dictionary) -> void:
	for slot: String in COLORS + ["coats", "logos"]:
		fitted[slot] = choice[slot]


func is_changed() -> bool:
	return fitted != _was


func save() -> void:
	if fitted.name == "":
		fitted.name = next_name()
	var kept := fitted.duplicate()
	kept.erase("ship")
	id = ShipBuild.save_ship(kept, id)
	done.emit(id)


func _ask_first() -> void:
	if not is_changed():
		_drop()
		return
	if saves_itself:
		save()
		return
	AskBox.ask(look, "Save %s first?" % fitted.name, [["Save", save], ["Don't save", _drop], ["Keep editing", func() -> void: pass]])


func _drop() -> void:
	fitted = _was.duplicate()
	done.emit(id)


## Only on the page where it is saved, and only for a ship that has been saved before.
func deletes() -> bool:
	return now_at() == "save" and id != NEW


func _ask_delete() -> void:
	AskBox.ask(look, "Delete %s?" % _was.name, [["Delete", _delete], ["Keep it", func() -> void: pass]])


func _delete() -> void:
	ShipBuild.delete_ship(id)
	done.emit(ShipBuild.flying())


# --- Random ones ---

## At a part it is all parts, at a color all colors.
func randomizes() -> bool:
	return not stats.reading and (_is_part() or _is_color())


func _is_color() -> bool:
	return now_at() in COLORS or now_at() == "paint"


func _ask_random() -> void:
	var kind := "colors" if _is_color() else "parts"
	ShipRandom.ask(look, free.get(kind, {}) == ShipRandom.only(fitted, COLORS if kind == "colors" else PARTS), _randomize.bind(kind))


func _randomize(kind: String) -> void:
	if _rolling:
		return
	var made := ShipRandom.colors(fitted) if kind == "colors" else ShipRandom.parts(fitted)
	# The shapes take a moment, so another thread works them out while everything keeps moving.
	_rolling = true
	var from := fitted
	var task := WorkerThreadPool.add_task(GarageShip.ready_ship.bind(made), true, "A random ship")
	while not WorkerThreadPool.is_task_completed(task):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_rolling = false
	# Left, or changed by hand meanwhile.
	if fitted != from or look.hand != self:
		return
	if kind == "parts":
		ship.show_ship(made)
		made.logos = ship.settled()
	fitted = made
	free[kind] = ShipRandom.only(fitted, COLORS if kind == "colors" else PARTS)
	if _lifting:
		_lifting.kill()
	_start_stop()
	wears.emit(fitted)
	look.follow_hand(not look.is_behind())
	look.retell()


func _tell_random(note: Node) -> void:
	look.notes.act(note, "random", "Randomize colors" if _is_color() else "Randomize parts", "random", true, GarageNotes.SMALL)


# --- The buttons ---

func begin() -> void:
	stats.turned_over.connect(look.follow_hand)
	super()


func end() -> void:
	stats.turned_over.disconnect(look.follow_hand)
	stats.low = 0.0
	stats.put_away()
	super()


func move(way: Vector2i) -> void:
	if stats.reading:
		stats.step(way)
	else:
		super(way)


func select() -> void:
	if stats.reading:
		stats.stop_reading()
	else:
		super()


func extra() -> void:
	if _is_part():
		stats.toggle_reading()
	else:
		super()


func back() -> void:
	if stats.reading:
		stats.stop_reading()
	else:
		super()


# --- The mouse ---

## A click on a can is all it takes: it opens the paint and puts that color on.
func click(at: Vector2) -> void:
	if _can_under(at):
		to_paint.call()
		look.hand.click(at)
	else:
		super(at)


func point(at: Vector2) -> void:
	var can := _can_under(at)
	if can:
		look.notes.set_names([GarageArcadeRack.name_of(can, look)])
	else:
		super(at)


func _can_under(at: Vector2) -> Dictionary:
	return rack.can_under(look, at) if rack and now_at() == "paint" else {}


# --- What is seen and said ---

func pose() -> Dictionary:
	if views.has(now_at()):
		return views[now_at()]
	if _is_open():
		return Garage.slid(super(), SLIDES[now_at()] * reach * side, 1.0 * reach, 1.25)
	return Garage.slid(super(), Garage.crowding(look, 0.34, 430.0) * 5.4 * reach * side)


## Whether the advanced page is there, which is about parts and nothing else.
func _is_open() -> bool:
	return stats.advanced and _is_part()


func tell() -> void:
	fill_tray()
	stats.low = look.notes.tray.room()
	var at := now_at()
	var notes := look.notes
	var note := notes.begin(null if _is_open() else views.get(at, {}).get("note", NOTE), 1 if views.has(at) else -1)
	if at != "save":
		notes.text(note, _about(at).name, GarageNotes.SMALL, GarageNotes.SOFT)
	if not _is_part():
		stats.put_away()
	match at:
		"name":
			_tell_name(note)
			return
		"save":
			Garage.fit(notes.text(note, fitted.name, GarageNotes.BIG), 420.0)
			notes.act(note, "select", own_stops[at].act, "select")
			if deletes():
				notes.act(note, "delete", "Delete", "delete")
			return
		"paint":
			_tell_paint(note)
			return
		"pilot":
			_tell_faces(note)
	var line := notes.row(note, 14)
	notes.text(line, word(at, trial[at]), GarageNotes.BIG)
	if at in COLORS and trial[at] != ShipPaint.OWN:
		notes.dab(line, ShipPaint.SLOTS[at][trial[at]][1])
	if _is_part():
		notes.text(note, ShipTune.words(ShipTune.part(at, trial[at])), GarageNotes.SMALL)
		notes.space(note, 4)
		stats.put_in(note)
		stats.show_ship(trial, fitted)
		notes.space(note, 4)
	# The line stays when there is nothing to do, so that nothing jumps.
	if is_fitted():
		var there := notes.text(note, "On the ship", GarageNotes.MID, GarageNotes.SOFT)
		there.custom_minimum_size.y = GarageNotes.ICON
		there.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		notes.act(note, "select", _what_select_does(), "select")
	if can_paint():
		notes.act(note, "third", "Paint by hand", "hand")
	if randomizes():
		_tell_random(note)


## The pilot who is picked, large.
func _tell_faces(note: Node) -> void:
	look.notes.either(note, "stats", "M", "F", Portraits.picks_women, "extra")
	look.notes.space(note, 6)
	look.notes.face(note, Portraits.of(trial.pilot), PILOT_WIDE).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func _tell_paint(note: Node) -> void:
	for slot in COLORS:
		var line := look.notes.row(note, 12)
		look.notes.dab(line, GarageArcadeRack.color_on(fitted, slot), 26.0)
		look.notes.text(line, word(slot, fitted[slot]))
	look.notes.space(note, 4)
	look.notes.act(note, "select", own_stops.paint.act, "select")
	look.notes.act(note, "third", "Paint by hand", "hand")
	_tell_random(note)


# --- The name ---

## Typing goes on until Enter, Esc, or either button of the controller. A keyboard can be used
## for it while the controller is in the player's hands.
func _type_name() -> void:
	var note := look.notes.begin(NOTE)
	look.notes.text(note, STOPS.name.name, GarageNotes.SMALL, GarageNotes.SOFT)
	var line := look.notes.field(note, fitted.name, LONGEST_NAME, _named)
	line.custom_minimum_size.x = 430.0
	line.text_changed.connect(func(words: String) -> void: wears.emit(fitted.merged({"name": words}, true)))
	line.gui_input.connect(_end_typing.bind(line))
	look.notes.act(note, "select", "Done", "typed")
	look.notes.arrive(true)
	_typing = line
	line.grab_focus()
	line.edit()


func _end_typing(event: InputEvent, line: LineEdit) -> void:
	if event is InputEventJoypadButton and event.is_pressed() and event.is_action("ui_accept") or event.is_action_pressed("ui_cancel"):
		line.accept_event()
		line.release_focus.call_deferred()


func can_paint() -> bool:
	return now_at() == "paint" or super()


func asked(what: String) -> void:
	if what == "typed" and is_instance_valid(_typing):
		_typing.release_focus.call_deferred()
	elif what == "delete" and deletes():
		_ask_delete()
	elif what == "random" and randomizes():
		_ask_random()
	else:
		super(what)
