extends Control
## The track editor. Planned as part of the supporter edition; until then every
## build has it.
##
## In development, drafts live in tracks/drafts, and in a player's copy they live in
## user://tracks. "Put in game" copies the current draft to tracks/game, which is
## what Arcade lists.
##
## A track starts from a drawing, a shape or at random (TrackStart, TrackSketch).
## Or it is built piece by piece from the start line. Its end is loose then, new
## pieces go on there, and TrackFinish shows how the lap could be finished.
## Pieces are dragged in from the panel and pulled about on the map (TrackView).
## TrackShaper bends the rest of the lap to match, so it always stays joined, and
## roads that cross get a bridge. Every change is saved by itself.
##
## A split is one piece of the lap that holds a list of pieces for each path.
## `inside` and `way` say which of those lists is being worked on.

static var DRAFT_DIR := "res://tracks/drafts" if OS.has_feature("editor") else "user://tracks"
const GAME_DIR := "res://tracks/game"
const RACE_SCENE := "res://scenes/race.tscn"
const Finish := preload("res://scripts/track_finish.gd")
const UNDO_STEPS := 100
const NO_ROOM := "There isn't room for that here. Nothing was changed."
## New pieces. Turns start gentle, so they fit: pull them for more.
static var TEMPLATES := {
	"Straight": {"type": "straight", "length": 200.0},
	"Left": {"type": "turn", "length": 200.0, "turn": -45.0, "bank": 20.0},
	"Right": {"type": "turn", "length": 200.0, "turn": 45.0, "bank": 20.0},
	"180 left": {"type": "turn", "length": 900.0, "turn": -180.0, "bank": 90.0},
	"180 right": {"type": "turn", "length": 900.0, "turn": 180.0, "bank": 90.0},
	"Hill": {"type": "hill", "length": 400.0, "hill": 25.0},
	"Loop": {"type": "loop", "length": 480.0, "drift": 84.0},
	"Corkscrew": {"type": "corkscrew", "length": 600.0, "rolls": 1},
	"Split": TrackShaper.split(),
	"Shortcut": TrackShaper.shortcut(),
	"Small jump": TrackLayout.jump("small"),
	"Medium jump": TrackLayout.jump("medium"),
	"Large jump": TrackLayout.jump("large"),
	"Massive jump": TrackLayout.jump("massive"),
}
## Which way pulling a loop up or sideways goes, and how far.
const LOOP_LENGTHS := [260.0, 1500.0]
## The shortest a corkscrew gets for every time it rolls over, and the longest.
const CORKSCREW_LENGTHS := [400.0, 3000.0]
## A road that climbs by R metres over L is at its steepest where the sine is this
## times R / L. See TrackLayout._slope.
const STEEPEST := 1.875
## Setting: [label, lowest, highest, step].
const NUMBERS := {
	"length": ["Length (m)", 40, 3000, 1],
	"turn": ["Turn (°, right +)", -270, 270, 1],
	"hill": ["Hill (m)", -120, 120, 1],
	"rise": ["Rise (m)", -150, 150, 1],
	"drift": ["Sideways drift (m)", -150, 150, 1],
	"rolls": ["Rolls (right +)", -3, 3, 1],
	"launch": ["Launch angle (°)", 3, 45, 1],
	"land": ["Landing angle (°)", 3, 45, 1],
}
## Settings that only one type of piece has.
const ONLY := {"drift": "loop", "rolls": "corkscrew", "launch": "jump", "land": "jump"}
const RECHARGE := ["", "left", "right"]
## A quick ship's usual speed in metres a second, for guessing times.
const USUAL_SPEED := 200.0

## The last track worked on, and what there was to undo and look at when it was
## taken for a drive.
static var _last := ""
static var _kept := {}
static var _more := false

var layout := TrackLayout.new()
var draft_path := ""
var selected := 0
## The split being worked on, by its place in the lap, or -1 for the lap itself.
var inside := -1
## Which of its paths.
var way := 0

@onready var track: Track = $Track
@onready var camera: Camera3D = $Camera
var view := TrackView.new()
var _highlight := MeshInstance3D.new()
var _files := OptionButton.new()
var _name := LineEdit.new()
var _weather := OptionButton.new()
## Weather from lap 2 and from lap 3 on.
var _later := {2: OptionButton.new(), 3: OptionButton.new()}
var _scenery := MenuButton.new()
var _list := ItemList.new()
var _numbers := {}
## How far the road leans and how steeply it climbs, in degrees.
var _lean := SpinBox.new()
var _slope := SpinBox.new()
var _roll_button: Button
var _tunnel := CheckBox.new()
var _recharge := OptionButton.new()
var _bare := CheckBox.new()
var _status := Label.new()
var _fix_button: Button
var _other_button: Button
var _light := Label.new()
var _tip := Label.new()
var _title := Label.new()
var _split_info := Label.new()
var _split_row: HBoxContainer
var _add_path_button: Button
var _drop_path_button: Button
var _whole_button: Button
var _simple_button: Button
var _advanced_button: Button
var _more_box := VBoxContainer.new()
var _drive: Button
var _export: Button
var _unexport: Button
var _start := TrackStart.new()
var _save_timer := Timer.new()
## True until a track that was just made here is changed. Making another one then
## takes its place.
var _fresh := false
var _rebuild_timer := Timer.new()
var _confirm := ConfirmationDialog.new()
var _confirm_action := Callable()
var _loading := false
var _unsaved := false
var _message := ""
var _undo := []
var _redo := []
## The lap isn't joined yet.
var _loose := false
## For a loose lap: the ways to finish it, and the one on show.
var _finish: Finish
var _ending := []
var _end_view := MeshInstance3D.new()
## A drag in progress: the pieces as they were, and what is being dragged.
var _before := []
var _good := []
var _kind := ""
var _index := 0
## Where each joint of the road was, on that road's own map, and how to turn a
## drag into its directions.
var _places := []
var _turned := Basis()
var _preview := MeshInstance3D.new()
var _preview_material := StandardMaterial3D.new()
var _pending := Vector3.INF


