class_name ReplayPage
extends VBoxContainer
## The list of all races that were driven here (see Replays): shown by kind and by map, in some
## order, and the most room they may take. One of them can be watched, kept for good or deleted.

## One was picked, and this is the file of its map.
signal watched(path: String, map: String)

const WIDTHS: Array[int] = [160, 180, 90, 110, 95, 165, 90, 100]
const HIGH := 330.0
## So many at once. A button at the end shows as many more.
const MANY := 100
const SHOWS := [["all", "All"], ["race", "Arcade races"], ["career", "Career"], ["online", "Online"], ["trial", "Time trials"], ["kept", "Kept for good"]]
const ORDERS := [["new", "Newest first"], ["old", "Oldest first"], ["place", "Best place first"], ["lap", "Fastest lap first"]]

static var _shows := 0
static var _order := 0
static var _map := ""
## The one looked at last, so that the page comes back to it.
static var _last := ""

var _all: Array[Dictionary] = []
var _what := PickRow.new("Show", 80.0)
var _where := PickRow.new("Map", 80.0)
var _sort := PickRow.new("Order", 80.0)
var _scroll := ScrollContainer.new()
var _runs := VBoxContainer.new()
var _note := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_what.stepped.connect(func(by: int) -> void:
		_shows = posmod(_shows + by, SHOWS.size())
		_show())
	_sort.stepped.connect(func(by: int) -> void:
		_order = posmod(_order + by, ORDERS.size())
		_show())
	_where.stepped.connect(func(by: int) -> void:
		var maps := _maps()
		_map = maps[posmod(maps.find(_map) + by, maps.size())]
		_show())
	for row: PickRow in [_what, _where, _sort]:
		add_child(row)
	var titles := _line(["Date", "Map", "Kind", "Place", "Best lap", "Ship", "Size", ""])
	titles.modulate.a = 0.7
	# Over the texts of the lines, which begin a little further in.
	var over := MarginContainer.new()
	over.add_theme_constant_override("margin_left", MenuLook.BESIDE)
	over.add_child(titles)
	add_child(over)
	_scroll.custom_minimum_size.y = HIGH
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_runs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_runs)
	add_child(_scroll)
	add_child(_note)
	_all = Replays.all()
	_show()


## Back on the one that was watched, or else at the top of the list.
func first() -> Control:
	for button in _runs.get_children():
		if _last and button.get_meta("path", "") == _last:
			return button
	return _runs.get_child(0) if _runs.get_child(0) is Button else _what.value


## The maps there are any of, by name, after "" for all of them.
func _maps() -> Array:
	var names := {}
	for one in _all:
		names[one.map] = true
	var list := names.keys()
	list.sort()
	return [""] + list


func _show() -> void:
	_what.value.text = SHOWS[_shows][1]
	_sort.value.text = ORDERS[_order][1]
	if _map not in _maps():
		_map = ""
	_where.value.text = _map if _map else "All maps"
	var kind: String = SHOWS[_shows][0]
	var list := _all.filter(func(one: Dictionary) -> bool:
		return (_map == "" or one.map == _map) and (kind == "all" or kind == "kept" and one.kept or kind == "trial" and not Replays.is_race(one) or one.kind == kind))
	match ORDERS[_order][0]:
		"old":
			list.reverse()
		"place":
			_by(list, func(one: Dictionary) -> float: return INF if not Replays.is_race(one) else one.place + (0.0 if one.result == "finished" else 100.0))
		"lap":
			_by(list, func(one: Dictionary) -> float: return one.best if one.best > 0.0 else INF)
	for old in _runs.get_children():
		_runs.remove_child(old)
		old.queue_free()
	_add(list, 0)
	if list.is_empty():
		var none := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
		none.text = ("Every race you drive is saved here" if Settings.of("replays") else "Replay ghosts are off") if _all.is_empty() else "None of those yet"
		_runs.add_child(none)
	_scroll.scroll_vertical = 0
	_say()


## Lowest first, and the newest of those that are the same.
static func _by(list: Array, worth: Callable) -> void:
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var one: float = worth.call(a)
		var other: float = worth.call(b)
		return a.on > b.on if one == other else one < other)


func _add(list: Array, from: int) -> void:
	for one: Dictionary in list.slice(from, from + MANY):
		var button := MenuKit.button(_runs, "", _ask.bind(one))
		button.custom_minimum_size = Vector2(0, 40)
		var line := _line([when(one), one.map, Replays.KINDS.get(one.kind, ""), place(one), Hud.format_time(one.best) if one.best > 0.0 else "-", one.ship, Replays.in_words(one.bytes), "Kept" if one.kept else "Temporary" if one.is_temporary else ""])
		button.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = MenuLook.BESIDE
		button.set_meta("path", one.file_at)
	if list.size() > from + MANY:
		var more := MenuKit.button(_runs, "Show more (%d)" % (list.size() - from - MANY), Callable())
		more.pressed.connect(func() -> void:
			_runs.remove_child(more)
			more.queue_free()
			_add(list, from + MANY)
			(_runs.get_child(from + MANY) as Control).grab_focus())


static func when(one: Dictionary) -> String:
	return "%s  %s" % [str(one.on).left(10), str(one.on).substr(11, 5).replace("-", ":")]


static func place(one: Dictionary) -> String:
	if not Replays.is_race(one):
		return "-"
	return {"finished": "%d of %d" % [one.place, one.of], "wrecked": "Wrecked"}.get(one.result, "Left early")


## How much room they and the ghosts take.
func _say() -> void:
	var ghosts := Replays.ghosts()
	_note.text = "%s and %s, %s" % [_many(_all.size(), "replay"), _many(ghosts.x, "ghost"), Replays.in_words(Replays.size_of(_all) + ghosts.y)]
	if Replays.most() > 0:
		_note.text += " of " + Settings.text("replay_space")
	if Replays.too_much(_all) > Replays.size_of(Replays.to_go(_all)):
		_note.text += ". Full, new races aren't saved"


static func _many(count: int, what: String) -> String:
	return "%d %s" % [count, what if count == 1 else what + "s"]


static func _line(texts: Array) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in texts.size():
		var label := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
		label.text = texts[i]
		label.custom_minimum_size.x = WIDTHS[i]
		label.clip_text = true
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(label)
	return line


func _ask(one: Dictionary) -> void:
	_last = one.file_at
	AskBox.ask(self, "%s, %s" % [one.map, place(one) if Replays.is_race(one) else Replays.KINDS.get(one.kind, "")], [
		["Watch", _watch.bind(one)],
		["Don't keep for good" if one.kept else "Keep for good", _keep.bind(one)],
		["Delete", _delete.bind(one)],
		["Back", func() -> void: pass]])


func _watch(one: Dictionary) -> void:
	var map := Replays.map_for(one)
	if map:
		watched.emit(one.file_at, map)
	else:
		_note.text = "This map has changed since that race, so it can't be shown."


func _keep(one: Dictionary) -> void:
	if Replays.keep(one, not one.kept):
		_last = (RaceRecorder.FOLDER if one.kept else Replays.KEPT).path_join(str(one.file_at).get_file())
		_read_again()
	else:
		_note.text = "That didn't work."


func _delete(one: Dictionary) -> void:
	AskBox.ask(self, "Delete this replay? There is no way back.", [["Delete", func() -> void:
		if Replays.delete(one):
			_read_again()
		else:
			_note.text = "That didn't work."], ["Keep it", func() -> void: pass]])


func _read_again() -> void:
	_all = Replays.all()
	_show()
	first().grab_focus()
