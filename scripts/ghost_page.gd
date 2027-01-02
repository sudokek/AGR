class_name GhostPage
extends VBoxContainer
## All the ghosts on this computer, map by map. One of them can be raced against,
## or shared: the server keeps it under a code of four letters and digits, and whoever
## types that in here gets the ghost. The leaderboard is the same page, with the fastest
## that anybody sent to the server. In the race menu it only has those for that time trial.

## One was picked, and this is the track to race it on.
signal raced(path: String)
## The same in the race menu, with the ghost.
signal picked(path: String)

const WIDTHS: Array[int] = [110, 200, 120, 70, 80, 70, 90]
const HIGH := 246
const CODE_LENGTH := 4
const NO_GHOST := "There is no ghost with that code."

## Seconds before it asks the server, as the player may be on the way to another map.
const WAIT := 0.3

static var _track := ""
static var _three := true
## The version of each track that was looked at, by its name. Working it out takes a moment.
static var _shapes := {}

var _tracks := []
var _shape := ""
## The planets, the track of the week as one of its own before them.
var _worlds: Array[Dictionary] = []
var _world := PickRow.new("World", 120.0)
var _where := PickRow.new("Track", 120.0)
var _what := PickRow.new("Kind", 120.0)
var _scroll := ScrollContainer.new()
var _runs := VBoxContainer.new()
var _code := LineEdit.new()
var _note := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
var _link: NetLink
var _is_board := false
var _in_race := false
## What the leaderboard shows, and how long until it asks for that.
var _best := []
var _ask_in := 0.0


## `shape` is the version of the track, for the race menu only.
func _init(track: String, three: bool, is_board := false, shape := "") -> void:
	_is_board = is_board
	_in_race = shape != ""
	_tracks = Net.tracks()
	if not _in_race:
		_worlds = MapList.worlds()
		var week := Weekly.current()
		if week:
			_tracks.push_front([week.id, week.name])
			_worlds.push_front({"planet": week.planet, "title": "This week", "maps": [week]})
	_shape = shape
	if _track == "" or _in_race:
		_track = track
		_three = three
	if _at() < 0 and _tracks and not _in_race:
		_track = _tracks[0][0]
	add_theme_constant_override("separation", 10)


func _ready() -> void:
	_where.stepped.connect(func(by: int) -> void:
		if _tracks:
			_track = _tracks[posmod(_at() + by, _tracks.size())][0]
			_show())
	_what.stepped.connect(func(_by: int) -> void:
		_three = not _three
		_show())
	_world.stepped.connect(func(by: int) -> void:
		if _worlds:
			_track = _worlds[posmod(MapList.world_at(_worlds, _track) + by, _worlds.size())].maps[0].id
			_show())
	add_child(_world)
	add_child(_where)
	add_child(_what)
	var titles := _line(["Time", "Player", "Date", "Version", "" if _is_board else "Size", "", ""])
	titles.modulate.a = 0.7
	# Over the texts of the lines, which begin a little further in.
	var over := MarginContainer.new()
	over.add_theme_constant_override("margin_left", MenuLook.BESIDE)
	over.add_child(titles)
	add_child(over)
	_scroll.custom_minimum_size.y = HIGH if not _is_board else 140
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_runs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_runs)
	add_child(_scroll)
	var row := HBoxContainer.new()
	var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = "Code from somebody else"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_code.max_length = CODE_LENGTH
	MenuLook.field(_code)
	_code.custom_minimum_size = Vector2(120, 44)
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code.text_submitted.connect(_get_it.unbind(1))
	row.add_child(_code)
	var get_button := MenuKit.button(row, "Get ghost", _get_it)
	get_button.custom_minimum_size = Vector2(150, 44)
	add_child(row)
	row.visible = not _is_board and not _in_race
	_world.visible = not _in_race
	_where.visible = not _in_race
	_what.visible = not _in_race
	add_child(_note)
	_show()


func _process(delta: float) -> void:
	var link := _link
	if link:
		link.poll(delta)
	if _ask_in > 0.0:
		_ask_in -= delta
		if _ask_in <= 0.0:
			_ask_top()


func _exit_tree() -> void:
	if _link:
		_link.close()


func first() -> Control:
	if not _in_race:
		return _where.value
	return _runs.get_child(0) as Button


func _at() -> int:
	return _tracks.find_custom(func(track: Array) -> bool: return track[0] == _track)


func _show(news := "") -> void:
	_note.text = news
	if _in_race:
		_list(Ghost.all_of(_track, _three).filter(func(run: Dictionary) -> bool: return run.get("shape") == _shape))
		return
	_where.value.text = _tracks[_at()][1] if _at() >= 0 else _track
	_what.value.text = "3 lap" if _three else "Best lap"
	_show_medal()
	var world := MapList.world_at(_worlds, _track)
	if world >= 0:
		MapList.show_world(_world, _worlds[world])
	if _tracks and not _shapes.has(_track):
		_shapes[_track] = TrackLayout.load_file(Net.path_of(_track)).shape()
	_shape = _shapes.get(_track, "")
	if _is_board:
		_best = []
		_list([])
		_note.text = "Looking..."
		_ask_in = WAIT
		if _link:
			_link.close()
			_link = null
	else:
		_list(Ghost.all_of(_track, _three))