func _ready() -> void:
	theme = _looks()
	_build_floor()
	add_child(view)
	move_child(view, $Panel.get_index())
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.camera = camera
	view.piece_clicked.connect(_pick)
	view.pull_started.connect(_on_pull_started)
	view.pulled.connect(func(by: Vector3) -> void: _pending = by)
	view.pull_ended.connect(_on_pull_ended)
	view.piece_dropped.connect(_insert)
	view.piece_hovered.connect(_show_ghost)
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_preview_material.vertex_color_use_as_albedo = true
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add_child(_preview)
	add_child(_end_view)
	DirAccess.make_dir_recursive_absolute(DRAFT_DIR)
	_build_panel()
	add_child(_highlight)
	_rebuild_timer.one_shot = true
	_rebuild_timer.wait_time = 0.12
	_rebuild_timer.timeout.connect(_rebuild)
	add_child(_rebuild_timer)
	_save_timer.one_shot = true
	_save_timer.wait_time = 1.0
	_save_timer.timeout.connect(_save_changes)
	add_child(_save_timer)
	view.drawn.connect(_on_drawn)
	_build_tip()
	add_child(_start)
	_start.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_start.offset_left = TrackView.COVERED
	_start.visible = false
	_start.draw_picked.connect(_start_drawing)
	_start.build_picked.connect(func() -> void: _make({"segments": [{"type": "straight", "length": 240.0}], "turn": 0.0}))
	_start.shape_picked.connect(func(line: PackedVector2Array) -> void: _make(TrackSketch.trace(line)))
	_start.surprise_picked.connect(func() -> void: _make(TrackSketch.surprise(RandomNumberGenerator.new())))
	_start.closed.connect(_start.hide)
	add_child(_confirm)
	_confirm.confirmed.connect(func(): _confirm_action.call())
	var driven := TrackLayout.from_editor
	TrackLayout.from_editor = false
	_refresh_files()
	var wanted := TrackLayout.current_path if driven else _last
	if _files.item_count == 0:
		_new_track()
	else:
		_open(wanted if FileAccess.file_exists(wanted) else _newest())
	if not driven:
		_show_start()
	elif _kept.get("path", "") == draft_path:
		_undo = _kept.undo
		_redo = _kept.redo
		_pick(_kept.piece)
		view.look_from(_kept.look)
	_kept = {}


func _build_panel() -> void:
	var box: VBoxContainer = $Panel/Frame/Scroll/Box
	var row := _row($Panel/Frame)
	$Panel/Frame.move_child(row, 0)
	var either := ButtonGroup.new()
	_simple_button = _button(row, "Simple", _show_more.bind(false))
	_advanced_button = _button(row, "Advanced", _show_more.bind(true))
	_simple_button.tooltip_text = "Drag pieces and pull the road about"
	_advanced_button.tooltip_text = "Everything in Simple, plus exact numbers for every piece and the list of pieces"
	for button: Button in [_simple_button, _advanced_button]:
		button.toggle_mode = true
		button.button_group = either
		button.size_flags_horizontal = SIZE_EXPAND_FILL
	row = _row(box)
	row.add_child(_files)
	_files.size_flags_horizontal = SIZE_EXPAND_FILL
	_files.clip_text = true
	_files.item_selected.connect(func(index: int) -> void: _open(_files.get_item_metadata(index)))
	_button(row, "New track", _show_start)
	row = _row(box)
	row.add_child(_text("Name"))
	row.add_child(_name)
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.text_changed.connect(_on_name_changed)
	row = _row(box)
	row.add_child(_text("Weather"))
	for id: String in Weather.KINDS:
		_weather.add_item(Weather.KINDS[id].name)
	_weather.size_flags_horizontal = SIZE_EXPAND_FILL
	_weather.item_selected.connect(_on_weather_picked)
	row.add_child(_weather)
	row = _row(box)
	for lap: int in _later:
		row.add_child(_text("Lap %d" % lap))
		var pick: OptionButton = _later[lap]
		pick.add_item("No change")
		for id: String in Weather.KINDS:
			pick.add_item(Weather.KINDS[id].name)
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		pick.clip_text = true
		pick.tooltip_text = "The weather fades into this when lap %d starts." % lap
		pick.item_selected.connect(_on_later_weather_picked.bind(lap))
		row.add_child(pick)
	row = _row(box)
	row.add_child(_text("Scenery"))
	_scenery.flat = false
	_scenery.clip_text = true
	_scenery.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scenery.size_flags_horizontal = SIZE_EXPAND_FILL
	_scenery.tooltip_text = "Tick more than one to mix them. They take turns along the lap, in the order you tick them."
	var kinds := _scenery.get_popup()
	kinds.hide_on_checkable_item_selection = false
	for id: String in Scenery.KINDS:
		kinds.add_check_item(Scenery.KINDS[id].name)
	kinds.index_pressed.connect(_on_scenery_picked)
	row.add_child(_scenery)

	box.add_child(HSeparator.new())
	box.add_child(_text("Drag these onto the road"))
	row = _row(box)
	for kind in TEMPLATES:
		var tile := PieceTile.new(kind, TEMPLATES[kind])
		tile.pressed.connect(_add_segment.bind(kind))
		if kind in ["Hill", "Small jump"]:
			row = _row(box)
		row.add_child(tile)
	row = _row(box)
	_button(row, "Undo", undo)
	_button(row, "Redo", redo)
	_button(row, "Copy", _copy)
	_button(row, "Delete", _delete)
	_button(row, "See all", view.frame_view)

	box.add_child(HSeparator.new())
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", PieceTile.GOLD)
	box.add_child(_title)
	box.add_child(_split_info)
	_split_row = _row(box)
	_add_path_button = _button(_split_row, "Add a path", _add_path)
	_drop_path_button = _button(_split_row, "Remove path", _drop_path)
	_whole_button = _button(_split_row, "Whole split", func() -> void: _select(inside))
	row = _row(box)
	for entry: Array in [["Lean", _lean, 90, "Leans the road to the side. Plus is to the right, minus to the left.", _on_lean_changed],
			["Slope", _slope, 28, "Plus goes up, minus goes down. The rest of the lap makes up for it.", _on_slope_changed]]:
		row.add_child(_text(entry[0]))
		var spin: SpinBox = entry[1]
		spin.min_value = -entry[2]
		spin.max_value = entry[2]
		spin.suffix = "°"
		spin.size_flags_horizontal = SIZE_EXPAND_FILL
		spin.tooltip_text = entry[3]
		spin.value_changed.connect(entry[4])
		row.add_child(spin)
	_roll_button = _button(box, "Roll the other way", func() -> void: _on_number_changed(-_piece().get("rolls", 1), "rolls"))
	_tunnel.text = "Tunnel"
	_tunnel.toggled.connect(func(on): _set_value("tunnel", on, false))
	row = _row(box)
	row.add_child(_tunnel)
	var recharge_label := _text("Energy strip")
	recharge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	recharge_label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(recharge_label)
	for option in ["None", "Left", "Right"]:
		_recharge.add_item(option)
	_recharge.item_selected.connect(func(i): _set_value("recharge", RECHARGE[i], ""))
	row.add_child(_recharge)
	row = _row(box)
	_bare.text = "No walls"
	_bare.tooltip_text = "Ships that go over the edge fall. Tunnels always have walls."
	_bare.size_flags_horizontal = SIZE_EXPAND_FILL
	_bare.toggled.connect(func(on): _set_value("open", on, false))
	row.add_child(_bare)
	_button(row, "Same for every piece", _walls_everywhere)

	box.add_child(_more_box)
	_more_box.add_child(HSeparator.new())
	_more_box.add_child(_text("Exact numbers for this piece"))
	for key in NUMBERS:
		row = _row(_more_box)
		var label := _text(NUMBERS[key][0])
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		var spin := SpinBox.new()
		spin.min_value = NUMBERS[key][1]
		spin.max_value = NUMBERS[key][2]
		spin.step = NUMBERS[key][3]
		spin.custom_minimum_size.x = 130
		spin.value_changed.connect(_on_number_changed.bind(key))
		row.add_child(spin)
		_numbers[key] = spin
	_more_box.add_child(_text("Every piece, in order. Drag to reorder."))
	_list.custom_minimum_size.y = 180
	_list.set_drag_forwarding(_list_drag, _list_can_drop, _list_drop)
	_list.item_selected.connect(func(i: int) -> void: _pick(_list.get_item_metadata(i)))
	_more_box.add_child(_list)
	_button(_more_box, "Delete this track", func() -> void: _ask("Delete \"%s\" for good?" % layout.track_name, _delete_track))
	_show_more(_more)

	var foot: VBoxContainer = $Panel/Frame/Foot
	foot.add_child(HSeparator.new())
	row = _row(foot)
	_light.text = "●"
	_light.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(_light)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.size_flags_horizontal = SIZE_EXPAND_FILL
	_status.custom_minimum_size.y = 48
	row.add_child(_status)
	row = _row(foot)
	_fix_button = _button(row, "Fix it for me", _fix)
	_fix_button.size_flags_horizontal = SIZE_EXPAND_FILL
	_other_button = _button(row, "Another way", _show_other_way)
	_drive = _button(foot, "DRIVE IT  (F5)", _test_drive)
	_drive.custom_minimum_size.y = 52
	_drive.add_theme_font_size_override("font_size", 22)
	_paint(_drive, Color(0.1, 0.5, 0.25))
	_paint(_fix_button, Color(0.12, 0.38, 0.72))
	row = _row(foot)
	_export = _button(row, "Put in game", _on_export_pressed)
	_unexport = _button(row, "Take out of game", _on_unexport_pressed)
	for button: Button in [_export, _unexport]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
	_button(foot, "Back to menu", func() -> void:
		_save_changes()
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))


