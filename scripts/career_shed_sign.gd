class_name CareerShedSign
extends GarageHand
## Who the player is, before anything else in a career. At the shed's mirror they pick the
## portrait everybody will know them by, the face under it where a helmet hides all of one, their
## own name and the name they race under. The pictures are along the bottom, as with a ship's
## parts. Nothing of it is saved before they sign, and nobody can change it after that.

signal signed

const STOPS := {"portrait": "Portrait", "face": "Face underneath", "name": "Your name", "racer": "Racer name", "sign": "Sign"}
const LONGEST := {"name": 24, "racer": 12}
const NOTE := Vector2(0.62, 0.2)
const STEP := 0.12
## How far the camera is from a bare face (m).
const CLOSE := Vector3(0.3, 0.03, 1.15)
const FIRST_NAMES := ["Alex", "Robin", "Sam", "Jules", "Remy", "Noor", "Kai", "Ash", "Quinn", "Rowan", "Mika", "Toni", "Rene", "Sasha", "Dana", "Ellis", "Marlow", "Indra", "Yuri", "Ira"]
const LAST_NAMES := ["Hale", "Okoro", "Varga", "Lindqvist", "Mercer", "Tanaka", "Sorrel", "Bell", "Castellan", "Ibarra", "Novak", "Reyes", "Holt", "Dray", "Kowal", "Strand", "Osei", "Marsh", "Petrov", "Lund"]
const RACER_NAMES := ["Ember", "Halo", "Vector", "Sable", "Cinder", "Flint", "Static", "Wraith", "Tempest", "Slate", "Ricochet", "Mako", "Cobalt", "Saber", "Hex", "Lumen", "Basalt", "Echo", "Nomad", "Dagger", "Cipher", "Fuse", "Tundra", "Nightfall", "Overcast", "Hollow", "Sundog", "Longshot", "Relay", "Quartz", "Undertow", "Marrow"]

## Who they are so far: `pilot`, `woman`, `head`, `own_name` and `racer`, as Career keeps them.
var who := {}
var place: CareerShedPlace
var pilot: CareerShedPilot
## What back does.
var leave := Callable()
var here: Array[String] = []
var stop := 0
var _typing: LineEdit
## Whether typing ended with Enter or "Done", which goes on to the next page.
var _goes_on := false
## Why the last name that was typed can't be had.
var _trouble := ""


func _init(at: CareerShedPlace, with: CareerShedPilot, start: Dictionary) -> void:
	place = at
	pilot = with
	who = start.duplicate()
	hold_step = STEP
	if who.own_name == "":
		who.own_name = "%s %s" % [FIRST_NAMES.pick_random(), LAST_NAMES.pick_random()]
	if who.racer == "":
		who.racer = _other_name(RACER_NAMES, "")
	_read_stops()


func begin() -> void:
	var tray := look.notes.tray
	tray.picked.connect(_on_picked)
	tray.turned_to.connect(_go_to)
	tray.rolled.connect(roll)
	_dress()


func end() -> void:
	var tray := look.notes.tray
	tray.picked.disconnect(_on_picked)
	tray.turned_to.disconnect(_go_to)
	tray.rolled.disconnect(roll)
	tray.hide()
	pilot.bare = false


func now_at() -> String:
	return here[stop]


## A face can only be picked for a helmet that hides all of it.
func _read_stops() -> void:
	here.assign(STOPS.keys().filter(func(one: String) -> bool: return one != "face" or who.pilot in PilotLooks.FULL))


func values() -> Array:
	match now_at():
		"portrait":
			return Portraits.pilots(who.woman)
		"face":
			return PilotLooks.heads(who.woman)
	return []


func _picked() -> String:
	return str(who.pilot if now_at() == "portrait" else PilotLooks.head_of(who.pilot, who.head))


# --- Going through it ---

func move(way: Vector2i) -> void:
	if way.y:
		_go_to(posmod(stop + way.y, here.size()))
		return
	var all := values()
	if all:
		_take(all[posmod(all.find(_picked()) + way.x, all.size())])


func roll(way: int) -> void:
	if not look.is_busy():
		move(Vector2i(way, 0))


