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
## roads that cross are kept apart the way the track is set to. Every change is
## saved by itself.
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
	"Left": {"type": "turn", "length": 200.0, "turn": -45.0, "bank": 12.0},
	"Right": {"type": "turn", "length": 200.0, "turn": 45.0, "bank": 12.0},
	"180 left": {"type": "turn", "length": 900.0, "turn": -180.0, "bank": 90.0},
	"180 right": {"type": "turn", "length": 900.0, "turn": 180.0, "bank": 90.0},
	"Hill": {"type": "hill", "length": 400.0, "hill": 25.0},
	"Waves": {"type": "hill", "length": 1200.0, "hill": 14.0, "humps": 5},
	"Loop": {"type": "loop", "length": 480.0, "drift": 84.0},
	"Corkscrew": {"type": "corkscrew", "length": 600.0, "rolls": 1},
	"Barrel roll": {"type": "corkscrew", "length": 240.0, "rolls": 1, "still": true},
	"Split": TrackShaper.split(),
	"Shortcut": TrackShaper.shortcut(),
	"Small jump": TrackLayout.jump("small"),
	"Medium jump": TrackLayout.jump("medium"),
	"Large jump": TrackLayout.jump("large"),
	"Massive jump": TrackLayout.jump("massive"),
	"Drop": TrackLayout.drop(150.0),
	"Upside down": {"type": "flip", "length": 1200.0, "rolls": 1},
	"Wall ride": {"type": "flip", "length": 1200.0, "rolls": 1, "wall": true},
	"Stairs": {"type": "stairs", "length": 720.0, "fall": 40.0, "steps": 4},
	"Pipe": {"type": "straight", "length": 900.0, "pipe": true},
	"Big tunnel": {"type": "straight", "length": 600.0, "tunnel": true, "big": true},
	"Open ground": {"type": "straight", "length": 700.0, "ground": true},
}
## Which way pulling a loop up or sideways goes, and how far.
const LOOP_LENGTHS := [260.0, 1500.0]
## The shortest a corkscrew gets for every time it rolls over, and the longest.
const CORKSCREW_LENGTHS := [240.0, 3000.0]
## However little it rolls, it is never shorter than this.
const LEAST_ROLL := 40.0
## A road that climbs by R metres over L is at its steepest where the sine is this
## times R / L. See TrackLayout._slope.
const STEEPEST := 1.875
## Setting: [label, lowest, highest, step].
const NUMBERS := {
	"length": ["Length (m)", 40, 3000, 1],
	"turn": ["Turn (°, right +)", -450, 450, 1],
	"hill": ["Hill (m)", -120, 120, 1],
	"humps": ["Humps", 1, 12, 1],
	"rise": ["Rise (m)", -150, 150, 1],
	"drift": ["Sideways drift (m)", -150, 150, 1],
	"rolls": ["Roll (°, right +)", -1080, 1080, 1],
	"fall": ["Falls (m, up -)", -400, 400, 1],
	"steep": ["Steepest (°)", 20, 90, 1],
	"steps": ["Steps", 1, 12, 1],
	"launch": ["Launch angle (°)", 3, 45, 1],
	"land": ["Landing angle (°)", 3, 45, 1],
	"glass_in": ["Road before the glass (%)", 0, 95, 1],
	"glass_out": ["Road after the glass (%)", 0, 95, 1],
}
## The ring world, as in a track's file. A lap made here comes back to where it started.
const RING := {"radius": 1300.0, "turns": 0.0, "along": true}
## What a track can do where its road crosses itself, as the menu says it. In the
## order of TrackLayout.CROSSINGS.
const CROSSING_NAMES := ["One goes over", "Jump over", "Flat crossing"]
## Settings that only one type of piece has.
const ONLY := {"humps": ["hill"], "drift": ["loop"], "rolls": ["corkscrew"], "launch": ["jump"], "land": ["jump"], "fall": ["drop", "stairs"], "steep": ["drop"], "steps": ["stairs"]}
## What the road of a piece can be, as the menu says it and as it is written down.
const ROADS := [["Road", []], ["Tunnel", ["tunnel"]], ["Pipe", ["pipe"]], ["Glass pipe", ["pipe", "glass"]], ["Open ground", ["ground"]], ["Big tunnel", ["tunnel", "big"]], ["Under the ground", ["tunnel", "big", "under"]], ["Glass road", ["glass"]]]
const RECHARGE := ["", "left", "right"]
## Where a roller coaster's rail runs along a piece, see CoasterWay.
const RAILS := [["None", ""], ["Weaves", "weave"], ["Left", "left"], ["Right", "right"], ["Over", "over"], ["Under", "under"]]
## A quick ship's usual speed in metres a second, for guessing times.
const USUAL_SPEED := 200.0

## The last track worked on, and what there was to undo and look at when it was
## taken for a drive.
static var _last := ""
static var _kept := {}
static var _more := false
## Whether the map is drawn the way races look, with its scenery and weather.
static var _pretty := false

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
var _crossings := OptionButton.new()
var _place := OptionButton.new()
var _list := ItemList.new()
var _numbers := {}
## How far the road leans and how steeply it climbs, in degrees.
var _lean := SpinBox.new()
var _slope := SpinBox.new()
## The level a piece is on, and whether the editor picks it.
var _layer := SpinBox.new()
var _layer_auto := CheckBox.new()
var _roll_button: Button
var _made_of := OptionButton.new()
var _recharge := OptionButton.new()
## Weather that hangs over one piece: "" for none, then every kind there is but clear.
var _zone := OptionButton.new()
var _zone_ids: Array[String] = [""]
var _bare := CheckBox.new()
## What stands beside the road, by its key in the track's file: Venue.SETTINGS.
var _beside := {}
var _strip_of := OptionButton.new()
var _rail := OptionButton.new()
var _wheel := CheckBox.new()
var _no_hazards := CheckBox.new()
var _true_lean := CheckBox.new()
var _still := CheckBox.new()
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
## True until a track that was just made here is changed, saved by hand, driven or put
## in the game. Making another one then takes its place.
var _fresh := false
var _rebuild_timer := Timer.new()
var _confirm := ConfirmationDialog.new()
var _confirm_action := Callable()
var _loading := false
var _unsaved := false
var _message := ""
## Something the last change did on its own, which is said along with whatever is said next.
var _note := ""
## What was let go of when a lap was last settled: {pieces, count}.
var _let_go := {}
var _undo := []
var _redo := []
## The lap isn't joined yet.
var _loose := false
## For drawing it the way races look: a ship for the weather to look at, what the map is
## lit with otherwise, and a wait after a change, as the scenery takes a moment to build.
var _weather_now: Weather
var _stand_in := Ship.new()
var _floor := MeshInstance3D.new()
var _plain_sky: Environment
var _plain_sun: DirectionalLight3D
var _scenery_timer := Timer.new()
var _pretty_box := CheckBox.new()
var _dressed_before := false
## Placing scenery by hand, its part of the panel and what is in there.
var _hand := SceneryHand.new()
var _hand_button := Button.new()
## The same for hazards. It brings its own part of the panel.
var _hazards := HazardHand.new()
var _hazards_button := Button.new()
var _hand_box := VBoxContainer.new()
var _hand_from := OptionButton.new()
var _hand_models := ItemList.new()
var _hand_title := Label.new()
var _hand_own := Label.new()
var _hand_tools: Array[Button] = []
## For a loose lap: the ways to finish it, and the one on show.
var _finish: Finish
var _ending := []
var _end_view := MeshInstance3D.new()
## A drag in progress: the pieces as they were, and what is being dragged.
var _before := []
var _good := []
var _kind := ""
var _index := 0
## Where in the row of the last good shape the dragged point is.
var _held_joint := 0
## Where each joint of the road was, on that road's own map, and how to turn a
## drag into its directions.
var _places := []
var _turned := Basis()
var _preview := MeshInstance3D.new()
var _preview_material := StandardMaterial3D.new()
var _pending := Vector3.INF
## What was selected when a drag began.
var _was_selected := Vector3i.ZERO
## The joint that was picked, as (split, path, joint), or TrackView.NO_POINT.
var _point := TrackView.NO_POINT
## Picking several pieces of the road being worked on: whether that is on, and
## the ticked ones by their place in the road.
var _selecting := false
var _ticked: Array = []
## Pieces that were snipped out or copied, to go in somewhere else.
var _clip := []
var _select_button: Button
var _point_button: Button
var _whole_road := CheckBox.new()
## What racers make of the track, and whether to show it.
var _lane := TrackLane.new()
static var _lane_on := true
var _tools_box := VBoxContainer.new()
var _picked_label := Label.new()
var _lift := SpinBox.new()
var _each := SpinBox.new()
var _paste_button: Button
var _same_row: HBoxContainer
var _same := SpinBox.new()