## Gives a button that matters a colour of its own.
static func _paint(button: Button, color: Color) -> void:
	var shades := {"normal": color, "hover": color.lightened(0.15), "pressed": color.darkened(0.2)}
	for state: String in shades:
		var look := StyleBoxFlat.new()
		look.bg_color = shades[state]
		look.set_corner_radius_all(8)
		look.set_content_margin_all(6)
		button.add_theme_stylebox_override(state, look)


## Buttons and fields that stand out from the panel.
static func _looks() -> Theme:
	var looks := Theme.new()
	var colors := {"normal": Color(1, 1, 1, 0.1), "hover": Color(1, 1, 1, 0.2), "pressed": Color(1, 0.8, 0.1, 0.35), "disabled": Color(1, 1, 1, 0.04)}
	for state: String in colors:
		var box := StyleBoxFlat.new()
		box.bg_color = colors[state]
		box.set_corner_radius_all(6)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		looks.set_stylebox(state, "Button", box)
		looks.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var box := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	box.fill(Color(1, 1, 1, 0.65))
	box.fill_rect(Rect2i(2, 2, 12, 12), Color(0, 0, 0, 0.5))
	looks.set_icon("unchecked", "CheckBox", ImageTexture.create_from_image(box))
	var field: StyleBoxFlat = looks.get_stylebox("normal", "Button").duplicate()
	field.bg_color = Color(0, 0, 0, 0.45)
	looks.set_stylebox("normal", "LineEdit", field)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.09, 0.09, 0.13)
	panel.set_content_margin_all(12)
	looks.set_stylebox("panel", "PanelContainer", panel)
	looks.set_constant("separation", "VBoxContainer", 6)
	return looks


## A grid under the track, with a line every 100 metres.
func _build_floor() -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec2 place;
void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float lines(vec2 at, float wide) {
	vec2 away = abs(fract(at - 0.5) - 0.5) / (fwidth(at) * wide);
	return 1.0 - min(min(away.x, away.y), 1.0);
}
void fragment() {
	float fade = exp(-length(VERTEX) / 9000.0);
	float grid = max(lines(place / 100.0, 1.0) * 0.35, lines(place / 500.0, 1.6));
	ALBEDO = mix(vec3(0.01, 0.012, 0.026), vec3(0.055, 0.075, 0.15), grid * fade);
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(40000, 40000)
	plane.material = material
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = plane
	floor_mesh.position.y = -14.0
	add_child(floor_mesh)


func _show_more(on: bool) -> void:
	_more = on
	_more_box.visible = on
	_simple_button.set_pressed_no_signal(not on)
	_advanced_button.set_pressed_no_signal(on)
	if on and is_node_ready():
		await get_tree().process_frame
		var scroll: ScrollContainer = $Panel/Frame/Scroll
		scroll.scroll_vertical = int(_title.position.y)


## A line of help over the map, which changes with what is being done.
func _build_tip() -> void:
	_tip.mouse_filter = MOUSE_FILTER_IGNORE
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_theme_font_size_override("font_size", 22)
	_tip.add_theme_constant_override("outline_size", 8)
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_tip)
	_tip.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_tip.offset_left = TrackView.COVERED + 60.0
	_tip.offset_right = -60.0
	_tip.offset_top = 18.0


func _show_tip() -> void:
	var seg := _piece()
	if view.drawing:
		_tip.text = "Hold the left mouse button and draw your lap in one go. Let go when you're done."
	elif _message:
		_tip.text = _message
	elif _loose and _ending.is_empty():
		_tip.text = "There's no way back to the start from here. Take a piece off, or turn the road."
	elif _loose:
		_tip.text = "Click a piece to add it to the end, or grab the yellow arrow and pull the road along.\nThe blue road is how the game would finish the lap."
	elif _undo.is_empty():
		_tip.text = "Drag a piece from the left onto the road, or grab a white dot and pull.\nDrag empty space to look around. The wheel zooms, the right button moves the map."
	elif seg.has("paths"):
		_tip.text = "A split. Click one of its paths to change just that one."
	elif seg.get("type", "") == "loop":
		_tip.text = "Drag the blue arrows to size the loop. Twist the orange dial to move its exit."
	elif seg.get("type", "") == "corkscrew":
		_tip.text = "Drag the blue arrows to make the corkscrew longer or shorter."
	elif seg.get("type", "") == "jump":
		_tip.text = "Jumps keep their shape. Under \"Advanced\" you can change how steep they are."
	elif inside >= 0:
		_tip.text = "You're changing one path of a split. The road grows if a piece needs more room."
	elif seg.get("turn", 0.0) != 0.0:
		_tip.text = "Pull the yellow dots to bend the road. Twist the orange dial to lean it."
	else:
		_tip.text = "Pull the yellow dots to move the road. Drag the blue arrows to raise or lower it.\nTwist the orange dial to lean it."


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	return row


func _text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _ask(question: String, action: Callable) -> void:
	_confirm.dialog_text = question
	_confirm_action = action
	_confirm.popup_centered()


# --- Files ---

## Lists the drafts by the names their tracks have.
func _refresh_files() -> void:
	_files.clear()
	for file in DirAccess.get_files_at(DRAFT_DIR):
		if file.ends_with(".json"):
			var data = JSON.parse_string(FileAccess.get_file_as_string(DRAFT_DIR.path_join(file)))
			_files.add_item(str(data.get("name", "")) if data is Dictionary and data.get("name", "") else file.get_basename())
			_files.set_item_metadata(-1, DRAFT_DIR.path_join(file))
	_show_current_file()