func _go_to(index: int) -> void:
	if look.is_busy():
		return
	stop = index
	_trouble = ""
	_dress()
	look.follow_hand()


## A click takes a picture, and one on what is taken already goes on.
func _on_picked(index: int) -> void:
	if look.is_busy():
		return
	var id: String = values()[index]
	if id == _picked():
		select()
	else:
		_take(id)


func _take(id: String) -> void:
	if now_at() == "portrait":
		who.pilot = id
		who.head = ""
		_read_stops()
	else:
		who.head = id
	_dress()
	look.retell()


func _dress() -> void:
	pilot.bare = now_at() == "face"
	place.show_pilot(who.pilot)
	pilot.dress(who.pilot, who.woman, who.head)
	if now_at() == "portrait":
		pilot.prepare(Portraits.pilots(who.woman), who.pilot, who.woman)


func select() -> void:
	match now_at():
		"name", "racer":
			_type()
		"sign":
			signed.emit()
		_:
			_go_to(stop + 1)


## Men or women, or another name.
func extra() -> void:
	match now_at():
		"portrait":
			who.woman = not who.woman
			_take(Portraits.pilots(who.woman)[0])
		"name":
			who.own_name = "%s %s" % [_other_name(FIRST_NAMES, who.own_name.get_slice(" ", 0)), _other_name(LAST_NAMES, who.own_name.get_slice(" ", 1))]
			look.retell()
		"racer":
			_trouble = ""
			who.racer = _other_name(RACER_NAMES, who.racer)
			look.retell()


static func _other_name(names: Array, but: String) -> String:
	return names.filter(func(one: String) -> bool: return one != but).pick_random()


func back() -> void:
	if leave.is_valid():
		leave.call()


func asked(what: String) -> void:
	if what == "typed":
		# A click has ended the typing already, see GarageNotes, and _after_typing comes after this.
		_goes_on = true
		if is_instance_valid(_typing) and _typing.has_focus():
			_typing.release_focus.call_deferred()
	elif what == "next":
		_go_to(stop + 1)


# --- The names ---

func _type() -> void:
	var at := now_at()
	var notes := look.notes
	var note := notes.begin(NOTE)
	notes.text(note, STOPS[at], GarageNotes.SMALL, GarageNotes.SOFT)
	_typing = notes.field(note, _name_at(at), LONGEST[at], _named.bind(at))
	_typing.custom_minimum_size.x = 430.0
	_typing.gui_input.connect(_end_typing.bind(_typing))
	_typing.text_submitted.connect(func(_words: String) -> void: _goes_on = true)
	_goes_on = false
	notes.act(note, "select", "Done", "typed")
	notes.arrive(true)
	_typing.grab_focus()
	_typing.edit()
	# After a click it would not do that by itself, and what is typed has to replace the old name.
	_typing.select_all()


func _name_at(at: String) -> String:
	return who.own_name if at == "name" else who.racer


## Typing ends with Enter, Esc, or either button of the controller. Esc and back stay on the page.
func _end_typing(event: InputEvent, line: LineEdit) -> void:
	if event is InputEventJoypadButton and event.is_pressed() and event.is_action("ui_accept") or event.is_action_pressed("ui_cancel"):
		line.accept_event()
		_goes_on = not event.is_action("ui_cancel")
		line.release_focus.call_deferred()


func _named(words: String, at: String) -> void:
	words = tidy(words)
	_trouble = trouble_with(words) if at == "racer" else ""
	if words and _trouble == "":
		who["own_name" if at == "name" else "racer"] = words
	_after_typing.call_deferred(at, words != "" and _trouble == "")


func _after_typing(at: String, good: bool) -> void:
	if look == null or look.hand != self:
		return
	if _goes_on and good and at == now_at():
		_go_to(stop + 1)
	else:
		look.retell()


## Only what a name can be made of, without two spaces in a row.
static func tidy(words: String) -> String:
	var plain := RegEx.create_from_string("[^\\p{L}\\p{N} '.-]").sub(words, "", true)
	return RegEx.create_from_string(" +").sub(plain, " ", true).strip_edges()