## The best medal the player has here, beside the map's name.
func _show_medal() -> void:
	for old in _where.value.get_children():
		old.free()
	var medal := -1 if _is_board else Medals.mine(_track, Net.path_of(_track), _three)
	if medal >= 0:
		var mark := Medals.mark(medal, MapList.MEDAL)
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		mark.position.x += 12.0
		_where.value.add_child(mark)


func _list(runs: Array) -> void:
	for old in _runs.get_children():
		_runs.remove_child(old)
		old.queue_free()
	for run in runs:
		var button := MenuKit.button(_runs, "", _ask.bind(run))
		button.custom_minimum_size = Vector2(0, 40)
		var mark := "Old map" if run.get("shape") != _shape else "Online" if run.get("kind") == Ghost.ONLINE else ""
		var line := _line([Hud.format_time(run.time), str(run.get("by", "")), str(run.get("on", "")).left(10), str(run.get("game", "")), "" if _is_board else Replays.in_words(run.bytes), run.code, mark])
		button.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = MenuLook.BESIDE
		button.set_meta("path", run.path)
	if runs.is_empty() and not _is_board:
		var none := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
		none.text = "No ghosts here yet"
		_runs.add_child(none)
	# The field for a code is next, and not the button beside it, which is right under the lines.
	if _code.is_visible_in_tree():
		var last: Control = _runs.get_child(-1) if runs else _what.value
		last.focus_neighbor_bottom = last.get_path_to(_code)
	_scroll.scroll_vertical = 0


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


func _ask(run: Dictionary) -> void:
	if _in_race:
		AskBox.ask(self, "Race this ghost?", [["Yes", func() -> void: picked.emit(run.path)], ["No", func() -> void: pass]])
		return
	var answers := []
	if run.get("shape") == _shape:
		answers.append(["Race this ghost", func() -> void:
			if run.path:
				_race(run.path)
			else:
				_fetch_top(run)])
	if not _is_board:
		answers.append(["Share", _share.bind(run)])
	answers.append(["Back", func() -> void: pass])
	AskBox.ask(self, "%s by %s" % [Hud.format_time(run.time), run.get("by", "")], answers)


func _race(path: String) -> void:
	Ghost.wanted = path
	Racers.wanted = false
	Racers.three_laps = _three
	raced.emit(Net.path_of(_track))


func _ask_top() -> void:
	if not _tracks or not _reach():
		return
	_link.topped.connect(func(runs: Array) -> void:
		_link = null
		_best = runs
		_note.text = "" if runs else "Nobody has sent in a time yet"
		_list(_known(runs)))
	_link.ask_top(Ghost.KINDS[_three][2], _track, _shape)


## The best, with their paths if they are on this computer already.
func _known(best: Array) -> Array:
	var here := Ghost.all_of(_track, _three)
	return best.map(func(run: Dictionary) -> Dictionary:
		var time := float(run.get("time", 0.0))
		var at := here.find_custom(func(own: Dictionary) -> bool: return is_equal_approx(own.time, time) and Ghost.as_folder(str(own.by)) == str(run.get("by")) and own.get("shape") == _shape)
		return run.merged({"time": time, "shape": _shape, "code": "", "path": here[at].path if at >= 0 else ""}, true))


func _fetch_top(run: Dictionary) -> void:
	if not _reach():
		return
	_note.text = "Getting the ghost..."
	_link.fetched.connect(func(file: PackedByteArray) -> void:
		_link = null
		var kept := Ghost.take(file, Ghost.TOP)
		if kept and kept.map == _track and kept.three == _three:
			_race(kept.path)
		else:
			_note.text = "That ghost can't be read.")
	_link.fetch_top(str(run.get("file", "")))


func _go_to(path: String) -> void:
	for button in _runs.get_children():
		if button.get_meta("path", "") == path:
			button.grab_focus()


## A new connection to the server, or none if one is still busy.
func _reach() -> bool:
	if _link:
		return false
	var server := Net.address()
	_link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	_link.closed.connect(func(why: String) -> void:
		_link = null
		_note.text = NO_GHOST if why == "no ghost" else Net.REASONS.get(why, "That didn't work."))
	return true


func _share(run: Dictionary) -> void:
	if not _reach():
		return
	_note.text = "Sharing..."
	_link.shared.connect(func(code: String) -> void:
		_link = null
		Ghost.keep_code(run.path, code)
		_show()
		_go_to(run.path)
		AskBox.ask(self, "Code: " + code, [["OK", func() -> void: pass]]))
	_link.share_ghost(str(run.get("by", "")), FileAccess.get_file_as_bytes(run.path))


func _get_it() -> void:
	var code := _code.text.strip_edges().to_upper()
	if code.length() != CODE_LENGTH:
		_note.text = "A code has %d letters and digits." % CODE_LENGTH
		return
	if not _reach():
		return
	_note.text = "Looking for %s..." % code
	_link.fetched.connect(func(file: PackedByteArray) -> void:
		_link = null
		_code.clear()
		_took(Ghost.take(file, code)))
	_link.fetch_ghost(code)


func _took(run: Dictionary) -> void:
	if run.is_empty():
		_note.text = "That ghost can't be read."
	elif _tracks.all(func(track: Array) -> bool: return track[0] != run.map):
		_note.text = "That ghost is on the track of another week." if Weekly.owns(run.map) else "That ghost is on a map you don't have: %s." % run.map
	else:
		_track = run.map
		_three = run.three
		_show("Got %s by %s" % [Hud.format_time(run.time), run.by])
		_go_to(run.path)