func _show_current_file() -> void:
	_files.select(-1)
	for i in _files.item_count:
		if _files.get_item_metadata(i) == draft_path:
			_files.select(i)


func _newest() -> String:
	var newest := ""
	for i in _files.item_count:
		var path: String = _files.get_item_metadata(i)
		if newest == "" or FileAccess.get_modified_time(path) > FileAccess.get_modified_time(newest):
			newest = path
	return newest


func _open(path: String) -> void:
	_save_changes()
	draft_path = path
	_show_current_file()
	layout = TrackLayout.load_file(path)
	_stretch_jumps()
	_fresh = false
	_after_load()


## Jumps in older tracks may be shorter than that size is now.
func _stretch_jumps() -> void:
	var shaper := TrackShaper.new(layout.segments, Vector3.INF, layout.loose)
	var old := false
	for seg: Dictionary in shaper.segments:
		for piece: Dictionary in seg.paths[0] if seg.has("paths") else [seg]:
			if piece.get("type", "") == "jump" and absf(piece.length - TrackLayout.jump_shape(piece).length) > 1.0:
				old = true
		if seg.get("type", "") == "jump":
			seg["length"] = roundf(TrackLayout.jump_shape(seg).length)
	if old and shaper.join():
		layout.segments = shaper.segments if layout.loose else TrackSketch.settle(shaper.segments)
		layout.rebuild()


## A plain lap, for when there is nothing else to show.
func _new_track() -> void:
	_save_changes()
	layout = TrackLayout.new()
	layout.track_name = "New track"
	layout.segments = [
		{"type": "straight", "length": 250.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 25.0},
		{"type": "straight", "length": 400.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 25.0},
		{"type": "straight", "length": 400.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 25.0},
		{"type": "straight", "length": 400.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 25.0},
		{"type": "straight", "length": 150.0},
	]
	draft_path = ""
	_files.select(-1)
	_after_load()


func _show_start() -> void:
	_stop_drawing()
	_start.open(layout.track_name if draft_path else "")


func _start_drawing() -> void:
	_start.hide()
	track.visible = false
	_highlight.visible = false
	view.start_drawing()
	_message = ""
	_show_tip()


func _stop_drawing() -> void:
	if view.drawing:
		view.drawing = false
		track.visible = true
		_highlight.visible = true
		view.frame_view()
		_show_tip()


func _on_drawn(line: PackedVector2Array) -> void:
	# A stray click isn't a drawing.
	if line.size() < 4:
		return
	var made := TrackSketch.trace(line)
	if made.is_empty():
		_tip.text = "That one can't be a lap. Draw one big loop that ends where it started."
		return
	_stop_drawing()
	_make(made)


## Opens a track that TrackSketch made, and saves it as a new one.
func _make(made: Dictionary) -> void:
	_start.hide()
	if made.is_empty():
		_message = "That didn't work out. Try another one."
		_show_tip()
		return
	_save_changes()
	if _fresh:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(draft_path))
	var rng := RandomNumberGenerator.new()
	layout = TrackLayout.new()
	layout.track_name = TrackSketch.random_name(rng)
	layout.weather = made.get("weather", "clear")
	layout.scenery = TrackSketch.random_scenery(rng)
	layout.segments = made.segments
	draft_path = ""
	_after_load()
	view.turn_to(made.turn)
	save()
	_fresh = true


func _delete_track() -> void:
	_unsaved = false
	_save_timer.stop()
	if draft_path:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(draft_path))
	draft_path = ""
	_refresh_files()
	if _files.item_count > 0:
		_open(_newest())
	else:
		_new_track()
	_show_start()


func _after_load() -> void:
	_unsaved = false
	_save_timer.stop()
	selected = 0
	inside = -1
	way = 0
	_message = ""
	_undo = []
	_redo = []
	_last = draft_path
	_name.text = layout.track_name
	_weather.select(maxi(Weather.KINDS.keys().find(layout.weather), 0))
	for lap: int in _later:
		_later[lap].select(Weather.KINDS.keys().find(layout.weather_on_lap.get(lap, "")) + 1)
	_show_scenery()
	layout.rebuild()
	# Auto straights become plain ones, now that any piece can give.
	if layout.errors.is_empty():
		for i in layout.segments.size():
			layout.segments[i]["length"] = snappedf(layout.seg_length[i], 0.001)
			layout.segments[i].erase("auto")
	_rebuild()
	view.frame_view()


## Something changed, so it is saved in a moment.
func _touch() -> void:
	_unsaved = true
	_fresh = false
	_save_timer.start()


func _save_changes() -> void:
	if view.pulling:
		_save_timer.start()
	elif _unsaved:
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_changes()


## Saves the draft. A new draft gets a file named after the track.
func save() -> bool:
	if draft_path == "":
		var stem := layout.track_name.to_lower().strip_edges().replace(" ", "_").validate_filename()
		if stem == "":
			stem = "track"
		draft_path = DRAFT_DIR.path_join(stem + ".json")
		var number := 2
		while FileAccess.file_exists(draft_path):
			draft_path = DRAFT_DIR.path_join("%s_%d.json" % [stem, number])
			number += 1
	var error := layout.save_file(draft_path)
	if error != OK:
		_status.text = "Could not save: " + error_string(error)
		return false
	_unsaved = false
	_last = draft_path
	if _files.selected < 0 or _files.get_item_text(_files.selected) != layout.track_name:
		_refresh_files()
	_update_status()
	return true


func _game_path() -> String:
	return GAME_DIR.path_join(draft_path.get_file()) if draft_path != "" else ""


func _on_export_pressed() -> void:
	if not save():
		return
	if FileAccess.file_exists(_game_path()):
		_ask("Replace the version of this track that's in the game?", export_to_game)
	else:
		export_to_game()


func export_to_game() -> void:
	var error := layout.save_file(_game_path())
	_update_status()
	if error != OK:
		_status.text = "Could not export: " + error_string(error)


func _on_unexport_pressed() -> void:
	_ask("Take this track out of the game? The draft stays.", remove_from_game)


func remove_from_game() -> void:
	DirAccess.open(GAME_DIR).remove(_game_path().get_file())
	_update_status()


func _test_drive() -> void:
	if view.pulling or not layout.errors.is_empty() or not save():
		return
	_kept = {"path": draft_path, "undo": _undo, "redo": _redo, "piece": Vector3i(inside, way, selected), "look": view.look()}
	TrackLayout.current_path = draft_path
	TrackLayout.from_editor = true
	get_tree().change_scene_to_file(RACE_SCENE)


# --- Editing ---

func _changed() -> void:
	_message = ""
	_touch()
	_rebuild_timer.start()


## The road being worked on.
func _road() -> TrackLayout:
	return layout.road(inside, way)


## The pieces of the road being worked on, in the pieces of a whole track.
func _list_in(pieces: Array) -> Array:
	return pieces if inside < 0 else pieces[inside].paths[way]


func _piece() -> Dictionary:
	return _list_in(layout.segments)[selected]


