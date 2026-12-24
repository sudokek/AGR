extends Control
## The main menu, and Arcade's list of tracks. Exporting from the track editor
## adds to that list.

const GAME_DIR := "res://tracks/game"
const EDITOR_SCENE := "res://scenes/track_editor.tscn"
const GARAGE_SCENE := "res://scenes/garage.tscn"
const SETTINGS_SCENE := "res://scenes/settings.tscn"
const LEGAL := "PlayStation and its button shapes are trademarks of Sony Interactive Entertainment. Xbox is a trademark of Microsoft.\nThis game is not affiliated with or endorsed by either company."

## The button last used, so coming back lands on it.
static var _last := "Arcade"
static var _in_arcade := false

var _first: Button
var _busy := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
@onready var _list: VBoxContainer = $Center/List


func _ready() -> void:
	TrackLayout.from_editor = false
	Loader.resume()
	var legal := Hud._label(13, HORIZONTAL_ALIGNMENT_CENTER)
	legal.text = LEGAL
	add_child(legal)
	legal.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	_busy.text = "Getting the game ready..."
	add_child(_busy)
	_busy.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	if _in_arcade:
		show_arcade()
	else:
		show_main()


func _process(_delta: float) -> void:
	_busy.visible = Loader.busy()


func show_main() -> void:
	_clear("AGR")
	_in_arcade = false
	var campaign := MenuKit.button(_list, "Campaign", func() -> void: pass)
	campaign.disabled = true
	campaign.focus_mode = Control.FOCUS_NONE
	for entry in [["Arcade", show_arcade], ["Garage", _go.bind(GARAGE_SCENE)], ["Settings", _go.bind(SETTINGS_SCENE)], ["Exit", _ask_exit]]:
		var button := MenuKit.button(_list, entry[0], func() -> void:
			_last = entry[0]
			entry[1].call())
		if entry[0] == _last or _first == null:
			_first = button
	_finish([["select", "Select"]])


func show_arcade() -> void:
	_clear("ARCADE")
	_in_arcade = true
	var tracks := []
	for file in DirAccess.get_files_at(GAME_DIR):
		if not file.ends_with(".json"):
			continue
		var path := GAME_DIR.path_join(file)
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			tracks.append([Weather.KINDS.keys().find(data.get("weather", "clear")), data.get("name", file.get_basename()), path])
	# Clear skies first, then by weather and name.
	tracks.sort()
	for track in tracks:
		var button := MenuKit.button(_list, track[1], _race.bind(track[2]))
		if _first == null:
			_first = button
	# The editor is left out of exported builds, so this button is too.
	if ResourceLoader.exists(EDITOR_SCENE):
		MenuKit.button(_list, "Track editor (dev)", _go.bind(EDITOR_SCENE))
	var back := MenuKit.button(_list, "Back", show_main)
	if _first == null:
		_first = back
	_finish([["select", "Select"], ["back", "Back"]])


func _clear(title: String) -> void:
	_first = null
	for old in _list.get_children():
		if old.name != "Title":
			_list.remove_child(old)
			old.queue_free()
	$Center/List/Title.text = title


func _finish(hints: Array) -> void:
	var line := ButtonHints.new()
	line.hints = hints
	_list.add_child(line)
	_first.grab_focus()


func _ask_exit() -> void:
	AskBox.ask(self, "Are you sure?", [["Exit", get_tree().quit], ["Stay", func() -> void: pass]])


func _go(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func _race(path: String) -> void:
	TrackLayout.current_path = path
	_go("res://scenes/race.tscn")


func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _first)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _in_arcade:
		show_main()