func _ready() -> void:
	Music.play("editor")
	theme = _looks()
	_build_floor()
	add_child(view)
	move_child(view, $Panel.get_index())
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.camera = camera
	add_child(_hand)
	move_child(_hand, $Panel.get_index())
	_hand.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hand.view = view
	_hand.track = track
	_hand.picked.connect(_show_thing)
	_hand.changed.connect(_on_scenery_changed)
	add_child(_hazards)
	move_child(_hazards, $Panel.get_index())
	_hazards.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hazards.view = view
	_hazards.track = track
	_hazards.picked.connect(_show_tip)
	_hazards.changed.connect(_touch)
	view.piece_clicked.connect(_on_piece_clicked)
	view.point_wanted.connect(_on_point_wanted)
	view.point_picked.connect(_on_point_picked)
	view.boxed.connect(_on_boxed)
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
	add_child(_lane)
	_lane.visible = _lane_on
	add_child(_end_view)
	DirAccess.make_dir_recursive_absolute(DRAFT_DIR)
	_build_panel()
	add_child(_highlight)
	_rebuild_timer.one_shot = true
	_rebuild_timer.wait_time = 0.12
	_rebuild_timer.timeout.connect(_rebuild)
	add_child(_rebuild_timer)
	_scenery_timer.one_shot = true
	_scenery_timer.wait_time = 0.7
	_scenery_timer.timeout.connect(_dress)
	add_child(_scenery_timer)
	_plain_sky = $WorldEnvironment.environment
	_plain_sun = $Sun.duplicate()
	_stand_in.controls_enabled = false
	_stand_in.hide()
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
	add_child(EditorMusic.new())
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
	row = _row(box)
	row.add_child(_text("Where"))
	for text: String in ["On a planet", "On a ring world"]:
		_place.add_item(text)
	_place.size_flags_horizontal = SIZE_EXPAND_FILL
	_place.tooltip_text = "On a ring world: the track lies on the inside of a giant ring in space, with land, sea and towns of its own.\nThe land goes along with your road. Where the road dips more than 6 m below the ground, it goes through the ring.\nIt is always clear there, with no hazards, and splits don't work.\nHere the track is drawn flat. Press \"DRIVE IT\" to see the ring."
	_place.item_selected.connect(_on_place_picked)
	row.add_child(_place)
	row = _row(box)
	row.add_child(_text("Crossings"))
	for text: String in CROSSING_NAMES:
		_crossings.add_item(text)
	_crossings.size_flags_horizontal = SIZE_EXPAND_FILL
	_crossings.tooltip_text = "What happens where the road crosses itself.\nOne goes over: one road climbs a layer up and passes over the other.\nJump over: the road that comes first jumps the other, which dips under it.\nFlat crossing: both stay on the ground. Leaving by the other road is going the wrong way.\nWhere a jump or a flat crossing doesn't fit, one road goes over."
	_crossings.item_selected.connect(_on_crossings_picked)
	row.add_child(_crossings)

	box.add_child(HSeparator.new())
	box.add_child(_text("Drag these onto the road"))
	row = _row(box)
	for kind in TEMPLATES:
		var tile := PieceTile.new(kind, TEMPLATES[kind])
		tile.pressed.connect(_add_segment.bind(kind))
		if kind in ["Hill", "Small jump", "Upside down"]:
			row = _row(box)
		row.add_child(tile)
	row = _row(box)
	_button(row, "Undo", undo)
	_button(row, "Redo", redo)
	_button(row, "Copy", _copy)
	_button(row, "Delete", _delete)
	_button(row, "See all", view.frame_view)
	row = _row(box)
	_point_button = _button(row, "Delete point", _delete_point)
	_point_button.tooltip_text = "Double-click the road to add a point. Click a point to pick it, then press Delete or this."
	_whole_road.text = "Pull whole road"
	_whole_road.tooltip_text = "Off: dragging a point bends only the road right next to it.\nOn: the whole lap gives way a little to follow it."
	row.add_child(_whole_road)
	_select_button = _button(row, "Pick several", func() -> void: _set_selecting(_select_button.button_pressed))
	_select_button.toggle_mode = true
	_select_button.tooltip_text = "Tick pieces on the map, or drag a box round them, and change them together."
	_build_tools()
	box.add_child(_tools_box)

	box.add_child(HSeparator.new())
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", PieceTile.GOLD)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)
	box.add_child(_split_info)
	_split_row = _row(box)
	_add_path_button = _button(_split_row, "Add a path", _add_path)
	_drop_path_button = _button(_split_row, "Remove path", _drop_path)
	_whole_button = _button(_split_row, "Whole split", func() -> void: _select(inside))
	_same_row = _row(box)
	_same_row.add_child(_text("Every path"))
	_same.min_value = 200
	_same.max_value = 6000
	_same.step = 10
	_same.suffix = "m"
	_same.size_flags_horizontal = SIZE_EXPAND_FILL
	_same.tooltip_text = "Makes every path of this split this long, or as close as it gets."
	_same_row.add_child(_same)
	_button(_same_row, "Same length", _same_length)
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
	row = _row(box)
	row.add_child(_text("Layer"))
	_layer.max_value = TrackLayers.HIGHEST
	_layer.size_flags_horizontal = SIZE_EXPAND_FILL
	_layer.tooltip_text = "The layer this piece is on. 0 is the ground, and every layer is %d m up.\nThe road before and after climbs to it. With \"Pick several\" on, this sets every ticked piece." % roundi(TrackLayers.HEIGHT)
	_layer.value_changed.connect(func(value: float) -> void: _set_layers(int(value)))
	row.add_child(_layer)
	_layer_auto.text = "Automatic"
	_layer_auto.tooltip_text = "On: the editor picks the layer, so that roads that cross stay apart.\nOff: the piece stays on the layer you picked."
	_layer_auto.toggled.connect(func(on: bool) -> void: _set_layers(-1 if on else int(_layer.value)))
	row.add_child(_layer_auto)
	_roll_button = _button(box, "Roll the other way", func() -> void: _on_number_changed(-_piece().get("rolls", 1) * 360.0, "rolls"))
	row = _row(box)
	for entry: Array in [[_true_lean, "true_lean", "Leans by itself", "The road leans over just as far as its bends push, so that any ship gets round without steering.\nFor road high up: the lower edge can go down by half the road's width."],
			[_still, "still", "Rolls on the spot", "It rolls over round its own middle, and doesn't wind up or down.\nA quarter roll before a turn makes the road a wall that goes round."]]:
		var tick: CheckBox = entry[0]
		tick.text = entry[2]
		tick.tooltip_text = entry[3]
		tick.toggled.connect(func(on: bool) -> void: _set_value(entry[1], on, false))
		row.add_child(tick)
	row = _row(box)
	for entry: Array in ROADS:
		_made_of.add_item(entry[0])
	_made_of.tooltip_text = "Tunnel: a roof over the road.\nPipe: ships can ride its walls all the way round. It wants a long piece, or several in a row.\nOpen ground: the road and its walls fade out into the ground of the scenery.\nUnder the ground: a big tunnel with earth over it. Let the road go down before it and up again after it."
	_made_of.item_selected.connect(_on_road_picked)
	row.add_child(_made_of)
	var recharge_label := _text("Energy strip")
	recharge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	recharge_label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(recharge_label)
	for option in ["None", "Left", "Right"]:
		_recharge.add_item(option)
	_recharge.item_selected.connect(func(i): _set_value("recharge", RECHARGE[i], ""))
	row.add_child(_recharge)
	row = _row(box)
	var zone_label := _text("Weather here")
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zone_label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(zone_label)
	_zone.add_item("None")
	for id: String in Weather.ZONES.keys() + Weather.KINDS.keys():
		if Weather.is_zone(id):
			_zone_ids.append(id)
			_zone.add_item(Weather.kind_of(id).name)
	_zone.tooltip_text = "Weather that hangs over this piece only, whatever the weather of the lap.\nIt never reaches under a tunnel's roof. Ember rain costs every ship in it energy."
	_zone.item_selected.connect(func(i): _set_value("weather", _zone_ids[i], ""))
	row.add_child(_zone)
	row = _row(box)
	_bare.text = "No walls"
	_bare.tooltip_text = "Ships that go over the edge fall. Tunnels always have walls."
	_bare.size_flags_horizontal = SIZE_EXPAND_FILL
	_bare.toggled.connect(func(on): _set_value("open", on, false))
	row.add_child(_bare)
	_button(row, "Same for every piece", _walls_everywhere)
	_build_beside(box)
	box.add_child(_text("Theme park"))
	row = _row(box)
	row.add_child(_text("Coaster"))
	for entry: Array in RAILS:
		_rail.add_item(entry[0])
	_rail.size_flags_horizontal = SIZE_EXPAND_FILL
	_rail.tooltip_text = "A roller coaster whose trains keep pace with the race. One piece is enough: its rail then runs along the whole lap,\nand this says where it is beside this piece. Weaves: it goes round the road as it likes.\nIt works in every scenery, but not on a lap with a split, on a ring world or inside a cylinder.\nIt always keeps clear of jumps, and hangs over the road in tunnels."
	_rail.item_selected.connect(func(i: int) -> void: _set_value("rail", RAILS[i][1], ""))
	row.add_child(_rail)
	_button(row, "Same for every piece", _rail_everywhere)
	_wheel.text = "Through a Ferris wheel"
	_wheel.tooltip_text = "A giant Ferris wheel round the middle of this piece. It needs the scenery Theme park and a piece that is about level.\nA haunted house is a big tunnel in the same scenery."
	_wheel.toggled.connect(func(on: bool) -> void: _set_value("wheel", on, false))
	box.add_child(_wheel)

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
	_list.item_selected.connect(func(i: int) -> void: _on_piece_clicked(_list.get_item_metadata(i)))
	_more_box.add_child(_list)
	_button(_more_box, "Delete this track", func() -> void: _ask("Delete \"%s\" for good?" % layout.track_name, _delete_track))
	_show_more(_more)

	var foot: VBoxContainer = $Panel/Frame/Foot
	foot.add_child(HSeparator.new())
	var lane_box := CheckBox.new()
	lane_box.text = "Show where racers can go"
	lane_box.tooltip_text = "Made by itself while you change the track.\nThe colored part is the road racers use: green is flat out, red is a slow corner.\nThe white line is the way they aim for. Each racer strays from it in their own way."
	lane_box.button_pressed = _lane_on
	lane_box.toggled.connect(func(on: bool) -> void:
		_lane_on = on
		_lane.visible = on)
	foot.add_child(lane_box)
	_pretty_box.text = "Race graphics"
	_pretty_box.tooltip_text = "Shows the track the way it looks in a race, with its scenery, light and weather.\nEvery change takes a moment longer, as the scenery is built again."
	_pretty_box.button_pressed = _pretty
	_pretty_box.toggled.connect(func(on: bool) -> void:
		_pretty = on
		if not on:
			_hand_button.button_pressed = false
			_hazards_button.button_pressed = false
		_rebuild())
	foot.add_child(_pretty_box)
	_hand_button.text = "Place scenery"
	_hand_button.toggle_mode = true
	_hand_button.tooltip_text = "Move, turn, resize, add and take away everything that stands beside the road."
	_hand_button.toggled.connect(_set_placing)
	var placing := _row(foot)
	placing.add_child(_hand_button)
	_hazards_button.text = "Place hazards"
	_hazards_button.toggle_mode = true
	_hazards_button.tooltip_text = "Put falling rocks, gusts, cranes and the like on the road. A track has only the hazards you place."
	_hazards_button.toggled.connect(_set_placing_hazards)
	placing.add_child(_hazards_button)
	for button: Button in [_hand_button, _hazards_button]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
	_build_hand_box()
	$Panel/Frame/Scroll.add_sibling(_hazards.box)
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


## What takes the panel's place while scenery is placed by hand.
func _build_hand_box() -> void:
	$Panel/Frame/Scroll.add_sibling(_hand_box)
	_hand_box.size_flags_vertical = SIZE_EXPAND_FILL
	_hand_box.visible = false
	_hand_title.add_theme_font_size_override("font_size", 18)
	_hand_title.add_theme_color_override("font_color", PieceTile.GOLD)
	_hand_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hand_box.add_child(_hand_title)
	for pair: Array in [["Turn left", _hand.turn.bind(SceneryHand.TURN), "Turn right", _hand.turn.bind(-SceneryHand.TURN)],
			["Smaller", _hand.grow.bind(1.0 / SceneryHand.GROW), "Bigger", _hand.grow.bind(SceneryHand.GROW)],
			["Lower", _hand.raise.bind(-5.0), "Higher", _hand.raise.bind(5.0)],
			["Copy", _hand.copy, "Delete", _hand.remove]]:
		var row := _row(_hand_box)
		for i: int in [0, 2]:
			var button := _button(row, pair[i], pair[i + 1])
			button.size_flags_horizontal = SIZE_EXPAND_FILL
			_hand_tools.append(button)
	_hand_box.add_child(HSeparator.new())
	_hand_box.add_child(_text("Add something from"))
	for file in Scenery.model_files():
		_hand_from.add_item(_title_of(file))
		_hand_from.set_item_metadata(-1, file)
	_hand_from.item_selected.connect(_list_models)
	_hand_box.add_child(_hand_from)
	_hand_models.size_flags_vertical = SIZE_EXPAND_FILL
	_hand_models.item_selected.connect(func(index: int) -> void: _hand.carry(_hand_models.get_item_metadata(index)))
	_hand_box.add_child(_hand_models)
	_hand_own.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hand_box.add_child(_hand_own)
	var row := _row(_hand_box)
	_button(row, "Undo", _hand.undo)
	_button(row, "Automatic again", func() -> void: _ask("Let the game place the scenery again? What you placed by hand goes.", _place_by_itself))