## A track's pieces with a change to one of its roads, which `change` makes with
## a shaper and says whether it worked. The rest is fitted round it. [] if there
## is no room.
func _with_change(base: Array, on: Vector2i, change: Callable, grow := true) -> Array:
	var shaper := TrackShaper.new(base, Vector3.INF, _loose)
	if on.x < 0:
		return shaper.segments if change.call(shaper) else []
	var split := TrackShaper.change_path(shaper.segments[on.x], on.y, change, grow)
	if split.is_empty():
		return []
	shaper.segments[on.x] = split
	return shaper.segments if shaper.join() else []


## Makes a change to the road being worked on, or says there is no room.
func _do(change: Callable, now_selected: int, has_to_fit := false) -> void:
	_preview.mesh = null
	var pieces := _with_change(layout.segments, Vector2i(inside, way), change)
	if not pieces.is_empty() and not _loose:
		pieces = TrackSketch.settle(pieces)
		# A new piece mustn't leave a sound track running into itself.
		if has_to_fit and TrackSketch.crossing(layout.segments).is_empty() and not TrackSketch.crossing(pieces).is_empty():
			pieces = []
	if pieces.is_empty():
		_message = NO_ROOM
		_rebuild()
	else:
		_put_in(pieces, Vector3i(inside, way, now_selected))


## Takes over new pieces for the whole track.
func _put_in(pieces: Array, now_selected: Vector3i) -> void:
	_remember(layout.segments)
	layout.segments = pieces
	_take_up(now_selected)
	_message = ""
	_touch()
	_rebuild()


func _take_up(piece: Vector3i) -> void:
	inside = piece.x
	way = piece.y
	selected = piece.z


## Remembers the track as it is, so the next change can be undone.
func _remember(pieces: Array) -> void:
	_undo.append([pieces.duplicate(true), Vector3i(inside, way, selected)])
	if _undo.size() > UNDO_STEPS:
		_undo.pop_front()
	_redo.clear()


func undo() -> void:
	_go_back(_undo, _redo)


func redo() -> void:
	_go_back(_redo, _undo)


func _go_back(from: Array, to: Array) -> void:
	if from.is_empty() or view.pulling:
		return
	to.append([layout.segments.duplicate(true), Vector3i(inside, way, selected)])
	var step: Array = from.pop_back()
	layout.segments = step[0]
	_take_up(step[1])
	_message = ""
	_touch()
	_rebuild()


func _on_name_changed(text: String) -> void:
	layout.track_name = text
	_touch()


func _on_scenery_picked(index: int) -> void:
	var id: String = Scenery.KINDS.keys()[index]
	if not id in layout.scenery:
		layout.scenery.append(id)
	elif layout.scenery.size() > 1:
		layout.scenery.erase(id)
	_show_scenery()
	_touch()


func _show_scenery() -> void:
	_scenery.text = " + ".join(layout.scenery.map(func(id): return Scenery.KINDS[id].name))
	for i in Scenery.KINDS.size():
		_scenery.get_popup().set_item_checked(i, Scenery.KINDS.keys()[i] in layout.scenery)


func _on_weather_picked(index: int) -> void:
	layout.weather = Weather.KINDS.keys()[index]
	_touch()


## The first choice is no change.
func _on_later_weather_picked(index: int, lap: int) -> void:
	if index == 0:
		layout.weather_on_lap.erase(lap)
	else:
		layout.weather_on_lap[lap] = Weather.KINDS.keys()[index - 1]
	_touch()


func _on_number_changed(value: float, key: String) -> void:
	if _loading:
		return
	var index := selected
	if key == "rolls" and value == 0.0:
		# Never flat: one more step the same way turns it over to the other side.
		value = -signf(_piece().get("rolls", 1))
	_do(func(shaper: TrackShaper) -> bool:
		var seg: Dictionary = shaper.segments[index]
		if key not in ["length", "turn"]:
			_put(seg, key, value)
		if key in ["launch", "land"]:
			seg["length"] = roundf(TrackLayout.jump_shape(seg).length)
		if key == "turn" and value == 0.0:
			seg.erase("bank")
		elif key == "turn" and seg.has("bank") and not seg.get("turn", 0.0):
			# A straight's lean stays on the side it is on.
			seg["bank"] *= signf(value)
		if seg.type == "corkscrew":
			var least: float = CORKSCREW_LENGTHS[0] * absf(seg.rolls)
			return shaper.reshape(index, maxf(value if key == "length" else float(seg.length), least), 0.0)
		return shaper.reshape(index, value if key == "length" else float(seg.length), value if key == "turn" else float(seg.get("turn", 0.0))), index)


func _on_lean_changed(value: float) -> void:
	_set_value("bank", value * _side_of(_piece()), 0.0)


## Which way a piece leans if its bank is above 0: into its turn, or else right.
static func _side_of(seg: Dictionary) -> float:
	return signf(seg.get("turn", 0.0)) if seg.get("turn", 0.0) else 1.0


func _on_slope_changed(value: float) -> void:
	if _loading:
		return
	var index := selected
	_do(func(shaper: TrackShaper) -> bool:
		var seg: Dictionary = shaper.segments[index]
		var rise := snappedf(sin(deg_to_rad(value)) * seg.length / STEEPEST, 0.1)
		if inside >= 0:
			# A path has to end at the height it started from.
			_index = index + 1
			_raise(shaper.segments, rise - seg.get("rise", 0.0))
		else:
			_put(seg, "rise", clampf(rise, -150.0, 150.0))
		return shaper.reshape(index, seg.length, seg.get("turn", 0.0)), index)


## Values left at their default aren't written, which keeps the files short.
func _set_value(key: String, value: Variant, default: Variant) -> void:
	if _loading:
		return
	_remember(layout.segments)
	if value == default:
		_piece().erase(key)
	else:
		_piece()[key] = value
	_changed()


func _walls_everywhere() -> void:
	_remember(layout.segments)
	for seg: Dictionary in layout.segments:
		for list: Array in seg.get("paths", [[seg]]):
			for piece: Dictionary in list:
				if _bare.button_pressed:
					piece["open"] = true
				else:
					piece.erase("open")
	_changed()


## Adds a piece after the selected one, or to the end of a lap that isn't done.
func _add_segment(kind: String) -> void:
	var piece: Dictionary = TEMPLATES[kind]
	if inside >= 0 and piece.has("paths"):
		# There are no splits inside a split.
		_insert(piece, Vector3i(-1, 0, inside + 1), -1.0)
	else:
		_insert(piece, _after_selected(), -1.0)


func _copy() -> void:
	_insert(_piece(), _after_selected(), -1.0)


## The place after the selected piece, but not past the end of a path.
func _after_selected() -> Vector3i:
	if _loose and inside < 0:
		return Vector3i(-1, 0, layout.segments.size())
	return Vector3i(inside, way, selected + 1 if inside < 0 else mini(selected + 1, _road().segments.size() - 1))


func _insert(piece: Dictionary, at: Vector3i, split_at: float) -> void:
	_take_up(Vector3i(at.x, at.y, 0))
	_do(func(shaper: TrackShaper) -> bool: return shaper.insert(at.z, piece, split_at), at.z, true)
	if _loose:
		view.keep_in_view()


