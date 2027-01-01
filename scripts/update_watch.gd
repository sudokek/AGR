class_name UpdateWatch
extends CanvasLayer
## Looks for a newer version as soon as everything is loaded, and then again every now and then,
## whatever the player is doing. If there is one it says so in a small notice over the screen and
## lets Updater get it. During a race it only says so, and gets it after that.

## There is a newer version, and Updater is at it unless the player doesn't want it.
signal found

## Seconds between two looks.
const APART := 900.0
## It looks after so many seconds even if not everything is loaded, as in a long race.
const AT_LATEST := 240.0
## Seconds a notice stays, and takes to come and go.
const STAYS := 8.0
const FADES := 0.35
## How far from the top of the screen it is.
const TOP := 26.0
const RACE := "res://scenes/race.tscn"

static var here: UpdateWatch
## The maps raced on since the last look, by their files, with the ghosts of those runs.
static var _raced := {}

## Seconds since the start, and until the next look.
var _on := 0.0
var _left := 0.0
## The version this is about, whether it is still to be got, and what was said about it.
var _version := ""
var _is_due := false
var _said_out := false
var _said_ready := false
var _panel := PanelContainer.new()
var _title := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
var _more := Hud._label(15, HORIZONTAL_ALIGNMENT_CENTER)
var _fade: Tween


## There is one of them, from the first main menu on. None in a build that doesn't look for others.
static func start(tree: SceneTree) -> void:
	if here or not Updater.is_wanted():
		return
	here = UpdateWatch.new()
	tree.root.add_child.call_deferred(here)


## Looks again after a race. The ghosts it saved are deleted if its map is another one in the
## newer version, as nobody could race them there.
static func after_race(track: String, ghosts: PackedStringArray) -> void:
	if not here:
		return
	if track.get_base_dir() == Net.TRACKS:
		_raced[track] = _raced.get(track, PackedStringArray()) + ghosts
	here._left = 0.0


func _init() -> void:
	layer = 13
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.add_child(_title)
	lines.add_child(_more)
	_more.modulate.a = 0.8
	_panel.add_theme_stylebox_override("panel", Garage._box(Color(0.05, 0.06, 0.1, 0.92), 14.0))
	_panel.add_child(lines)
	for part: Control in [_panel, lines, _title, _more]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = TOP
	_panel.hide()
	add_child(_panel)
	var clock := Timer.new()
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)


## Once a second.
func _tick() -> void:
	_on += 1.0
	_left -= 1.0
	var quiet := Updater.quiet
	var is_busy := quiet != null and not quiet.is_ready and not quiet.has_failed
	if _left <= 0.0 and not is_busy and (_on > AT_LATEST or Loader.progress() >= 1.0):
		_left = APART
		_look()
		return
	var newer := Updater.newer()
	if newer != "" and newer != _version:
		_version = newer
		_is_due = true
		_said_out = Updater.is_refused()
		_said_ready = false
		if quiet and quiet.gets != newer:
			Updater.drop()
		if _in_race():
			_say_out("It downloads after this race")
	elif _is_due and not _in_race():
		_is_due = false
		if not Updater.is_refused():
			_say_out("It downloads by itself" if Updater.begin(get_tree()) else "Get it from the main menu")
		found.emit()
	elif quiet and quiet.is_ready and not _said_ready:
		_said_ready = true
		_say("Version %s is ready" % _version, "It goes in when you close the game")


## For the button on the main menu. `then` is told whether there was an answer.
func look_now(then: Callable) -> void:
	var quiet := Updater.quiet
	if quiet != null and not quiet.is_ready and not quiet.has_failed:
		# It is being got right now.
		then.call(true)
		return
	_left = APART
	_look(then)


func _look(then := Callable()) -> void:
	var updater := Updater.new()
	updater.looked.connect(func(newer: String) -> void:
		if then.is_valid():
			then.call(updater.reached)
		var maps := _raced.keys().filter(func(track: String) -> bool: return _raced[track].size() > 0)
		if newer and maps:
			updater.compare_maps(maps, func(others: Array) -> void:
				_drop_ghosts(others)
				updater.queue_free())
		else:
			updater.queue_free()
		if not newer:
			_raced.clear()
		if Updater.quiet and Updater.quiet.has_failed:
			Updater.drop()
			_is_due = true)
	add_child(updater)
	updater.look()


## Of runs on maps that the newer version has another road for.
func _drop_ghosts(others: Array) -> void:
	var gone := PackedStringArray()
	for track: String in others:
		for path: String in _raced.get(track, PackedStringArray()):
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) == OK and not track in gone:
				gone.append(track)
	_raced.clear()
	if gone:
		_said_out = true
		_say("Version %s is out" % Updater.newer(), "%s is different in it, so the ghost of your run is gone" % MapList.one(gone[0].get_file().get_basename()).get("name", "This map"))


func _in_race() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == RACE


func _say_out(more: String) -> void:
	if not _said_out:
		_said_out = true
		_say("Version %s is out" % _version, more)


func _say(title: String, more: String) -> void:
	_title.text = title
	_more.text = more
	_panel.reset_size()
	_panel.show()
	if _fade:
		_fade.kill()
	_panel.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_panel, "modulate:a", 1.0, FADES)
	_fade.tween_interval(STAYS)
	_fade.tween_property(_panel, "modulate:a", 0.0, FADES)
	_fade.tween_callback(_panel.hide)
