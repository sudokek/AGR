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
const PILOT_WIDE := 128
## How far each part moves over for the advanced page (m). Further forward there is less ship to
## the right of it.
const SLIDES := {"engine": 1.9, "mount": 1.9, "wings": 1.9, "body": 1.4, "cockpit": 0.8, "nose": 0.1}

## The ship's id in ShipBuild, NEW until it is saved.
var id := NEW
var stats: GarageArcadeStats
## Goes to the paint, as a Callable. Left out, the colors are stops here like the parts.
var to_paint := Callable()
## Another view for a stop, by its name, as in GarageLook.spots. With `note` in it, a spot in the
## world, its words stand there.
var views := {}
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
	stops.assign(PARTS)
	if to_paint.is_valid():
		add_stop("paint", {"name": "Paint", "act": "Pick colors", "does": to_paint})
	else:
		stops.append_array(COLORS)
	stops.append_array(["pilot", "name"])
	if id != NEW:
		add_stop("delete", {"name": "Delete", "act": "Delete", "does": _ask_delete, "aside": 1.6})
	add_stop("save", {"name": "Save", "act": "Save", "does": save, "aside": 1.6})
	open(with, choice, first)
	wears.emit(fitted)


## Back from the paint with these colors on.
func wear_colors(choice: Dictionary) -> void:
	for slot in COLORS:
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
	AskBox.ask(look, "Save %s first?" % fitted.name, [["Save", save], ["Don't save", _drop], ["Keep editing", func() -> void: pass]])


func _drop() -> void:
	fitted = _was.duplicate()
	done.emit(id)


func _ask_delete() -> void:
	AskBox.ask(look, "Delete %s?" % _was.name, [["Delete", _delete], ["Keep it", func() -> void: pass]])


func _delete() -> void:
	ShipBuild.delete_ship(id)
	done.emit(ShipBuild.flying())


# --- The buttons ---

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


func names() -> Array[Dictionary]:
	var found := super()
	for one in found:
		if not _is_part():
			# There is nothing on the ship that these would hang on.
			one.at = Garage.in_view(pose(), 3.0 if one.way == "right" else -3.0, 0.0)
		elif one.way == "right" and _is_open():
			one.merge({"at": stats.next_to(one.text, pose(), 0.4), "here": true}, true)
	return found


func tell() -> void:
	var at := now_at()
	var notes := look.notes
	var note := notes.begin(null if _is_open() else views.get(at, {}).get("note", NOTE), 1 if views.has(at) else -1)
	if not at in ["delete", "save"]:
		notes.text(note, _about(at).name, GarageNotes.SMALL, GarageNotes.SOFT)
	if not _is_part():
		stats.put_away()
	match at:
		"name":
			_tell_name(note)
			return
		"delete", "save":
			Garage.fit(notes.text(note, fitted.name if at == "save" else _was.name, GarageNotes.BIG), 420.0)
			notes.act(note, "select", own_stops[at].act, "select")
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
	notes.steps(note, _next_word(-1), _next_word(1))


## The pilot, with the ones that up and down lead to above and below.
func _tell_faces(note: Node) -> void:
	look.notes.either(note, "stats", "M", "F", Portraits.picks_women, "extra")
	look.notes.space(note, 6)
	var faces := look.notes.column(note, 6)
	var all := values("pilot")
	for by: int in [-1, 0, 1]:
		var face := look.notes.face(faces, Portraits.of(all[posmod(all.find(trial.pilot) + by, all.size())]), PILOT_WIDE if by == 0 else PILOT_WIDE / 2)
		face.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if by:
			face.modulate.a = 0.5


func _tell_paint(note: Node) -> void:
	for slot in COLORS:
		var line := look.notes.row(note, 12)
		look.notes.dab(line, GarageArcadeRack.color_on(fitted, slot), 26.0)
		look.notes.text(line, word(slot, fitted[slot]))
	look.notes.space(note, 4)
	look.notes.act(note, "select", own_stops.paint.act, "select")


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


func asked(what: String) -> void:
	if what == "typed" and is_instance_valid(_typing):
		_typing.release_focus.call_deferred()