func _delete() -> void:
	var count := _road().segments.size()
	if _loose and inside < 0:
		if selected == 0:
			_message = "The start line has to stay."
			_show_tip()
			return
	elif count < 3:
		_message = "This path needs its last two pieces. \"Remove path\" takes the whole path away." if inside >= 0 else ""
		_show_tip()
		return
	var index := selected
	_do(func(shaper: TrackShaper) -> bool: return shaper.remove(index), mini(index, count - 2))


func _add_path() -> void:
	var index := inside if inside >= 0 else selected
	var split := TrackShaper.add_path(layout.segments[index])
	if split.is_empty():
		_message = "There's no room for another path. Pull the others further apart first."
		_show_tip()
		return
	var pieces := layout.segments.duplicate(true)
	pieces[index] = split
	_put_in(TrackSketch.settle(pieces), Vector3i(index, split.paths.size() - 1, 0))


## Takes away the path being worked on. The last one left becomes plain road.
func _drop_path() -> void:
	var pieces := layout.segments.duplicate(true)
	var split: Dictionary = pieces[inside]
	split.paths.remove_at(way)
	split["length"] = TrackShaper.length_of(split.paths[0])
	var now := Vector3i(inside, 0, 0)
	if split.paths.size() == 1:
		var left: Array = split.paths[0]
		for i: int in [0, -1]:
			left[i] = TrackLayout.level(left[i])
		pieces.remove_at(inside)
		for i in left.size():
			pieces.insert(inside + i, left[i])
		now = Vector3i(-1, 0, inside)
	_put_in(pieces, now)


## Moves a piece to another place in the order.
func _move_to(from: int, to: int) -> void:
	_do(func(shaper: TrackShaper) -> bool:
		shaper.segments.insert(to, shaper.segments.pop_at(from))
		return shaper.join(), to)


## Works out a way to finish a lap that isn't joined yet, and shows it.
func _find_ending() -> void:
	_ending = []
	_finish = null
	if _loose:
		_finish = Finish.new(layout.segments)
		_ending = _finish.next()
	_show_ending()


func _show_ending() -> void:
	_end_view.mesh = null
	view.ending = null
	if not _ending.is_empty():
		view.ending = TrackLayout.new()
		view.ending.segments = _ending
		view.ending.rebuild()
		_end_view.mesh = _ribbon(view.ending, Vector3i(-2, 0, 0), Color(), Color(0.25, 0.6, 1), 0.5, layout.length)


## Shows another way to finish the lap. After the last one it starts over.
func _show_other_way() -> void:
	var other := _finish.next()
	if other.is_empty():
		_find_ending()
	else:
		_ending = other
		_show_ending()
	view.keep_in_view()


## Takes the way back to the start that is on show.
func _finish_lap() -> void:
	if _ending.is_empty():
		return
	_put_in(_ending, Vector3i(-1, 0, mini(layout.segments.size(), _ending.size() - 1)))
	_message = "That's a lap! Change anything you like, or press DRIVE IT."
	_show_tip()


## Finishes a lap that isn't joined yet, or puts a bridge where roads cross.
func _fix() -> void:
	if _loose:
		_finish_lap()
		return
	var pieces := TrackSketch.settle(layout.segments)
	var solved := TrackSketch.crossing(pieces).is_empty()
	_put_in(pieces, Vector3i(-1, 0, mini(selected, pieces.size() - 1)))
	if not solved:
		_message = "There's no room for a bridge here. Pull the two roads apart."
		_show_tip()


# --- Dragging ---

## Shows how the lap would run with the held piece in it.
func _show_ghost(piece: Dictionary, at: Vector3i, split_at: float) -> void:
	_preview.mesh = null
	_end_view.visible = piece.is_empty()
	if piece.is_empty():
		return
	var pieces := _with_change(layout.segments, Vector2i(at.x, at.y), func(shaper: TrackShaper) -> bool: return shaper.insert(at.z, piece, split_at))
	if not pieces.is_empty():
		var ghost := TrackLayout.new()
		ghost.segments = pieces
		ghost.rebuild()
		_preview.mesh = _ribbon(ghost, at, Color(0.4, 1, 0.5), Color(0.6, 0.8, 1), 0.45)


func _list_drag(at: Vector2) -> Variant:
	var from := _list.get_item_at_position(at, true)
	if from < 0:
		return null
	set_drag_preview(_text(_list.get_item_text(from)))
	return {"move": _list.get_item_metadata(from)}


func _list_can_drop(at: Vector2, data: Variant) -> bool:
	var to := _list.get_item_at_position(at)
	if to < 0 or not data is Dictionary or not data.has("move"):
		return false
	# Pieces stay on their own road.
	var piece: Vector3i = _list.get_item_metadata(to)
	return piece.x == data.move.x and piece.y == data.move.y


func _list_drop(at: Vector2, data: Variant) -> void:
	var to: Vector3i = _list.get_item_metadata(_list.get_item_at_position(at))
	if to != data.move:
		_take_up(data.move)
		_move_to(data.move.z, to.z)


func _on_pull_started(kind: String, piece: Vector3i) -> void:
	if piece.x != inside or piece.y != way:
		_pick(piece)
	_kind = kind
	_index = piece.z
	_pending = Vector3.INF
	_before = layout.segments.duplicate(true)
	_good = _before
	_message = ""
	view.note = ""
	# A path's own map starts where the split does.
	var road := _road()
	var start := layout.frame_at(road.from_s) if inside >= 0 else Transform3D()
	_turned = start.basis.inverse()
	_places.clear()
	for i in road.segments.size():
		var at := start.affine_inverse() * road.point(road.seg_start[i], 0, 0)
		_places.append(Vector2(at.x, at.z))
	if _loose and inside < 0:
		var end := TrackShaper.walk(layout.segments, false)
		_places.append(Vector2(end.x, end.y))
	_end_view.visible = false


## Follows the mouse once per picture, however often it moves in between.
func _process(_delta: float) -> void:
	if view.pulling and _pending != Vector3.INF:
		var by := _pending
		_pending = Vector3.INF
		_pull(by)


func _pull(by: Vector3) -> void:
	var pieces := []
	if _kind in ["joint", "piece"]:
		var joints := [_index] if _kind == "joint" else [_index, _index + 1]
		if _loose and inside < 0:
			joints = [joints[-1]]
		var to := Vector2.ZERO
		for joint: int in joints:
			to += _places[joint] / joints.size()
		var moved := _turned * Vector3(by.x, 0, by.z)
		to += Vector2(moved.x, moved.z)
		var pull := func(shaper: TrackShaper) -> bool: return shaper.pull(joints, to)
		pieces = _with_change(_before, Vector2i(inside, way), pull, false)
		if pieces.is_empty():
			# From where the drag has got to it may still be within reach.
			pieces = _with_change(_good, Vector2i(inside, way), pull, false)
		view.note = "%d m" % roundi(Vector2(by.x, by.z).length())
	else:
		pieces = _with_change(_before, Vector2i(inside, way), func(shaper: TrackShaper) -> bool:
			_reform(shaper.segments, by)
			if _kind == "raise":
				# A climb covers less of the map, so the lap has to close up again.
				return shaper.join()
			var seg: Dictionary = shaper.segments[_index]
			return shaper.reshape(_index, seg.length, seg.get("turn", 0.0)), false)
	if pieces.is_empty():
		view.note = "That's as far as it goes"
	else:
		_good = pieces
		layout.segments = _good
		layout.rebuild()
		view.road = _road()
		_draw_preview()
	view.queue_redraw()