## Why nobody can race under this name, or "".
static func trouble_with(words: String) -> String:
	var name := words.to_lower()
	if RegEx.create_from_string("\\p{L}").search(name) == null:
		return "It takes at least one letter"
	for id: String in Fleet.all():
		for one: String in [str(Fleet.all()[id].name), str(Pilot.file().ships.get(id, {}).get("driver", ""))]:
			if one and name in [one.to_lower(), one.to_lower().get_slice(" ", 0)]:
				return "%s races already" % one
	return ""


# --- What is seen ---

func pose() -> Dictionary:
	if now_at() == "face":
		var head := CareerShedPlace.MIRROR_SPOT + Vector3(0, PilotFigure.eyes_of(who.woman), 0)
		return {"eye": head + CLOSE, "aim": head + Vector3(0.24, -0.09, 0), "fov": 42.0, "turn": 0.0, "soft": 6.0}
	var eye := CareerShedPlace.MIRROR_EYE
	return {"eye": eye, "aim": Vector3(eye.x, 1.2, -6.0), "fov": 42.0, "turn": 0.0, "soft": 9.0}


func tell() -> void:
	_fill_tray()
	var at := now_at()
	var notes := look.notes
	var note := notes.begin(NOTE)
	notes.text(note, STOPS[at], GarageNotes.SMALL, GarageNotes.SOFT)
	match at:
		"portrait":
			notes.either(note, "stats", "M", "F", who.woman, "extra")
			notes.text(note, Portraits.PILOTS[who.pilot], GarageNotes.BIG)
			notes.text(note, "This is what the galaxy will see. Nobody out there ever sees you without it.", GarageNotes.MID, GarageNotes.SOFT, 460.0)
			notes.space(note, 6)
			notes.act(note, "select", "Take it", "select")
		"face":
			notes.text(note, "Only you know who is under the helmet.", GarageNotes.MID, Color.WHITE, 460.0)
			notes.space(note, 6)
			notes.act(note, "select", "Take it", "select")
		"name", "racer":
			notes.text(note, _name_at(at), GarageNotes.BIG)
			notes.text(note, "First and last. Television never hears it." if at == "name" else "What television, the headlines and the crowd will call you. It goes on your ship too.", GarageNotes.MID, GarageNotes.SOFT, 460.0)
			if _trouble:
				notes.text(note, _trouble, GarageNotes.MID, GarageNotes.BAD)
			notes.space(note, 6)
			if notes.has_buttons():
				# Nobody looks for the way on among the words along the bottom.
				var names := notes.row(note, 10)
				notes._button(names, "select", "Type a name", "select", true, 46.0, 23, "more")
				notes.act(names, "stats", "Another one", "extra")
				notes.space(note, 8)
				notes._button(note, "", "Next", "next", true, 46.0, 23, "first").custom_minimum_size.x = 150.0
			else:
				notes.act(note, "select", "Type a name", "select")
				notes.act(note, "stats", "Another one", "extra")
		"sign":
			notes.text(note, who.racer, GarageNotes.BIG, GarageNotes.YOU)
			notes.text(note, "%s, number %s" % [who.own_name, ShipBuild.plate(ShipBuild.number())], GarageNotes.MID)
			notes.space(note, 6)
			notes.text(note, "This is who you are for the whole career. It can't be changed later.", GarageNotes.MID, GarageNotes.SOFT, 460.0)
			notes.space(note, 6)
			notes.act(note, "select", "Sign", "select")


func _fill_tray() -> void:
	var names: Array[String] = []
	for one in here:
		names.append(STOPS[one])
	var items: Array[Dictionary] = []
	for id: String in values():
		if now_at() == "portrait":
			items.append({"kind": "face", "picture": Portraits.of(id)})
		else:
			items.append({"kind": "shape", "view": "head", "paint": GarageKit.paint(), "make": func() -> Array: return [[PilotLooks.bare(who.pilot, who.woman, id), Transform3D.IDENTITY]]})
	var at := values().find(_picked()) if items else -1
	look.notes.tray.show_tabs(names, stop)
	look.notes.tray.show_row("%s %s" % [now_at(), who.woman], items, at, at)