## What a file of models is called: after its kind of scenery.
static func _title_of(file: String) -> String:
	if file == "roadside":
		return "Beside the road"
	return Scenery.KINDS[file].name if Scenery.KINDS.has(file) else file.capitalize()


func _list_models(index: int) -> void:
	var file: String = _hand_from.get_item_metadata(index)
	_hand_models.clear()
	for name: String in Scenery.names_in(file):
		_hand_models.add_item(name.capitalize())
		_hand_models.set_item_metadata(-1, file + "/" + name)
	_hand_models.sort_items_by_text()


func _set_placing(on: bool) -> void:
	if not _make_room(on, _hand_button, _hazards_button, "Finish the lap first. Then the scenery can go round it."):
		return
	_hand_box.visible = on
	if on:
		_list_models(maxi(_hand_from.selected, 0))
		_hand.begin()
	else:
		_hand.finish()
	_message = ""
	_show_thing()


func _set_placing_hazards(on: bool) -> void:
	if not _make_room(on, _hazards_button, _hand_button, "Finish the lap first. Then hazards can go on it."):
		return
	if on:
		_hazards.begin()
	else:
		_hazards.finish()
	_message = ""
	_show_tip()


## Swaps the panel and the map for what places things by hand, or back. False if that can't be yet.
func _make_room(on: bool, button: Button, other: Button, not_yet: String) -> bool:
	if on and not layout.errors.is_empty():
		button.set_pressed_no_signal(false)
		_message = not_yet
		_show_tip()
		return false
	if on:
		other.button_pressed = false
	if on and not _pretty:
		_pretty_box.button_pressed = true
	if on and track.scenery() == null:
		_dress()
	$Panel/Frame/Scroll.visible = not on
	_simple_button.get_parent().visible = not on
	view.visible = not on
	_highlight.visible = not on
	_lane.visible = _lane_on and not on
	return true


func _show_thing() -> void:
	var one := _hand.thing()
	_hand_title.text = str(one.model).get_slice("/", 1).capitalize() if one else "Click something to pick it"
	for button in _hand_tools:
		button.disabled = one.is_empty()
	if not _hand.is_carrying():
		_hand_models.deselect_all()
	_hand_own.text = "The game places this track's scenery until you change something." if layout.props == null else "This scenery is yours: %d things. In a race it goes along with the longer road. It stays where it is when you change the road, and what ends up in the road is left out." % layout.props.size()
	_show_tip()


func _on_scenery_changed(props: Array) -> void:
	var undone := track.scenery().props_as_text() != props
	layout.props = props
	_touch()
	if undone:
		_rebuild()
		_dress()
	_show_thing()


func _place_by_itself() -> void:
	_hand.pick(-1)
	layout.props = null
	_touch()
	_rebuild()
	_dress()
	_show_thing()


## The buttons that work on several pieces at once. They show while "Pick several"
## is on.
func _build_tools() -> void:
	_tools_box.visible = false
	_picked_label.add_theme_color_override("font_color", PieceTile.GOLD)
	_tools_box.add_child(_picked_label)
	var row := _row(_tools_box)
	_button(row, "Tick all", _tick_all)
	_button(row, "Untick all", _untick_all)
	row = _row(_tools_box)
	row.add_child(_text("Lift by"))
	for entry: Array in [[_lift, -150, 150, 5, 30, "How far up the ticked pieces go. Minus lowers them. The road on both sides climbs to them."],
			[_each, 40, 3000, 10, 200, "How long every ticked piece becomes."]]:
		var spin: SpinBox = entry[0]
		spin.min_value = entry[1]
		spin.max_value = entry[2]
		spin.step = entry[3]
		spin.value = entry[4]
		spin.suffix = "m"
		spin.size_flags_horizontal = SIZE_EXPAND_FILL
		spin.tooltip_text = entry[5]
	row.add_child(_lift)
	_button(row, "Lift", _lift_chosen)
	row = _row(_tools_box)
	row.add_child(_text("Each"))
	row.add_child(_each)
	_button(row, "Same length", _equalize_chosen)
	row = _row(_tools_box)
	_button(row, "Mirror", _mirror_chosen).tooltip_text = "Turns the ticked pieces left to right."
	_button(row, "Copy mirrored", _copy_mirrored).tooltip_text = "Adds a mirror image of the ticked stretch right after it."
	row = _row(_tools_box)
	_button(row, "Snip", _snip_chosen).tooltip_text = "Takes the ticked stretch out and remembers it."
	_button(row, "Copy", _copy_chosen).tooltip_text = "Remembers the ticked stretch."
	_paste_button = _button(row, "Paste", _paste)
	_paste_button.tooltip_text = "Puts the remembered pieces in after the gold piece."
	row = _row(_tools_box)
	_button(row, "Road alongside", _add_alongside).tooltip_text = "Turns the ticked stretch into a split, with a second road running beside it."
	_button(row, "Cut the lap here", _cut_lap).tooltip_text = "Opens the lap after the gold piece, so the road can be pulled about freely. \"Finish the lap\" joins it up again."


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
	_floor.mesh = plane
	_floor.position.y = -14.0
	add_child(_floor)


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
	if _hazards.visible:
		_tip.text = _hazards.tip()
	elif _hand.visible and _hand.is_carrying():
		_tip.text = "Click the ground to put it down. Hold Shift to put down more than one. Escape cancels."
	elif _hand.visible and _hand.in_the_way:
		_tip.text = "This stands in the road, so it won't be there in a race. Move it aside."
	elif _hand.visible:
		_tip.text = "Drag things to move them. Q and E turn, + and - resize, Page Up and Page Down raise, Delete removes.\nDrag empty space to look around. The wheel zooms, the right button moves the map."
	elif view.drawing:
		_tip.text = "Hold the left mouse button and draw your lap in one go. Let go when you're done."
	elif _message:
		_tip.text = _message
	elif _point != TrackView.NO_POINT:
		_tip.text = "The gold road from this point to the next one is its own: what you set on the left is only for that.\nDrag the point to bend just the road next to it, or press Delete to take it out."
	elif _selecting:
		_tip.text = "Click pieces to tick them, or drag a box round them. Then use the buttons on the left.\nThe right button moves the map, the wheel zooms."
	elif _loose and _ending.is_empty():
		_tip.text = _no_way_back()
	elif _loose:
		_tip.text = "Click a piece to add it to the end, or grab the yellow arrow and pull the road along.\nThe blue road is how the game would finish the lap."
	elif _undo.is_empty():
		_tip.text = "Drag a piece from the left onto the road, or grab a white dot and pull.\nDrag empty space to look around. The wheel zooms, the right button moves the map."
	elif seg.has("paths"):
		_tip.text = "A split. Click one of its paths to change just that one."
	elif seg.get("type", "") == "loop":
		_tip.text = "Drag the blue arrows to size the loop. Twist the orange dial to move its exit."
	elif seg.get("type", "") == "corkscrew":
		_tip.text = "Twist the orange dial for how far the road rolls. Drag the blue arrows to make it longer or shorter."
	elif seg.get("type", "") == "flip":
		_tip.text = "The road rolls %s, and rolls back. Drag the blue arrows to make it longer or shorter." % ("onto its side and runs on as a wall" if seg.get("wall", false) else "over, runs on upside down")
	elif seg.get("type", "") == "drop":
		_tip.text = "Drag the blue arrows for how far it falls. The rest of the lap climbs back up by itself."
	elif seg.get("type", "") == "stairs":
		_tip.text = "Ships fall from step to step. Drag the blue arrows for how far down they go, or set the steps under \"Advanced\"."
	elif seg.get("pipe", false):
		_tip.text = "Ships can ride all the way round a pipe. Its ends open up into road, so give it some length."
	elif seg.get("big", false):
		_tip.text = "A tunnel as large as a ship's hull. What it is made of goes by the scenery: a hull, a hollow trunk, rock or steel.\nTurn on \"Race graphics\" to see it. Where another road is close by, it is a usual tunnel."
	elif seg.get("ground", false):
		_tip.text = "The road fades out into the ground of the scenery here. Turn on \"Race graphics\" to see it."
	elif seg.get("type", "") == "jump":
		_tip.text = "Jumps keep their shape. Under \"Advanced\" you can change how steep they are.\nIt takes %d km/h to get across this one." % roundi(_road().jump_speed(_road().seg_start[selected] + 1.0) * _shown())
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
	layout = TrackLayout.load_file(path, true)
	_stretch_jumps()
	_fresh = false
	_after_load()
	# The files can be picked from while a new lap is being drawn, too.
	_stop_drawing()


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
		layout.segments = shaper.segments if layout.loose else _settle(shaper.segments)
		layout.rebuild()