## Changes the dragged piece's height, size or lean.
func _reform(list: Array, by: Vector3) -> void:
	if _kind == "raise":
		_raise(list, by.y)
		return
	var seg: Dictionary = list[_index]
	match _kind:
		"hill":
			var most := minf(120.0, float(seg.length) / 6.0)
			_put(seg, "hill", roundf(clampf(seg.get("hill", 0.0) + by.y, -most, most)))
			if seg.type in ["straight", "hill"]:
				seg["type"] = "hill" if seg.has("hill") else "straight"
			view.note = "Hill %d m" % roundi(seg.get("hill", 0.0))
		"size":
			var corkscrew: bool = seg.type == "corkscrew"
			var least: float = CORKSCREW_LENGTHS[0] * absf(seg.rolls) if corkscrew else LOOP_LENGTHS[0]
			seg["length"] = roundf(clampf(seg.length + by.y * 3.5, least, CORKSCREW_LENGTHS[1] if corkscrew else LOOP_LENGTHS[1]))
			view.note = "%s %d m of road" % [seg.type.capitalize(), roundi(seg.length)]
		"twist":
			if seg.type == "loop":
				_put(seg, "drift", roundf(clampf(seg.get("drift", 0.0) + by.x, -150.0, 150.0)))
				view.note = "Exit %d m %s" % [absi(roundi(seg.get("drift", 0.0))), "right" if seg.get("drift", 0.0) >= 0.0 else "left"]
			else:
				var side := _side_of(seg)
				var lean := roundf(clampf(seg.get("bank", 0.0) * side + by.x, -90.0, 90.0))
				_put(seg, "bank", 0.0 if absf(lean) < 3.0 else lean * side)
				view.note = _lean_text(seg) if seg.has("bank") else "Level"


## Lifts a joint: the piece before it climbs, and the one after comes back down.
## Loops and jumps keep their shape, so the next piece along takes over from them.
## The ends of a path can't, as they stay level. On a lap that isn't joined yet,
## everything after it is lifted too.
func _raise(pieces: Array, by: float) -> void:
	var up := _index - 1
	while up > 0 and TrackLayout.keeps_shape(pieces[up]):
		up -= 1
	var down := _index
	while down < pieces.size() - 1 and TrackLayout.keeps_shape(pieces[down]):
		down += 1
	if inside >= 0 and (up < 1 or down > pieces.size() - 2):
		view.note = "There's no level road next to this to lift"
		return
	var low := -150.0
	var high := 150.0
	var free_end := _loose and inside < 0
	for side: Array in [[up, 1.0]] if free_end else [[up, 1.0], [down, -1.0]]:
		var seg: Dictionary = pieces[side[0]]
		var most := maxf(minf(150.0, float(seg.length) / 4.0), absf(seg.get("rise", 0.0)))
		var now: float = seg.get("rise", 0.0) * side[1]
		low = maxf(low, -most - now)
		high = minf(high, most - now)
	by = roundf(clampf(by, low, high))
	_put(pieces[up], "rise", pieces[up].get("rise", 0.0) + by)
	if not free_end:
		_put(pieces[down], "rise", pieces[down].get("rise", 0.0) - by)
	view.note = "%+d m" % roundi(by)


func _put(seg: Dictionary, key: String, value: float) -> void:
	if key == "hill":
		# It is theirs now, and not a bridge to be taken away again.
		seg.erase("bridge")
	if value == 0.0:
		seg.erase(key)
	else:
		seg[key] = value


func _on_pull_ended() -> void:
	if _pending != Vector3.INF:
		_pull(_pending)
		_pending = Vector3.INF
	_preview.mesh = null
	track.visible = true
	_highlight.visible = true
	_end_view.visible = true
	if _good != _before:
		_remember(_before)
		if layout.errors.is_empty():
			layout.segments = TrackSketch.settle(_good)
		_touch()
	_rebuild()
	if _loose:
		view.keep_in_view()


## A plain ribbon that stands in for the track while it is being pulled, as the
## real one takes too long to build for every movement of the mouse.
func _draw_preview() -> void:
	track.visible = false
	_highlight.visible = false
	_preview.mesh = _ribbon(layout, Vector3i(inside, way, selected), Color(1, 0.8, 0.1), Color(0.55, 0.6, 0.8), 1.0)


## The road as a plain ribbon, from a distance along the lap on, with one piece
## in another colour.
func _ribbon(shape: TrackLayout, marked: Vector3i, mark: Color, plain: Color, solid: float, from := 0.0) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for road in shape.roads():
		if road.parent and road.from_s < from:
			continue
		var first := 0.0 if road.parent else from
		var steps := ceili((road.length - first) / 9.0)
		var verts := PackedVector3Array()
		var colors := PackedColorArray()
		for i in steps + 1:
			var s := minf(first + (road.length - first) * i / steps, road.length - 0.01)
			var frame := road.frame_at(s)
			var piece := road.piece_spot(s)
			var color := mark if piece == marked or marked.x < 0 and piece.x == marked.z else plain
			for x in [-Track.ROAD_HALF_WIDTH, Track.ROAD_HALF_WIDTH]:
				verts.append(frame * Vector3(x, 1.0 + road.way * 0.2, 0))
				colors.append(Color(color if x < 0.0 else color.darkened(0.4), solid))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _preview_material)
	return mesh


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	if event.keycode == KEY_F5:
		_test_drive()
		return
	if event.keycode == KEY_ESCAPE and view.drawing:
		_show_start()
	if get_viewport().gui_get_focus_owner() is LineEdit or _start.visible or view.drawing:
		return
	var control: bool = event.ctrl_pressed
	if control and event.keycode == KEY_Z and not event.shift_pressed:
		undo()
	elif control and (event.keycode == KEY_Y or event.keycode == KEY_Z):
		redo()
	elif control and event.keycode == KEY_S:
		save()
	elif event.keycode == KEY_DELETE and not event.is_echo():
		_delete()


## Selects a piece of the lap itself.
func _select(index: int) -> void:
	_pick(Vector3i(-1, 0, index))


func _pick(piece: Vector3i) -> void:
	_take_up(piece)
	_message = ""
	view.road = _road()
	view.selected = selected
	view.queue_redraw()
	_show_in_list()
	_show_segment()
	_draw_highlight()
	_show_tip()


func _show_in_list() -> void:
	for i in _list.item_count:
		if _list.get_item_metadata(i) == Vector3i(inside, way, selected):
			_list.select(i)
	_list.ensure_current_is_visible()


# --- Display ---

func _rebuild() -> void:
	layout.rebuild()
	_loose = layout.loose
	_find_ending()
	track.build(layout, false)
	view.layout = layout
	view.road = _road()
	view.selected = selected
	view.queue_redraw()
	_list.clear()
	for i in layout.segments.size():
		_list.add_item("%d  %s" % [i + 1, _describe(layout.segments[i], layout.seg_length[i])])
		_list.set_item_metadata(-1, Vector3i(-1, 0, i))
		for path: TrackLayout in layout.splits.get(i, []):
			for k in path.segments.size():
				_list.add_item("      %s  %s" % [_way_name(i, path.way), _describe(path.segments[k], path.seg_length[k])])
				_list.set_item_metadata(-1, Vector3i(i, path.way, k))
	_show_in_list()
	_show_segment()
	_draw_highlight()
	_update_status()


## What to call a path: by the side it is on, going round the lap.
func _way_name(split: int, of_way: int) -> String:
	var group: Array = layout.splits[split]
	var start := layout.frame_at(group[0].from_s).affine_inverse()
	var sides := group.map(func(path: TrackLayout) -> float: return (start * path.point(path.length / 2.0, 0, 0)).x)
	var place := sides.filter(func(x: float) -> bool: return x < sides[of_way]).size()
	if group.size() == 2:
		return ["Left path", "Right path"][place]
	return ["Left path", "Middle path", "Right path"][place] if group.size() == 3 else "Path %d" % (place + 1)


func _describe(seg: Dictionary, seg_length: float) -> String:
	if seg.has("paths"):
		return "Split, %d paths" % seg.paths.size()
	var title: String = str(seg.get("type", "straight")).capitalize() if not seg.has("size") else TrackLayout.JUMPS[seg.size].name
	var text := "%s  %d m" % [title, roundi(seg_length)]
	var turn: float = seg.get("turn", 0.0)
	if turn != 0.0:
		text += "  %d° %s" % [roundi(absf(turn)), "right" if turn > 0.0 else "left"]
	if seg.has("rolls"):
		text += "  rolls %s%s" % ["" if absf(seg.rolls) < 2.0 else "%d times " % absi(roundi(seg.rolls)), "right" if seg.rolls > 0.0 else "left"]
	if seg.has("bank") and turn == 0.0:
		text += "  " + _lean_text(seg).to_lower()
	if seg.get("tunnel", false):
		text += "  tunnel"
	if seg.get("open", false):
		text += "  no walls"
	if seg.get("recharge", "") != "":
		text += "  energy " + seg.recharge
	return text


static func _lean_text(seg: Dictionary) -> String:
	var lean: float = seg.bank * _side_of(seg)
	return "Leans %d° %s" % [roundi(absf(lean)), "right" if lean > 0.0 else "left"]


func _show_segment() -> void:
	_loading = true
	var seg := _piece()
	var type: String = seg.get("type", "straight")
	var at_end := inside >= 0 and selected in [0, _road().segments.size() - 1]
	for key in _numbers:
		_numbers[key].value = seg.get(key, 0.0)
		# Jumps are shaped by their angles alone, splits by their paths, and the
		# ends of a path stay level.
		_numbers[key].get_parent().visible = ONLY.get(key, type) == type and (type not in ["jump", "split"] or ONLY.has(key)) and not (at_end and key in ["hill", "rise"]) and not (type == "corkscrew" and key not in ["length", "rolls"])
	_lean.value = seg.get("bank", 0.0) * _side_of(seg)
	_slope.value = roundf(rad_to_deg(asin(clampf(seg.get("rise", 0.0) * STEEPEST / _road().seg_length[selected], -1.0, 1.0))))
	_lean.get_parent().visible = not TrackLayout.keeps_shape(seg) and not at_end
	_roll_button.visible = type == "corkscrew"
	_title.text = _describe(seg, _road().seg_length[selected])
	_tunnel.get_parent().visible = type not in ["jump", "split"] and not at_end
	_bare.get_parent().visible = type != "split"
	_tunnel.button_pressed = seg.get("tunnel", false)
	_bare.button_pressed = seg.get("open", false)
	_recharge.select(maxi(RECHARGE.find(seg.get("recharge", "")), 0))
	var split := inside if inside >= 0 else selected if type == "split" else -1
	_split_info.visible = split >= 0
	_split_row.visible = split >= 0
	_drop_path_button.visible = inside >= 0
	_whole_button.visible = inside >= 0
	if split >= 0:
		_split_info.text = _compare(split)
	_loading = false


## How the paths of a split compare, with a mark at the one being worked on.
func _compare(split: int) -> String:
	var group: Array = layout.splits[split]
	var shortest: float = group.map(func(path: TrackLayout) -> float: return path.length).min()
	var lines := PackedStringArray()
	for path: TrackLayout in group:
		var more := (path.length - shortest) / USUAL_SPEED
		var text := "%s: %d m" % [_way_name(split, path.way), roundi(path.length)]
		if more >= 0.05:
			text += ", about %.1f s longer" % more
		lines.append(("> " if inside >= 0 and path.way == way else "   ") + text)
	return "\n".join(lines)


func _update_status() -> void:
	var joined := layout.errors.is_empty()
	var crossing := joined and not layout.find_overlap(Track.CLEARANCE).is_empty()
	if _loose:
		_status.text = "Not a lap yet. %.1f km built." % (layout.length / 1000.0)
	elif not joined:
		_status.text = "A path of the split doesn't reach its end."
	elif crossing:
		_status.text = "Two roads run into each other."
	else:
		_status.text = "Ready to race. %.1f km, about %d s a lap." % [layout.length / 1000.0, roundi(layout.length / USUAL_SPEED)]
	var in_game := draft_path != "" and FileAccess.file_exists(_game_path())
	_status.text += "\nNot saved yet" if draft_path == "" else "\nSaving" if _unsaved else "\nSaved"
	if _export.visible:
		_status.text += ". In the game." if in_game else ". Not in the game."
	_light.modulate = Color(1.0, 0.4, 0.3) if not joined else Color(1.0, 0.8, 0.1) if crossing else Color(0.3, 1.0, 0.45)
	_fix_button.visible = _loose or crossing
	_fix_button.text = "Finish the lap" if _loose else "Fix it for me"
	_fix_button.disabled = _loose and _ending.is_empty()
	_other_button.visible = _loose and not _ending.is_empty()
	_drive.disabled = not joined
	_export.disabled = not joined
	_export.text = "Update in game" if in_game else "Put in game"
	_unexport.disabled = not in_game
	_show_tip()


## A yellow ribbon hovering over the selected segment.
func _draw_highlight() -> void:
	var road := _road()
	var start := road.seg_start[selected]
	var seg_len := road.seg_length[selected]
	var steps := maxi(int(seg_len / 8.0), 2)
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.8, 0.1)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
	for i in steps + 1:
		var s := minf(start + seg_len * i / steps, road.length - 0.01)
		mesh.surface_add_vertex(road.point(s, -9.0, 1.0))
		mesh.surface_add_vertex(road.point(s, 9.0, 1.0))
	mesh.surface_end()
	_highlight.mesh = mesh