## A plain lap, for when there is nothing else to show.
func _new_track() -> void:
	_save_changes()
	layout = TrackLayout.new()
	layout.track_name = "New track"
	layout.segments = [
		{"type": "straight", "length": 250.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 12.0},
		{"type": "straight", "length": 400.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 12.0},
		{"type": "straight", "length": 400.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 12.0},
		{"type": "straight", "length": 400.0},
		{"type": "turn", "length": 360.0, "turn": 90.0, "bank": 12.0},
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
	_ticked.clear()
	_point = TrackView.NO_POINT
	_last = draft_path
	_name.text = layout.track_name
	_weather.select(maxi(Weather.KINDS.keys().find(layout.weather), 0))
	_crossings.select(maxi(TrackLayout.CROSSINGS.find(layout.crossings), 0))
	for lap: int in _later:
		_later[lap].select(Weather.KINDS.keys().find(layout.weather_on_lap.get(lap, "")) + 1)
	_show_scenery()
	if layout.hazards == null and layout.difficulty <= 0.0:
		layout.hazards = []
	_hazards.know(layout)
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
	elif what == NOTIFICATION_PREDELETE:
		_stand_in.free()


## Saves the draft. A new draft gets a file named after the track.
func save() -> bool:
	# Whoever saves a track wants to keep it. _make() sets this again after its own save.
	_fresh = false
	if draft_path == "":
		var stem := layout.track_name.to_lower().strip_edges().replace(" ", "_").validate_filename()
		if stem == "":
			stem = "track"
		draft_path = DRAFT_DIR.path_join(stem + ".json")
		var number := 2
		# A track in the game may have lost its draft. It mustn't be taken for this one's copy.
		while FileAccess.file_exists(draft_path) or _is_in_game():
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


func _is_in_game() -> bool:
	return draft_path != "" and FileAccess.file_exists(DataPack.on_disk(_game_path()))


func _on_export_pressed() -> void:
	if not save():
		return
	if _is_in_game():
		_ask("Replace the version of this track that's in the game?", export_to_game)
	else:
		export_to_game()


func export_to_game() -> void:
	var error := layout.save_file(_game_path())
	# It may have another name or planet than the version before.
	MapList.forget(draft_path.get_file().get_basename())
	_update_status()
	if error != OK:
		_status.text = "Could not export: " + error_string(error)


func _on_unexport_pressed() -> void:
	_ask("Take this track out of the game? The draft stays.", remove_from_game)


func remove_from_game() -> void:
	DirAccess.remove_absolute(DataPack.on_disk(_game_path()))
	MapList.forget(draft_path.get_file().get_basename())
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
		pieces = _settle(pieces)
		# A new piece mustn't leave a sound track running into itself.
		if has_to_fit and _crossing(layout.segments).is_empty() and not _crossing(pieces).is_empty():
			pieces = []
	if pieces.is_empty():
		_message = NO_ROOM
		_rebuild()
	else:
		_put_in(pieces, Vector3i(inside, way, now_selected))


## Takes over new pieces for the whole track.
func _put_in(pieces: Array, now_selected: Vector3i) -> void:
	if layout.drum_later and _has_splits(pieces):
		_say("Splits don't work on a ring world.")
		return
	var count := _road().segments.size()
	var same_road := now_selected.x == inside and now_selected.y == way
	_remember(layout.segments)
	layout.segments = pieces
	_take_up(now_selected)
	var now: int = _list_in(pieces).size()
	selected = clampi(selected, 0, now - 1)
	if not same_road or now != count:
		# The ticks go by place in the row, and the row isn't what it was.
		_ticked.clear()
	# A picked point goes by its place too. Whoever made one picks it afterwards.
	_point = TrackView.NO_POINT
	_message = ""
	_note = ""
	if _let_go.get("count", 0) > 0 and is_same(_let_go.pieces, pieces):
		# The road next to a piece got too short to climb to the layer picked for it.
		if _let_go.count == 1:
			_note = "A layer picked by hand can't be reached any more, as the road next to that piece is too short to climb there.\nThat piece is on \"Automatic\" again."
		else:
			_note = "%d layers picked by hand can't be reached any more, as the road next to those pieces is too short to climb there.\nThey are on \"Automatic\" again." % _let_go.count
		_message = _note
	_let_go = {}
	_touch()
	_rebuild()


func _take_up(piece: Vector3i) -> void:
	inside = piece.x
	way = piece.y
	selected = piece.z


## Remembers the track as it is, so the next change can be undone.
func _remember(pieces: Array, was := Vector3i(inside, way, selected)) -> void:
	_undo.append([pieces.duplicate(true), was, layout.crossings, layout.hazards])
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
	# Where the track is isn't part of a step, so this could bring a split onto a ring.
	if layout.drum_later and _has_splits(from[-1][0]):
		_say("Splits don't work on a ring world. Set \"Where\" to \"On a planet\" first.")
		return
	to.append([layout.segments.duplicate(true), Vector3i(inside, way, selected), layout.crossings])
	_ticked.clear()
	_point = TrackView.NO_POINT
	var step: Array = from.pop_back()
	to[-1].append(layout.hazards)
	layout.segments = step[0]
	layout.crossings = step[2]
	layout.hazards = step[3]
	_hazards.know(layout)
	_crossings.select(TrackLayout.CROSSINGS.find(layout.crossings))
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
	if layout.props != null:
		_message = "What you placed yourself stays. \"Automatic again\" under \"Place scenery\" swaps it for things of this style."
		_show_tip()
	if _pretty:
		_rebuild()


## On flat ground, or on the inside of a ring world. See TrackLayout.drum.
func _on_place_picked(index: int) -> void:
	if index == 1 and _has_splits(layout.segments):
		_place.select(0)
		_say("Splits don't work on a ring world. Take them off first.")
		return
	layout.drum_later = RING.duplicate() if index == 1 else {}
	if index == 1:
		layout.no_hazards = true
	_touch()
	_show_scenery()
	_show_segment()
	_say("This track is on a ring world now. Press \"DRIVE IT\" to see it." if index == 1 else "This track is on a planet again.")


static func _has_splits(pieces: Array) -> bool:
	return pieces.any(func(seg: Dictionary) -> bool: return seg.has("paths"))


func _show_scenery() -> void:
	var on_ring := not layout.drum_later.is_empty()
	_place.select(int(on_ring))
	# The ring has its own land and weather.
	_scenery.disabled = on_ring
	_weather.disabled = on_ring
	for lap: int in _later:
		_later[lap].disabled = on_ring
	_no_hazards.disabled = on_ring
	_hand_button.disabled = on_ring
	_hazards_button.disabled = on_ring
	_scenery.text = " + ".join(layout.scenery.map(func(id): return Scenery.KINDS[id].name))
	for i in Scenery.KINDS.size():
		_scenery.get_popup().set_item_checked(i, Scenery.KINDS.keys()[i] in layout.scenery)


func _on_weather_picked(index: int) -> void:
	layout.weather = Weather.KINDS.keys()[index]
	_touch()
	if _pretty:
		_rebuild()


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
		# Never flat: one more step the same way rolls it to the other side.
		value = -signf(_piece().get("rolls", 1))
	_do(func(shaper: TrackShaper) -> bool:
		var seg: Dictionary = shaper.segments[index]
		if key == "rolls":
			_roll_to(seg, value)
		elif key not in ["length", "turn"]:
			_put(seg, key, value)
		if key in ["launch", "land"]:
			seg["length"] = roundf(TrackLayout.jump_shape(seg).length)
		if seg.type == "drop" and key in ["fall", "steep"]:
			if absf(value) < 20.0 and key == "fall":
				seg["fall"] = 20.0 if value >= 0.0 else -20.0
			seg["length"] = roundf(TrackLayout.drop_shape(seg).length)
		if key == "turn" and value == 0.0:
			seg.erase("bank")
		elif key == "turn" and seg.has("bank") and not seg.get("turn", 0.0):
			# A straight's lean stays on the side it is on.
			seg["bank"] *= signf(value)
		if seg.type == "corkscrew":
			var least := _least_roll(seg)
			return shaper.reshape(index, maxf(value if key == "length" else float(seg.length), least), 0.0)
		if seg.type in ["flip", "stairs"]:
			var least: float = TrackLayout.LEAST_FLIP if seg.type == "flip" else 130.0 * seg.get("steps", 4)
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


func _on_road_picked(index: int) -> void:
	if _loading:
		return
	_remember(layout.segments)
	for key: String in ["tunnel", "big", "under", "pipe", "glass", "ground", "glass_in", "glass_out"]:
		_piece().erase(key)
	for key: String in ROADS[index][1]:
		_piece()[key] = true
	_changed()


## What makes a race track of a road, see Venue: people, a wall and a strip of ground.
func _build_beside(box: Control) -> void:
	box.add_child(_text("Beside the road"))
	var row := _row(box)
	for entry: Array in [["People", "crowd", "Rows of people all along this piece, above a wall.\nWhere another road is too close or a corner too sharp, they are left out."],
			["Wall", "barrier", "A solid wall along this piece. People always have one under them."],
			["Strip", "strip", "Ground between the road and the wall. The road has no wall of its own there:\nships can go out onto it, and it slows them down. Without a wall round it they can fall off."]]:
		if entry[1] == "strip":
			row = _row(box)
		row.add_child(_text(entry[0]))
		var pick := OptionButton.new()
		for side: String in ["None", "Left", "Right", "Both sides"]:
			pick.add_item(side)
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		pick.clip_text = true
		pick.tooltip_text = entry[2] + "\nWith \"Pick several\" on, this sets every ticked piece."
		pick.item_selected.connect(func(i: int) -> void: _set_beside(entry[1], Venue.SIDES[i]))
		row.add_child(pick)
		_beside[entry[1]] = pick
	_strip_of.add_item("Automatic")
	for id: String in Venue.GROUNDS:
		_strip_of.add_item(Venue.GROUNDS[id][0])
	_strip_of.size_flags_horizontal = SIZE_EXPAND_FILL
	_strip_of.clip_text = true
	_strip_of.tooltip_text = "What the strip is made of. Automatic goes by the scenery."
	_strip_of.item_selected.connect(func(i: int) -> void: _set_beside("strip_of", "" if i == 0 else Venue.GROUNDS.keys()[i - 1]))
	row.add_child(_strip_of)
	row = _row(box)
	_no_hazards.text = "No hazards"
	_no_hazards.tooltip_text = "On: this track never has any hazards, for everybody who races on it, not even those you placed."
	_no_hazards.size_flags_horizontal = SIZE_EXPAND_FILL
	_no_hazards.toggled.connect(func(on: bool) -> void:
		if not _loading and layout.no_hazards != on:
			layout.no_hazards = on
			_touch())
	row.add_child(_no_hazards)
	_button(row, "Same for every piece", _beside_everywhere)


func _set_beside(key: String, value: String) -> void:
	if _loading:
		return
	_remember(layout.segments)
	for i: int in _chosen():
		var piece: Dictionary = _road().segments[i]
		if value == "" or piece.has("paths"):
			piece.erase(key)
		else:
			piece[key] = value
	_changed()


## Gives every piece of the lap what this one has beside it.
func _beside_everywhere() -> void:
	_remember(layout.segments)
	var like := _piece()
	for seg: Dictionary in layout.segments:
		if seg.has("paths"):
			continue
		for key: String in Venue.SETTINGS + ["strip_of"]:
			if like.has(key):
				seg[key] = like[key]
			else:
				seg.erase(key)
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


func _rail_everywhere() -> void:
	_remember(layout.segments)
	for seg: Dictionary in layout.segments:
		if _rail.selected > 0:
			seg["rail"] = RAILS[_rail.selected][1]
		else:
			seg.erase("rail")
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
	if at.x != inside or at.y != way:
		# Ticks and points belong to the road being worked on.
		_ticked.clear()
		_point = TrackView.NO_POINT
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
	# A lap that is still open is left as it is: settling it could join it up.
	_put_in(pieces if _loose else _settle(pieces), Vector3i(index, split.paths.size() - 1, 0))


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
	if _message != NO_ROOM and not _ticked.is_empty():
		# The ticks go by place in the row, and other pieces are in those places now.
		_ticked.clear()
		_ticks_changed()


## Works out a way to finish a lap that isn't joined yet, and shows it.
func _find_ending() -> void:
	_ending = []
	_finish = null
	if _loose:
		_finish = Finish.new(layout.segments, layout.crossings)
		_ending = _finish.next()
	_show_ending()


func _show_ending() -> void:
	_end_view.mesh = null
	view.ending = null
	if not _ending.is_empty():
		view.ending = TrackLayout.new()
		view.ending.segments = _ending
		view.ending.rebuild()
		_end_view.mesh = _ribbon(view.ending, Vector3i(-2, 0, 0), Color(), Color(0.25, 0.6, 1), 0.5, _finish.begins())


## Shows another way to finish the lap. After the last one it starts over.
func _show_other_way() -> void:
	var other := _finish.next()
	if not other.is_empty():
		_ending = other
		_show_ending()
	elif _finish.more():
		# None came up in time. What is on show stays, and the next press looks on.
		if not _ending.is_empty():
			_message = "No other way has come up yet. Press \"Another way\" again to look further."
	elif not _ending.is_empty():
		_find_ending()
	_update_status()
	view.keep_in_view()


## Why there is no blue road back to the start.
func _no_way_back() -> String:
	if _finish and not _finish.blocked.is_empty():
		return "The lap can't be finished yet: %s and %s run into each other, and neither can get over the other.\nPull them apart, or make the pieces next to them longer so they can climb." % [_number_of(_finish.blocked[0]), _number_of(_finish.blocked[1])]
	if _finish and _finish.more():
		return "No way back to the start has come up yet. \"Look further\" keeps looking, and so does turning the road toward the start."
	return "There's no way back to the start from here. Take a piece off, or turn the road."


## What to call a piece in a message: by its number in the list.
func _number_of(piece: Vector3i) -> String:
	return "piece %d" % (piece.z + 1) if piece.x < 0 else "the split at %d" % (piece.x + 1)


## Takes the way back to the start that is on show.
func _finish_lap() -> void:
	if _ending.is_empty():
		return
	var rolls := _finish.rolls_back()
	_put_in(_ending, Vector3i(-1, 0, mini(layout.segments.size(), _ending.size() - 1)))
	_message = "That's a lap! The road was tilted, so it rolls back upright. Change anything you like, or press DRIVE IT." if rolls else "That's a lap! Change anything you like, or press DRIVE IT."
	_show_tip()


## Finishes a lap that isn't joined yet, rolls it back upright, or keeps roads apart where they cross.
func _fix() -> void:
	if _loose:
		_finish_lap()
		return
	var upright := TrackUpright.mended(layout.segments, true)
	if upright.longer:
		var shaper := TrackShaper.new(upright.pieces)
		if not shaper.join():
			_say("There is no room to roll the road back upright. Make a straight longer first.")
			return
		upright.pieces = shaper.segments
	var pieces := _settle(upright.pieces)
	var solved := _crossing(pieces).is_empty()
	_put_in(pieces, Vector3i(-1, 0, mini(selected, pieces.size() - 1)))
	if not solved:
		_message = "One road can't get over the other here. Pull the two apart, or make the pieces next to them longer so they can climb."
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
		_pick(Vector3i(piece.x, piece.y, mini(piece.z, layout.road(piece.x, piece.y).segments.size() - 1)))
	_was_selected = Vector3i(inside, way, selected)
	_kind = kind
	_index = piece.z
	_held_joint = _index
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
		# A point moves by itself: only the road right next to it bends. Next to a
		# loop, a jump or a split that can't be, and then the whole road follows.
		var joint := [-1]
		if _kind == "joint" and not _whole_road.button_pressed and not (_loose and inside < 0):
			pieces = _with_change(_before, Vector2i(inside, way), func(shaper: TrackShaper) -> bool:
				joint[0] = shaper.nudge(_index, to)
				return joint[0] >= 0, false)
		if pieces.is_empty():
			joint[0] = -1
			var pull := func(shaper: TrackShaper) -> bool: return shaper.pull(joints, to)
			pieces = _with_change(_before, Vector2i(inside, way), pull, false)
			if pieces.is_empty():
				# From where the drag has got to it may still be within reach. A point
				# that moved by itself is at another place in that row.
				var held := [_held_joint] if _kind == "joint" else joints
				pieces = _with_change(_good, Vector2i(inside, way), func(shaper: TrackShaper) -> bool: return shaper.pull(held, to), false)
				if _held_joint != _index:
					joint[0] = _held_joint
		if not pieces.is_empty():
			# Pulling a point by itself cuts the straights next to it, so the piece
			# that was selected is somewhere else in the row now.
			selected = joint[0] - 1 if joint[0] >= 0 else _was_selected.z
			if _kind == "joint":
				_held_joint = joint[0] if joint[0] >= 0 else _index
				_point = Vector3i(inside, way, _held_joint)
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
		_lane.show_for(layout)
		view.road = _road()
		view.selected = selected
		view.point = _point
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
			var most := minf(120.0, float(seg.length) / 6.0 / TrackLayout.humps_of(seg))
			_put(seg, "hill", roundf(clampf(seg.get("hill", 0.0) + by.y, -most, most)))
			if seg.type in ["straight", "hill"]:
				seg["type"] = "hill" if seg.has("hill") else "straight"
			view.note = "Hill %d m" % roundi(seg.get("hill", 0.0))
		"size" when seg.type in ["drop", "stairs"]:
			var fall := roundf(clampf(seg.get("fall", 40.0) - by.y, -400.0, 400.0))
			seg["fall"] = fall if absf(fall) >= 20.0 else 20.0 if fall >= 0.0 else -20.0
			if seg.type == "drop":
				seg["length"] = roundf(TrackLayout.drop_shape(seg).length)
			view.note = "%s %d m" % ["Down" if seg.fall > 0.0 else "Up", absi(roundi(seg.fall))]
		"size" when seg.type == "flip":
			seg["length"] = roundf(clampf(seg.length + by.y * 3.5, TrackLayout.LEAST_FLIP, 3000.0))
			view.note = "%d m of road" % roundi(seg.length)
		"size":
			var corkscrew: bool = seg.type == "corkscrew"
			var least: float = _least_roll(seg) if corkscrew else LOOP_LENGTHS[0]
			seg["length"] = roundf(clampf(seg.length + by.y * 3.5, least, CORKSCREW_LENGTHS[1] if corkscrew else LOOP_LENGTHS[1]))
			view.note = "%s %d m of road" % [_name_of(seg), roundi(seg.length)]
		"twist":
			if seg.type == "loop":
				_put(seg, "drift", roundf(clampf(seg.get("drift", 0.0) + by.x, -150.0, 150.0)))
				view.note = "Exit %d m %s" % [absi(roundi(seg.get("drift", 0.0))), "right" if seg.get("drift", 0.0) >= 0.0 else "left"]
			elif seg.type == "corkscrew":
				_roll_to(seg, clampf(snappedf(seg.rolls * 360.0 + by.x, 5.0), -1080.0, 1080.0))
				view.note = _roll_text(seg)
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
	_raise_between(pieces, _index - 1, _index, by)


## Lifts everything between two pieces: the first one climbs and the second comes
## back down. Gives back how far it went, or NAN if there is no road for that.
func _raise_between(pieces: Array, up: int, down: int, by: float) -> float:
	while up > 0 and TrackLayout.keeps_shape(pieces[up]):
		up -= 1
	while down < pieces.size() - 1 and TrackLayout.keeps_shape(pieces[down]):
		down += 1
	if inside >= 0 and (up < 1 or down > pieces.size() - 2):
		view.note = "There's no level road next to this to lift"
		return NAN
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
	return by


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
		_remember(_before, _was_selected)
		if _list_in(_good).size() != _list_in(_before).size():
			# The ticks go by place in the row, and the row isn't what it was.
			_ticked.clear()
		if layout.errors.is_empty():
			layout.segments = _settle(_good)
		_touch()
	if _kind == "joint" and _held_joint < _list_in(layout.segments).size():
		# As after a click on it.
		selected = _held_joint
		_point = Vector3i(inside, way, _held_joint)
	_rebuild()
	if _loose:
		view.keep_in_view()


## A plain ribbon that stands in for the track while it is being pulled, as the
## real one takes too long to build for every movement of the mouse.
func _draw_preview() -> void:
	track.visible = false
	_highlight.visible = false
	_preview.mesh = _ribbon(layout, Vector3i(inside, way, selected), Color(1, 0.8, 0.1), Color(0.05, 0.06, 0.1) if _lane.visible else Color(0.55, 0.6, 0.8), 1.0)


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
		# Held down, it would go back and forth between the race and the editor.
		if not event.is_echo():
			_test_drive()
		return
	if event.keycode == KEY_ESCAPE and view.drawing:
		_show_start()
	if get_viewport().gui_get_focus_owner() is LineEdit or _start.visible or view.drawing:
		return
	var control: bool = event.ctrl_pressed
	if _hand.visible or _hazards.visible:
		if _hand.press(event) if _hand.visible else _hazards.press(event):
			get_viewport().set_input_as_handled()
		elif control and event.keycode == KEY_S:
			save()
		return
	if control and event.keycode == KEY_Z and not event.shift_pressed:
		undo()
	elif control and (event.keycode == KEY_Y or event.keycode == KEY_Z):
		redo()
	elif control and event.keycode == KEY_S:
		save()
	elif event.keycode == KEY_DELETE and not event.is_echo():
		if _point != TrackView.NO_POINT:
			_delete_point()
		else:
			_delete()


## Selects a piece of the lap itself.
func _select(index: int) -> void:
	_pick(Vector3i(-1, 0, index))


func _pick(piece: Vector3i) -> void:
	if piece.x != inside or piece.y != way:
		# Ticks and points belong to the road being worked on.
		_ticked.clear()
		_point = TrackView.NO_POINT
	_take_up(piece)
	_message = ""
	_note = ""
	view.road = _road()
	view.selected = selected
	view.queue_redraw()
	_show_in_list()
	_show_segment()
	_draw_highlight()
	_show_picked()
	_show_tip()


func _show_in_list() -> void:
	for i in _list.item_count:
		if _list.get_item_metadata(i) == Vector3i(inside, way, selected):
			_list.select(i)
	_list.ensure_current_is_visible()


# --- Points, and several pieces at once ---

func _say(text: String) -> void:
	_message = text + "\n" + _note if text and _note else text + _note
	_note = ""
	_show_tip()


## Keeps a lap from running into itself, the way this track is set to do it.
func _settle(pieces: Array) -> Array:
	var made := TrackLayers.tried(pieces, layout.crossings)
	_let_go = {"pieces": made.pieces, "count": made.let_go}
	return made.pieces


## The two pieces of a lap that run into each other, or [].
func _crossing(pieces: Array) -> Array:
	return TrackLayers.crossing(pieces, layout.crossings)


## Roads that cross are kept apart another way from now on.
func _on_crossings_picked(index: int) -> void:
	var how: String = TrackLayout.CROSSINGS[index]
	if how == layout.crossings:
		return
	_remember(layout.segments)
	layout.crossings = how
	if not _loose:
		layout.segments = _settle(layout.segments)
	_message = ""
	_touch()
	_rebuild()
	var hops := TrackLayers.count(layout.segments, "hop")
	var raised := TrackLayers.count(layout.segments, "climb") > 0
	if how == "jump" and hops > 0:
		_say("%s now. The road that comes first jumps, and the other dips under it.%s" % ["1 crossing is a jump" if hops == 1 else "%d crossings are jumps" % hops, "\nWhere a jump didn't fit, one road goes over." if raised else ""])
	elif how == "jump" and raised:
		_say("No crossing here has room for a jump, so one road still goes over.\nA jump needs a plain straight of about 300 m that crosses the other road squarely.")
	elif how == "flat" and not layout.flats.is_empty():
		_say("%s now. Leaving one by the other road is going the wrong way.%s" % ["1 crossing is flat" if layout.flats.size() == 1 else "%d crossings are flat" % layout.flats.size(), "\nWhere that didn't fit, one road goes over." if raised else ""])
	elif how == "flat" and raised:
		_say("No crossing here can be flat, so one road still goes over.\nA flat crossing needs two straight, level roads with walls that cross squarely.")
	elif how == "stack" and raised:
		_say("Where roads cross, one goes over the other on a layer of its own.")


## Puts the ticked pieces, or the gold one, on a level picked by hand. Below 0
## hands them back to the editor to work out.
func _set_layers(level: int) -> void:
	if _loading:
		return
	if _loose:
		_say("Finish the lap first. Layers are worked out once the road is joined up.")
		_show_segment()
		return
	var count := _road().segments.size()
	var path := inside >= 0
	# The ends of a path stay level with the road they leave, and the start line
	# and the grid stay on the ground.
	var chosen := _chosen().filter(func(i: int) -> bool: return i > 0 and i < count - 1)
	if chosen.is_empty():
		if not path:
			_say("The start line and the grid stay on the ground, so the first and the last piece of the lap have no layer to pick.")
		_show_segment()
		return
	# The piece next to an end has no road to climb on, as the end stays where it is.
	if level > 0 and chosen.any(func(i: int) -> bool: return i in [1, count - 2]):
		_say("%s, and the road needs a piece to climb on.\nSo the piece next to them can't lie on a layer of its own. %s" % [
				"The first and the last piece of a path stay level with the road they leave" if path else "The start line and the grid stay on the ground",
				"Leave it unticked." if chosen.size() > 1 else "Pick one further along."])
		_show_segment()
		return
	_do(func(shaper: TrackShaper) -> bool:
		for i: int in chosen:
			var seg: Dictionary = shaper.segments[i]
			if level < 0:
				seg.erase("layer_set")
				seg.erase("layer")
			else:
				seg["layer"] = level
				seg["layer_set"] = true
		return TrackLayers.reachable(shaper.segments, not path, path), selected)
	var which := "That piece is" if chosen.size() == 1 else "Those %d pieces are" % chosen.size()
	# Only a meeting with one of these pieces is theirs to answer for.
	var met := layout.find_overlap(Track.CLEARANCE)
	var hit := met.has(inside) if path else chosen.any(func(i: int) -> bool: return i in met)
	if _message == NO_ROOM:
		_say("The road can't climb that far here. Make the pieces before and after longer, or pick a layer nearer theirs.")
	elif level >= 0 and hit:
		_say("%s on layer %d now, but another road runs into it there and can't get out of the way.\nGive that one a layer by hand too, or tick \"Automatic\" here again." % [which, level])
	elif level < 0:
		_say("%s on automatic again: the editor picks the layer." % which)
	else:
		_say("%s on layer %d now%s. The road on both sides climbs to it." % [which, level, ", the ground" if level == 0 else ""])


## A piece was clicked, on the map or in the list. While several are being
## picked, that ticks it or unticks it.
func _on_piece_clicked(piece: Vector3i) -> void:
	_point = TrackView.NO_POINT
	_pick(piece)
	_reveal_rows()
	if _selecting and not view.grabbing:
		if piece.z in _ticked:
			_ticked.erase(piece.z)
		else:
			_ticked.append(piece.z)
		_ticks_changed()


## In the simple view a piece's own rows are at the foot of the panel, below what
## fits. Picking a piece on the map brings them up.
func _reveal_rows() -> void:
	if _more or not is_node_ready():
		return
	await get_tree().process_frame
	var scroll: ScrollContainer = $Panel/Frame/Scroll
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _on_boxed(pieces: Array) -> void:
	for i: int in pieces:
		if i not in _ticked:
			_ticked.append(i)
	_ticks_changed()


func _tick_all() -> void:
	_ticked = range(_road().segments.size())
	_ticks_changed()


func _untick_all() -> void:
	_ticked.clear()
	_ticks_changed()


func _ticks_changed() -> void:
	_ticked.sort()
	_mark_list()
	_show_picked()
	_show_layer()


## Fills in the Layer row from the pieces it changes: the ticked ones, or the gold
## one. The first and the last piece of a row have no layer to pick: the ends of a
## path stay level, and the start line and the grid stay on the ground.
func _show_layer() -> void:
	var road := _road()
	if road == null:
		return
	var filling := _loading
	_loading = true
	var list := road.segments
	var mine := _chosen().filter(func(i: int) -> bool: return i > 0 and i < list.size() - 1)
	var by_hand := mine.filter(func(i: int) -> bool: return list[i].get("layer_set", false))
	var shown: Dictionary = {} if mine.is_empty() else list[mine[0] if by_hand.is_empty() else by_hand[0]]
	_layer.value = shown.get("layer", 0)
	# Off as soon as one of them is on a layer by hand, so that a click frees them all.
	_layer_auto.button_pressed = by_hand.is_empty()
	_layer.get_parent().visible = not mine.is_empty()
	_loading = filling


func _set_selecting(on: bool) -> void:
	_selecting = on
	if not on:
		_ticked.clear()
	_message = ""
	_mark_list()
	_show_picked()
	_show_layer()
	_show_tip()


## Shows what is ticked and which point is picked, on the map and in the panel.
func _show_picked() -> void:
	view.selecting = _selecting
	view.ticked = _ticked
	view.point = _point
	view.queue_redraw()
	_point_button.disabled = _point == TrackView.NO_POINT
	_tools_box.visible = _selecting
	if not _selecting:
		return
	var road := _road()
	var chosen := _chosen()
	var total := 0.0
	for i: int in chosen:
		total += road.seg_length[i]
	if _ticked.is_empty():
		_picked_label.text = "Nothing ticked: these work on the gold piece (%d m)" % roundi(total)
	else:
		_picked_label.text = "%d ticked, %d m in all" % [_ticked.size(), roundi(total)]
	_each.set_value_no_signal(roundf(total / chosen.size() / 10.0) * 10.0)
	_paste_button.disabled = _clip.is_empty()
	_paste_button.text = "Paste" if _clip.is_empty() else "Paste (%d)" % _clip.size()


## The pieces the buttons work on: the ticked ones, or the gold one if none are.
func _chosen() -> Array:
	if _ticked.is_empty():
		return [selected]
	var found := _ticked.duplicate()
	found.sort()
	return found


## Those pieces as stretches of road without a gap: each is [first, last].
func _runs() -> Array:
	var runs := []
	for i: int in _chosen():
		if not runs.is_empty() and runs[-1][1] == i - 1:
			runs[-1][1] = i
		else:
			runs.append([i, i])
	return runs


## The one stretch that is ticked, as [first, last], or [] with a word about it
## if the ticks are in more than one place.
func _one_run() -> Array:
	var runs := _runs()
	if runs.size() != 1:
		_say("Tick pieces that are next to each other, in one stretch, for that.")
		return []
	return runs[0]


## A point goes in where the road was double-clicked, to be pulled about on its own.
func _on_point_wanted(piece: Vector3i, along: float) -> void:
	var ticks := _ticked.duplicate() if piece.x == inside and piece.y == way else []
	if _selecting:
		# The first of the two clicks ticked it or unticked it. That is put back.
		if piece.z in ticks:
			ticks.erase(piece.z)
		else:
			ticks.append(piece.z)
	_pick(piece)
	var index := piece.z
	var on_hill: bool = _road().segments[index].get("hill", 0.0) != 0.0
	_do(func(shaper: TrackShaper) -> bool: return shaper.add_point(index, along), index + 1)
	if _message == NO_ROOM:
		_say("A point can't go there. It needs %d m of road on both sides, and loops, jumps and splits keep their shape." % roundi(TrackShaper.MIN_LENGTH))
		return
	if on_hill:
		_message = "The point went on the top of the hill, so that the hill keeps its shape."
	# The pieces after it have moved up one, and both halves are ticked if it was.
	_ticked.clear()
	for i: int in ticks:
		_ticked.append(i if i <= index else i + 1)
		if i == index:
			_ticked.append(index + 1)
	_point = Vector3i(inside, way, index + 1)
	_ticks_changed()
	_show_tip()


## A point was clicked. The arrow at the end of a half-built road isn't one. The road from
## there to the next point is its own: it turns gold, and what is set now is for that.
func _on_point_picked(joint: Vector3i) -> void:
	if _loose and joint.x < 0 and joint.z >= layout.segments.size():
		return
	_pick(Vector3i(joint.x, joint.y, mini(joint.z, layout.road(joint.x, joint.y).segments.size() - 1)))
	_reveal_rows()
	_point = joint
	_show_picked()
	_show_tip()


## Takes the picked point out: the two pieces next to it become one.
func _delete_point() -> void:
	if _point == TrackView.NO_POINT:
		_say("Click a dot on the road first. Double-click the road to add one.")
		return
	var joint := _point.z
	var road := _road()
	var at: float = road.seg_start[joint] if joint < road.segments.size() else road.length
	_point = TrackView.NO_POINT
	_do(func(shaper: TrackShaper) -> bool: return shaper.drop_point(joint), maxi(joint - 1, 0))
	if _message == NO_ROOM:
		_say("That point has to stay: a loop, a jump or a split is right next to it, or the lap won't join up without it.")
		return
	# The piece that is there now, whatever its place in the row has become.
	road = _road()
	_pick(Vector3i(inside, way, road.segment_index(clampf(at - 1.0, 0.0, road.length - 1.0))))


## Lifts the ticked pieces, or lowers them: the road before them climbs and the
## road after them comes back down.
func _lift_chosen() -> void:
	var by := _lift.value
	if by == 0.0:
		return
	var runs := _runs()
	var last := _road().segments.size() - 1
	if inside < 0 and not _loose and runs.any(func(run: Array) -> bool: return run[0] == 0 or run[1] == last):
		_say("Heights are counted from the start line, so the first and the last piece of the lap stay where they are.\nLeave those two unticked.")
		return
	var got := []
	_do(func(shaper: TrackShaper) -> bool:
		var list := shaper.segments
		for run: Array in runs:
			var up: int = run[0] - 1
			var down: int = run[1] + 1
			if up < 0:
				return false
			var lifted := _raise_between(list, up, mini(down, list.size() - 1), by)
			if is_nan(lifted):
				return false
			got.append(lifted)
		return shaper.join(), selected)
	view.note = ""
	if _message == NO_ROOM:
		_say("That can't be lifted. The pieces before and after the ticked ones do the climbing: leave those unticked, and they can't be the ends of a path.")
	elif absf(got.min()) < absf(by) or absf(got.max()) < absf(by):
		_say("That went %+d m. The road next to it is too short to climb more: make those pieces longer first." % roundi(got.min() if by > 0.0 else got.max()))
	else:
		_say("Lifted %+d m. The road on both sides climbs to it." % roundi(by))


## Makes every ticked piece the same length.
func _equalize_chosen() -> void:
	var road := _road()
	var chosen := _chosen().filter(func(i: int) -> bool: return not TrackLayout.keeps_shape(road.segments[i]))
	if chosen.is_empty():
		_say("Loops, jumps and splits keep their own size. Tick plain road or turns.")
		return
	var length := _each.value
	_do(func(shaper: TrackShaper) -> bool: return shaper.equalize(chosen, length), selected)
	if _message == NO_ROOM:
		_say("The lap can't make room for that. Try a length nearer what they are now, or tick fewer pieces.")
	else:
		_say("%s %d m now. The rest of the lap gave way to fit." % ["That piece is" if chosen.size() == 1 else "Those %d pieces are each" % chosen.size(), roundi(length)])


## Turns the ticked pieces left to right.
func _mirror_chosen() -> void:
	var chosen := _chosen()
	var road := _road()
	var net := 0.0
	for i: int in chosen:
		net += road.segments[i].get("turn", 0.0)
	# A lap has to come round. With a corner turned the other way it can't, unless
	# the whole lap is mirrored or its end is free.
	if absf(net) > 30.0 and chosen.size() < road.segments.size() and not (_loose and inside < 0):
		_say("Those pieces turn %d° in all, so the lap can't come round with them mirrored.\nTick a stretch whose turns cancel out, tick everything, or cut the lap open first." % roundi(absf(net)))
		return
	_do(func(shaper: TrackShaper) -> bool: return shaper.flip(chosen), selected)
	if _message == NO_ROOM:
		_say("The lap can't join up with those turned the other way. Mirror fewer pieces, or use \"Copy mirrored\".")
	elif chosen.size() == road.segments.size() or (_loose and inside < 0):
		_say("Mirrored: left is right now.")
	else:
		_say("Mirrored: left is right now. The rest of the lap gave way to fit.")


## Puts a mirror image of the ticked stretch right after it. What turned left
## turns right, so the road ends up on its old heading again.
func _copy_mirrored() -> void:
	var run := _one_run()
	if run.is_empty():
		return
	if inside >= 0 and run[1] == _road().segments.size() - 1:
		_say("The last piece of a path stays its last. Leave it unticked, and the mirrored copy goes in before it.")
		return
	var copies := _road().segments.slice(run[0], run[1] + 1).map(func(seg: Dictionary) -> Dictionary: return TrackShaper.mirrored(seg))
	_paste_at(copies, run[1] + 1)


## Remembers the ticked stretch, to paste somewhere else. False if it couldn't.
func _copy_chosen() -> bool:
	var run := _one_run()
	if run.is_empty():
		return false
	_clip = _road().segments.slice(run[0], run[1] + 1).duplicate(true)
	_say("Copied %s. Click the piece it should go after, then \"Paste\"." % _count(_clip.size()))
	_show_picked()
	return true


## Takes the ticked stretch out of the road and remembers it.
func _snip_chosen() -> void:
	var run := _one_run()
	if run.is_empty():
		return
	var count := _road().segments.size()
	var taken: int = run[1] - run[0] + 1
	if count - taken < 3 or (inside >= 0 and (run[0] == 0 or run[1] == count - 1)) or (_loose and inside < 0 and run[0] == 0):
		_say("That would leave too little road. The start line and the ends of a path have to stay.")
		return
	var kept := _road().segments.slice(run[0], run[1] + 1).duplicate(true)
	_do(func(shaper: TrackShaper) -> bool:
		for i in range(run[1], run[0] - 1, -1):
			if not shaper.remove(i):
				return false
		return true, maxi(run[0] - 1, 0))
	if _message == NO_ROOM:
		_say("The lap can't join up without those pieces. Snip fewer, or cut the lap open first.")
		return
	_clip = kept
	_say("Snipped %s out. Click the piece it should go after, then \"Paste\"." % _count(taken))
	_show_picked()


func _count(pieces: int) -> String:
	return "1 piece" if pieces == 1 else "%d pieces" % pieces


## Puts the remembered pieces in after the gold piece.
func _paste() -> void:
	if not _clip.is_empty():
		_paste_at(_clip.duplicate(true), selected + 1)


func _paste_at(pieces: Array, at: int) -> void:
	if inside >= 0:
		if pieces.any(func(seg: Dictionary) -> bool: return seg.has("paths")):
			_say("A split can't go inside another split.")
			return
		at = mini(at, _road().segments.size() - 1)
	var count := pieces.size()
	_do(func(shaper: TrackShaper) -> bool:
		for i in count:
			if not shaper.insert(at + i, pieces[i]):
				return false
		return true, at, true)
	if _message == NO_ROOM:
		return
	_ticked = range(at, at + count)
	_ticks_changed()
	_say("%s went in%s." % [_count(count), "" if _loose and inside < 0 else ", and the rest of the lap gave way to fit"])
	if _loose:
		view.keep_in_view()


## Opens the lap after the gold piece. The rest of it goes onto the clipboard, and
## the road ends there until the lap is finished again.
func _cut_lap() -> void:
	if inside >= 0:
		_say("Click a piece of the lap itself first. The paths of a split stay joined at both ends.")
	elif _loose:
		_say("The lap is open already. Build on from the yellow arrow, or press \"Finish the lap\".")
	elif selected >= layout.segments.size() - 1:
		_say("Nothing comes after this piece. Pick one further back.")
	else:
		# Levels are worked out afresh when the lap is joined up again.
		_clip = TrackLayers.bare(layout.segments.slice(selected + 1))
		_put_in(TrackLayers.bare(layout.segments.slice(0, selected + 1)), Vector3i(-1, 0, selected))
		_say("The lap is open after this piece. Pull the yellow arrow or add pieces, then \"Finish the lap\".\nWhat came after it is on the clipboard: \"Paste\" puts it back.")
		view.keep_in_view()


## Turns the ticked stretch into a split, with a second road running alongside.
func _add_alongside() -> void:
	if inside >= 0:
		_say("A split can't go inside another split. Click a piece of the lap itself first.")
		return
	if _loose:
		_say("Finish the lap first. A road alongside needs to know where everything else is.")
		return
	var run := _one_run()
	if run.is_empty():
		return
	var stretch := layout.segments.slice(run[0], run[1] + 1)
	if stretch.any(func(seg: Dictionary) -> bool: return seg.has("paths")):
		_say("A split can't go inside another split. Leave the split unticked.")
		return
	if stretch.any(func(seg: Dictionary) -> bool: return seg.get("layer_set", false)):
		_say("A split has one layer for all its roads. Set the ticked pieces' layers back to \"Automatic\" first.")
		return
	if not (TrackShaper.can_fork(stretch[0]) and TrackShaper.can_fork(stretch[-1])):
		_say("The two roads part and meet on road that keeps its height. The first or the last ticked piece climbs,\nor is a loop, a corkscrew or a jump: tick one more piece at that end.")
		return
	# Roads part and meet on level road, so those two pieces lose what tilts them.
	var flattened := TrackShaper.fork_flattens(stretch[0]) or TrackShaper.fork_flattens(stretch[-1])
	var ways := TrackShaper.alongside(stretch)
	var crossed := not _crossing(layout.segments).is_empty()
	for made: Dictionary in ways:
		var shaper := TrackShaper.new(layout.segments.slice(0, run[0]) + [made] + layout.segments.slice(run[1] + 1))
		if not shaper.join():
			continue
		# Levels and what else keeps roads apart are worked out with the new road in.
		var pieces := _settle(shaper.segments)
		var built := TrackLayers.build(pieces, layout.crossings)
		if built.errors.is_empty() and not built.is_blocked(run[0], Track.CLEARANCE) and (crossed or built.find_overlap(Track.CLEARANCE).is_empty()):
			_put_in(pieces, Vector3i(-1, 0, run[0]))
			_say("A second road runs alongside now. Click it to change just that road." + ("\nRoads part and meet on level road, so the first and the last ticked piece lie flat now: no lean, hill or tunnel there." if flattened else ""))
			return
	if ways.is_empty():
		_say("A road alongside needs about %d m, with plain road at both ends. Tick a longer stretch." % roundi(TrackShaper.ALONGSIDE_LEAST))
	else:
		_say("There's no room for a road alongside here: something else is in the way on both sides.")


## Makes every path of the split as long as asked, or as close as it gets.
func _same_length() -> void:
	var split := inside if inside >= 0 else selected
	var from: Dictionary = layout.segments[split]
	if not from.has("paths"):
		return
	var want := _same.value
	var made := TrackShaper.same_length(from, want)
	if made == from:
		_say("These paths can't be made %d m long. Loops and jumps don't stretch, and a path can't be shorter than the way straight across." % roundi(want))
		return
	var pieces := layout.segments.duplicate(true)
	pieces[split] = made
	_put_in(pieces if _loose else _settle(pieces), Vector3i(-1, 0, split))
	var lengths := PackedStringArray()
	var off := 0.0
	for path: Array in made.paths:
		var length := TrackShaper.length_of(path)
		off = maxf(off, absf(length - want))
		lengths.append("%d m" % roundi(length))
	if off < 1.0:
		_say("Every path is %d m now." % roundi(want))
	else:
		_say("That's as close as it gets: %s. Loops and jumps don't stretch." % ", ".join(lengths))


# --- Display ---

func _rebuild() -> void:
	if _hand.visible:
		# The things get other places in the scenery's list.
		_hand.pick(-1)
	_hazards.follow(layout)
	layout.rebuild()
	_loose = layout.loose
	_find_ending()
	track.build(layout, false)
	_undress()
	if _pretty:
		# At once when there is nothing to wait for, or else once the changes stop. Placing
		# things by hand can't do without them.
		if _dressed_before and not _hand.visible and not _hazards.visible:
			_scenery_timer.start()
		else:
			_dress()
	_lane.show_for(layout)
	view.layout = layout
	view.road = _road()
	view.selected = selected
	view.queue_redraw()
	var count := _road().segments.size()
	_ticked = _ticked.filter(func(i: int) -> bool: return i < count)
	if _point != TrackView.NO_POINT and (_point.x != inside or _point.y != way or _point.z > count):
		_point = TrackView.NO_POINT
	_fill_list()
	_show_segment()
	_draw_highlight()
	_show_picked()
	_update_status()


## Builds the scenery round the track, and lights it the way races are.
func _dress() -> void:
	if not _pretty or view.pulling or track.scenery() != null:
		return
	_scenery_timer.stop()
	_dressed_before = true
	track.add_scenery()
	_floor.visible = false
	_stand_in.layout = layout
	$WorldEnvironment.environment = Settings.world
	_weather_now = Weather.new()
	_weather_now.silent = true
	_weather_now.haze = 0.15
	add_child(_weather_now)
	_weather_now.start(Weather.plan_of(layout), $WorldEnvironment, $Sun, camera, _stand_in, track.outside, layout.look())
	$WorldEnvironment.environment.volumetric_fog_enabled = false


## Back to the plain map.
func _undress() -> void:
	_scenery_timer.stop()
	if _weather_now:
		_weather_now.queue_free()
		_weather_now = null
	if _pretty:
		return
	_dressed_before = false
	_floor.visible = true
	$WorldEnvironment.environment = _plain_sky
	var sun: DirectionalLight3D = $Sun
	for key: String in ["rotation_degrees", "light_color", "light_energy", "light_specular", "shadow_enabled", "sky_mode"]:
		sun.set(key, _plain_sun.get(key))


## Every piece in order. While several are being picked, the ones of the road
## being worked on have a check box.
func _fill_list() -> void:
	_list.clear()
	for i in layout.segments.size():
		_list.add_item(_list_text(Vector3i(-1, 0, i)))
		_list.set_item_metadata(-1, Vector3i(-1, 0, i))
		for path: TrackLayout in layout.splits.get(i, []):
			for k in path.segments.size():
				_list.add_item(_list_text(Vector3i(i, path.way, k)))
				_list.set_item_metadata(-1, Vector3i(i, path.way, k))
	_show_in_list()


func _list_text(piece: Vector3i) -> String:
	var on := layout.road(piece.x, piece.y)
	var box := ""
	if _selecting and piece.x == inside and piece.y == way:
		box = "[x] " if piece.z in _ticked else "[  ] "
	var text := _describe(on.segments[piece.z], on.seg_length[piece.z])
	if piece.x < 0:
		return "%s%d  %s" % [box, piece.z + 1, text]
	return "      %s%s  %s" % [box, _way_name(piece.x, piece.y), text]


## Shows the ticks in the list as they are now, without building it again.
func _mark_list() -> void:
	for i in _list.item_count:
		_list.set_item_text(i, _list_text(_list.get_item_metadata(i)))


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
	var title: String = _name_of(seg) if not seg.has("size") else TrackLayout.JUMPS.get(seg.size, TrackLayout.JUMPS.small).name
	if seg.get("type", "") == "flip":
		title = "Wall ride" if seg.get("wall", false) else "Upside down"
	var text := "%s  %d m" % [title, roundi(seg_length)]
	if seg.get("type", "") in ["drop", "stairs"]:
		text += "  %s %d m" % ["down" if seg.get("fall", 40.0) > 0.0 else "up", absi(roundi(seg.get("fall", 40.0)))]
	var turn: float = seg.get("turn", 0.0)
	if turn != 0.0:
		text += "  %d° %s" % [roundi(absf(turn)), "right" if turn > 0.0 else "left"]
	if seg.get("type", "") == "hill" and TrackLayout.humps_of(seg) > 1:
		text += "  %d humps" % TrackLayout.humps_of(seg)
	if seg.has("rolls"):
		text += "  " + _roll_text(seg).to_lower()
	if seg.has("bank") and turn == 0.0:
		text += "  " + _lean_text(seg).to_lower()
	if seg.get("layer", 0) > 0 or seg.get("layer_set", false):
		text += "  layer %d" % seg.get("layer", 0)
	if seg.has("hop"):
		text += "  jumps the crossing"
	if seg.has("dip"):
		text += "  dips under a jump"
	if _road_of(seg) > 0:
		text += "  " + str(ROADS[_road_of(seg)][0]).to_lower()
	if Weather.is_zone(seg.get("weather", "")):
		text += "  " + Weather.kind_of(seg.weather).name.to_lower()
	if seg.get("open", false):
		text += "  no walls"
	if seg.get("recharge", "") != "":
		text += "  energy " + seg.recharge
	if seg.get("rail", "") != "":
		text += "  coaster"
	if seg.get("wheel", false):
		text += "  Ferris wheel"
	for where: String in Venue.SIDES.slice(1):
		var has := [["crowd", "people"], ["barrier", "wall"], ["strip", "strip"]].filter(func(entry: Array) -> bool: return str(seg.get(entry[0], "")) == where)
		if has:
			text += "  %s %s" % [", ".join(has.map(func(entry: Array) -> String: return entry[1])), "on both sides" if where == "both" else where]
	return text


## Which of ROADS a piece is.
static func _road_of(seg: Dictionary) -> int:
	return 6 if seg.get("tunnel", false) and seg.get("big", false) and seg.get("under", false) else 5 if seg.get("tunnel", false) and seg.get("big", false) else 4 if seg.get("ground", false) else 3 if seg.get("pipe", false) and seg.get("glass", false) else 2 if seg.get("pipe", false) else 7 if seg.get("glass", false) and not seg.get("tunnel", false) else int(seg.get("tunnel", false))


static func _lean_text(seg: Dictionary) -> String:
	var lean: float = seg.bank * _side_of(seg)
	return "Leans %d° %s" % [roundi(absf(lean)), "right" if lean > 0.0 else "left"]


## Sets how far a corkscrew rolls, in degrees. A barrel roll stays as quick as it was.
func _roll_to(seg: Dictionary, degrees: float) -> void:
	var was: float = seg.get("rolls", 1.0)
	if seg.type != "corkscrew":
		seg["rolls"] = signf(degrees)
		return
	if absf(degrees) < 1.0:
		degrees = signf(was) * 5.0
	seg["rolls"] = degrees / 360.0
	if seg.get("still", false):
		seg["length"] = roundf(seg.length * absf(seg.rolls / was))
	seg["length"] = clampf(seg.length, _least_roll(seg), CORKSCREW_LENGTHS[1])


## The shortest a corkscrew may be for how far it rolls.
static func _least_roll(seg: Dictionary) -> float:
	return maxf(CORKSCREW_LENGTHS[0] * absf(seg.rolls), LEAST_ROLL)


static func _roll_text(seg: Dictionary) -> String:
	return "Rolls %d° %s" % [roundi(absf(seg.rolls) * 360.0), "right" if seg.rolls > 0.0 else "left"]


## What a piece without a size of its own is called.
static func _name_of(seg: Dictionary) -> String:
	var type := str(seg.get("type", "straight"))
	return "Barrel roll" if type == "corkscrew" and seg.get("still", false) else type.capitalize()


func _show_segment() -> void:
	_loading = true
	var seg := _piece()
	var type: String = seg.get("type", "straight")
	var at_end := inside >= 0 and selected in [0, _road().segments.size() - 1]
	for key in _numbers:
		_numbers[key].value = seg.get(key, 0.0 if key != "humps" else 1.0) * (360.0 if key == "rolls" else 1.0)
		# Jumps are shaped by their angles alone, splits by their paths, and the
		# ends of a path stay level.
		_numbers[key].get_parent().visible = type in ONLY.get(key, [type]) and (type not in ["jump", "split", "drop"] or ONLY.has(key)) and not (at_end and key in ["hill", "rise"]) and not (type in ["corkscrew", "flip", "stairs"] and not ONLY.has(key) and key != "length")
		if key in ["glass_in", "glass_out"]:
			_numbers[key].get_parent().visible = _road_of(seg) == 7
	_lean.value = seg.get("bank", 0.0) * _side_of(seg)
	_slope.value = roundf(rad_to_deg(asin(clampf(seg.get("rise", 0.0) * STEEPEST / _road().seg_length[selected], -1.0, 1.0))))
	_lean.get_parent().visible = not TrackLayout.keeps_shape(seg) and not at_end
	_show_layer()
	_roll_button.visible = type in ["corkscrew", "flip"]
	_true_lean.visible = type not in ["jump", "split", "drop", "stairs"] and not at_end
	_true_lean.button_pressed = seg.get("true_lean", false)
	_still.visible = type == "corkscrew"
	_still.button_pressed = seg.get("still", false)
	_title.text = _describe(seg, _road().seg_length[selected])
	_made_of.get_parent().visible = type not in ["jump", "split", "stairs"] and not at_end
	_made_of.set_item_disabled(4, TrackLayout.keeps_shape(seg) or inside >= 0)
	_bare.get_parent().visible = type != "split"
	_made_of.select(_road_of(seg))
	_bare.button_pressed = seg.get("open", false)
	_recharge.select(maxi(RECHARGE.find(seg.get("recharge", "")), 0))
	_zone.get_parent().visible = type != "split"
	_zone.select(maxi(_zone_ids.find(seg.get("weather", "")), 0))
	for key: String in _beside:
		_beside[key].select(maxi(Venue.SIDES.find(seg.get(key, "")), 0))
		# Paths of a split run too close to each other for it.
		_beside[key].disabled = type == "split" or inside >= 0
	_strip_of.select(Venue.GROUNDS.keys().find(seg.get("strip_of", "")) + 1)
	_strip_of.disabled = type == "split" or inside >= 0
	_rail.select(maxi(RAILS.find_custom(func(entry: Array) -> bool: return entry[1] == seg.get("rail", "")), 0))
	var no_rail := inside >= 0 or not layout.drum.is_empty() or layout.segments.any(func(one: Dictionary) -> bool: return one.get("type", "") == "split")
	_rail.disabled = no_rail
	_wheel.button_pressed = seg.get("wheel", false)
	_wheel.disabled = inside >= 0 or type not in ["straight", "turn"]
	_no_hazards.button_pressed = layout.no_hazards
	var split := inside if inside >= 0 else selected if type == "split" else -1
	_split_info.visible = split >= 0
	_split_row.visible = split >= 0
	_drop_path_button.visible = inside >= 0
	_whole_button.visible = inside >= 0
	_same_row.visible = split >= 0
	if split >= 0:
		_split_info.text = _compare(split)
		_same.value = roundf(layout.splits[split].map(func(path: TrackLayout) -> float: return path.length).max())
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
	var too_far := "" if not joined or crossing or _loose else _too_far()
	if _loose:
		_status.text = "Not a lap yet. %.1f km built." % (layout.length / 1000.0 * _longer())
	elif not joined:
		_status.text = layout.errors[0] if layout.errors[0].begins_with("The road") or layout.errors[0].begins_with("Jumps") else "A path of the split doesn't reach its end."
	elif crossing:
		_status.text = "Two roads run into each other."
	else:
		_status.text = "Ready to race. %.1f km, about %d s a lap." % [layout.length / 1000.0 * _longer(), roundi(layout.length / USUAL_SPEED / Ship.RUSH)]
		if not layout.flats.is_empty():
			_status.text += " 1 flat crossing." if layout.flats.size() == 1 else " %d flat crossings." % layout.flats.size()
		if too_far:
			_status.text += "\n" + too_far
	var in_game := _is_in_game()
	_status.text += "\nNot saved yet" if draft_path == "" else "\nSaving" if _unsaved else "\nSaved"
	if _export.visible:
		_status.text += ". In the game." if in_game else ". Not in the game."
	_light.modulate = Color(1.0, 0.4, 0.3) if not joined else Color(1.0, 0.8, 0.1) if crossing or too_far else Color(0.3, 1.0, 0.45)
	_fix_button.visible = _loose or crossing or not joined and not TrackUpright.mended(layout.segments, true).added.is_empty()
	_fix_button.text = "Finish the lap" if _loose else "Fix it for me"
	_fix_button.disabled = _loose and _ending.is_empty()
	_other_button.visible = _loose and (not _ending.is_empty() or (_finish and _finish.more()))
	_other_button.text = "Look further" if _loose and _ending.is_empty() else "Another way"
	_drive.disabled = not joined
	_export.disabled = not joined
	_export.text = "Update in game" if in_game else "Put in game"
	_unexport.disabled = not in_game
	_show_tip()


## Says which jump a slow ship can't get up enough speed for, if there is one.
func _too_far() -> String:
	for road in layout.roads():
		for i in road.pieces.size():
			var gap := road.gap_of(i)
			if gap == Vector2.ZERO or road.on_stairs(gap.x):
				continue
			var needs := road.jump_speed(gap.x)
			var comes := road.run_up(i)
			if comes < needs:
				var size: String = TrackLayout.JUMPS[road.pieces[i].get("size", "small")].name
				return "%s at %.1f km: a slow ship gets there with %d km/h, and it takes %d. Put a longer straight before it." % [size, (road.from_s + gap.x) / 1000.0 * _longer(), roundi(comes * _shown()), roundi(needs * _shown())]
	return ""


## How many times as long the track is once it is raced, see TrackLayout.LONGER.
func _longer() -> float:
	return TrackLayout.LONGER


## What the HUD will show for a ship's own m/s on it.
func _shown() -> float:
	return Hud.SPEED_SHOWN * Ship.RUSH * _longer()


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
