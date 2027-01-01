class_name LogoDesigner
extends Control
## Where the player makes logos, away from any ship: shapes on the left, the logo in the middle,
## and what is picked on the right. Laid out like the track editor. The logo is saved by itself.

## How wide a graffiti word is when it is new.
const WORD_SIZE := 620.0
const MENU := "res://scenes/menu.tscn"
## For its looks, so that both screens match.
const Editor := preload("res://scripts/track_editor.gd")
const LEFT := 400.0
const RIGHT := 316.0
const COLORS: Array[Color] = [Color("ffffff"), Color("c9ced8"), Color("7c8496"), Color("3a4152"), Color("14171f"), Color("7a4a2a"), Color("c81e2e"), Color("ff5a1f"), Color("ff9a1f"), Color("ffcc1a"), Color("9be02a"), Color("1fae5a"), Color("18c8c0"), Color("3aa0ff"), Color("2440d8"), Color("8a3ae0"), Color("ff4fa8"), Color("ffd9b8")]
const BEHIND := ["Nothing", "White", "Black", "My ship's color"]
const SAVE_AFTER := 1.5
const CODE_LENGTH := 4
## The thickest outline there is a slider for.
const THICK := 80.0
## What the mouse would do there.
const TIPS := {"": "Drag to move. Corners resize, blue arrows stretch, the orange dial turns.", "shape": "Click to pick this one, or drag it right away.", "picked": "Drag to move it.", "corner": "Drag to make it bigger or smaller.", "side": "Drag to stretch it.", "dial": "Drag to turn it."}
const NO_ROOM := "A logo can have %d shapes at most." % Logos.MOST

## What was worked on last, to come back to it.
static var _last_path := ""

var path := ""
var title := ""
var by := ""
var edit := LogoEdit.new()
var board: LogoBoard

var _group := "Shapes"
## The color a new shape gets: the last one the player chose. And which of the two colors the
## swatches are for.
var _color := Color.WHITE
var _slot := "color"
## Whether new shapes come with a twin on the other side. The box shows that while nothing is picked,
## and else whether what is picked has one.
var _wants_both := false
var _filling := false
var _link: NetLink
var _all: Array[Dictionary] = []

var _files := OptionButton.new()
var _name := LineEdit.new()
var _tabs := {}
var _tiles := GridContainer.new()
var _undo_button: Button
var _redo_button: Button
var _undo_tool: Button
var _hole_tool: Button
var _both: CheckBox
var _said := Label.new()
var _done: Button
var _code_row: HBoxContainer
var _code := LineEdit.new()
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _rows := []
var _order := {}
var _which: Label
var _one := VBoxContainer.new()
var _spots: Array[Button] = []
var _wells := {}
var _mixer := VBoxContainer.new()
var _mix := {}
var _see: HSlider
var _see_text: Label
var _fades: CheckBox
var _outline: CheckBox
var _thick_row: HBoxContainer
var _thick: HSlider
var _hole: CheckBox
var _under := HBoxContainer.new()
var _tip := Hud._label(21, HORIZONTAL_ALIGNMENT_CENTER)
var _hints := ButtonHints.new()
var _save_timer := Timer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Editor._looks()
	var back := ColorRect.new()
	back.color = Color("1b1e2e")
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	board = LogoBoard.new(edit)
	add_child(board)
	_build_middle()
	_build_left()
	_build_right()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_AFTER
	_save_timer.timeout.connect(save)
	add_child(_save_timer)
	edit.changed.connect(_on_changed)
	edit.picked_changed.connect(_show_picked)
	board.hand_changed.connect(_show_hints)
	board.left.connect(func() -> void: _first().grab_focus())
	Prompts.device_changed.connect(_show_hints)
	resized.connect(_place)
	_place()
	_show_tiles()
	_start()
	if Prompts.style != "keys":
		_first().grab_focus()


func _start() -> void:
	# The first time there is a finished one to look into.
	if not DirAccess.dir_exists_absolute(Logos.DIR):
		Logos.save("", Logos.sample())
	_all = Logos.all()
	var at := _all.find_custom(func(one: Dictionary) -> bool: return one.path == _last_path)
	if _all:
		_open(_all[maxi(at, 0)].path)
	else:
		_new()


# --- Building it ---

func _panel(left: bool) -> VBoxContainer:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE if left else PRESET_RIGHT_WIDE)
	if left:
		panel.offset_right = LEFT
	else:
		panel.offset_left = -RIGHT
	var box := VBoxContainer.new()
	panel.add_child(box)
	return box


func _row(box: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	box.add_child(row)
	return row


func _text(box: Node, words: String) -> Label:
	var label := Label.new()
	label.text = words
	box.add_child(label)
	return label


func _button(row: Node, words: String, pressed := Callable()) -> Button:
	var button := Button.new()
	button.text = words
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	if pressed.is_valid():
		button.pressed.connect(pressed)
	row.add_child(button)
	return button


func _check(box: Node, words: String, toggled: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = words
	check.toggled.connect(func(on: bool) -> void:
		if not _filling:
			toggled.call(on))
	box.add_child(check)
	return check


func _slider(box: Node, most: float, moved: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.max_value = most
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(to: float) -> void:
		if not _filling:
			moved.call(to))
	box.add_child(slider)
	return slider


func _build_left() -> void:
	var box := _panel(true)
	var row := _row(box)
	_files.size_flags_horizontal = SIZE_EXPAND_FILL
	_files.clip_text = true
	_files.item_selected.connect(_on_file_picked)
	row.add_child(_files)
	_button(row, "New logo", _new).size_flags_horizontal = SIZE_FILL
	row = _row(box)
	_text(row, "Name")
	_name.max_length = Logos.LONGEST_NAME
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.text_changed.connect(_on_name_changed)
	_name.text_submitted.connect(func(_text: String) -> void: _name.release_focus())
	row.add_child(_name)
	box.add_child(HSeparator.new())
	_text(box, "Click a shape to add it, or drag it in")
	row = _row(box)
	for name: String in LogoShapes.groups():
		_tabs[name] = _button(row, name, _show_group.bind(name))
		_tabs[name].toggle_mode = true
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	_tiles.columns = 5
	_tiles.size_flags_horizontal = SIZE_EXPAND_FILL
	_tiles.add_theme_constant_override("h_separation", 6)
	_tiles.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_tiles)
	row = _row(box)
	_undo_button = _button(row, "Undo", edit.undo)
	_redo_button = _button(row, "Redo", edit.redo)
	for button: Button in [_undo_button, _redo_button]:
		button.custom_minimum_size.y = 44
	_both = _check(box, "Do the same on the other side", _on_both)
	var grid := _check(box, "Show the grid", func(on: bool) -> void:
		board.grid = on
		board.show_logo())
	grid.tooltip_text = "What you drag catches on the lines. Hold Shift to move it freely."
	_filling = true
	grid.button_pressed = true
	_filling = false
	box.add_child(HSeparator.new())
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_said)
	_done = _button(box, "DONE", leave)
	_done.custom_minimum_size.y = 48
	_done.add_theme_font_size_override("font_size", 22)
	Editor._paint(_done, Color(0.1, 0.5, 0.25))
	row = _row(box)
	_button(row, "Get a share code", _share)
	_button(row, "Type in a code", func() -> void:
		_code_row.visible = not _code_row.visible
		if _code_row.visible:
			_code.grab_focus())
	_code_row = _row(box)
	_code_row.hide()
	_code.max_length = CODE_LENGTH
	_code.placeholder_text = "4 letters or digits"
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code.size_flags_horizontal = SIZE_EXPAND_FILL
	_code.text_submitted.connect(_fetch.unbind(1))
	_code_row.add_child(_code)
	_button(_code_row, "Get the logo", _fetch)


func _build_middle() -> void:
	board.set_drag_forwarding(Callable(), func(_at: Vector2, what: Variant) -> bool: return what is Dictionary and what.has("logo_shape"), func(at: Vector2, what: Variant) -> void: _add(what.logo_shape, board.to_logo(at)))
	board.pointed.connect(_show_hints)
	board.add_tool("Duplicate", _draw_copy, _copy)
	board.add_tool("Flip", _draw_flip, edit.flip)
	_hole_tool = board.add_tool("Cut hole", _draw_hole, func() -> void: _hole.button_pressed = not _hole.button_pressed)
	_hole_tool.tooltip_text = "Makes it invisible, and everything under it is gone there. What lies over it stays."
	board.add_tool("Delete", _draw_bin, _remove)
	_undo_tool = board.add_tool("Undo", _draw_undo, edit.undo)
	_tip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_tip)
	_hints.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(_hints)
	add_child(_under)
	_text(_under, "Behind it ")
	var either := ButtonGroup.new()
	for words: String in BEHIND:
		var button := _button(_under, words, _show_behind.bind(words))
		button.toggle_mode = true
		button.button_group = either
		button.button_pressed = words == BEHIND[0]


func _place() -> void:
	var wide := size.x - LEFT - RIGHT
	var side := minf(size.y - 220.0, wide - 60.0)
	var square := Rect2(Vector2((wide - side) / 2.0, 84.0), Vector2(side, side))
	board.position = Vector2(LEFT, 0)
	board.size = Vector2(wide, size.y)
	board.place(square)
	_tip.position = Vector2(LEFT + 30.0, 14)
	_tip.size = Vector2(wide - 60.0, 0)
	_under.position = Vector2(LEFT + square.position.x, square.end.y + 12.0)
	_under.size = Vector2(side, 0)
	_hints.position = Vector2(LEFT + 10.0, size.y - 60.0)
	_hints.size = Vector2(wide - 20.0, 40)


func _show_behind(words: String) -> void:
	board.behind = {"White": Color.WHITE, "Black": Color.BLACK, "My ship's color": ShipPaint.main_of(ShipBuild.load_choice())}.get(words, Color.TRANSPARENT)
	board.show_logo()


func _show_group(name: String) -> void:
	_group = name
	_show_tiles()


func _show_tiles() -> void:
	for name: String in _tabs:
		_tabs[name].button_pressed = name == _group
	for tile in _tiles.get_children():
		_tiles.remove_child(tile)
		tile.queue_free()
	for kind: String in LogoShapes.GROUPS[_group]:
		var tile := Button.new()
		tile.text = kind
		PieceTile.dress(tile, 62.0)
		tile.add_theme_font_size_override("font_size", 12)
		tile.remove_theme_stylebox_override("focus")
		tile.pressed.connect(_add_here.bind(kind))
		tile.set_drag_forwarding(func(_at: Vector2) -> Variant:
			var shown := Control.new()
			shown.draw.connect(_draw_kind.bind(shown, kind, 90.0, Vector2.ZERO, Color(PieceTile.GOLD, 0.8)))
			tile.set_drag_preview(shown)
			return {"logo_shape": kind}, Callable(), Callable())
		tile.draw.connect(func() -> void: _draw_kind(tile, kind, 62.0 if LogoShapes.words().has(kind) else 33.0, Vector2(tile.size.x / 2.0, 23), PieceTile.GOLD))
		_tiles.add_child(tile)


## A shape as its tile shows it. A graffiti word has its own colors.
static func _draw_kind(on: Control, kind: String, long: float, at: Vector2, color: Color) -> void:
	var pieces: Array = LogoShapes.word(kind, long) if LogoShapes.words().has(kind) else [{"shape": kind, "at": Vector2.ZERO, "size": LogoShapes.natural(kind) * long, "color": color}]
	for piece: Dictionary in pieces:
		on.draw_set_transform(at + piece.at)
		LogoArt.draw_piece(on, piece)


func _first() -> Control:
	return _tiles.get_child(0)


func _build_right() -> void:
	var box := _panel(false)
	_text(box, "Shapes in this logo, top one first")
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)
	var row := _row(box)
	_order = {"Up": _button(row, "Up", edit.lift.bind(true)), "Down": _button(row, "Down", edit.lift.bind(false)), "Group": _button(row, "Group", edit.group)}
	_order.Group.tooltip_text = "Hold Shift and click to pick several. In a group, one click picks them all."
	box.add_child(HSeparator.new())
	box.add_child(_one)
	row = _row(_one)
	_which = _text(row, "")
	_which.size_flags_horizontal = SIZE_EXPAND_FILL
	_which.clip_text = true
	_well(row, "color")
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_one.add_child(grid)
	for color in COLORS:
		var spot := Button.new()
		spot.custom_minimum_size = Vector2(28, 28)
		spot.pressed.connect(_paint.bind(color, ""))
		_spots.append(spot)
		grid.add_child(spot)
	var other := _button(_one, "Any other color")
	other.toggle_mode = true
	other.toggled.connect(func(on: bool) -> void: _mixer.visible = on)
	_one.add_child(_mixer)
	_mixer.hide()
	for part: Array in [["h", "Color"], ["s", "Strength"], ["v", "Light"]]:
		row = _row(_mixer)
		_text(row, part[1]).custom_minimum_size.x = 74
		var slider := _slider(row, 1.0, _on_mixed.unbind(1))
		slider.step = 0.005
		var look := StyleBoxTexture.new()
		look.texture = GradientTexture1D.new()
		look.texture.gradient = Gradient.new()
		look.content_margin_top = 6
		look.content_margin_bottom = 6
		slider.add_theme_stylebox_override("slider", look)
		for state in ["grabber_area", "grabber_area_highlight"]:
			slider.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_mix[part[0]] = slider
	row = _row(_one)
	_text(row, "See-through ")
	_see = _slider(row, 95.0, func(to: float) -> void:
		edit.remember("see")
		edit.set_all("see", null if to <= 0.0 else 1.0 - to / 100.0))
	_see_text = _text(row, "")
	_see_text.custom_minimum_size.x = 46
	_see_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row = _row(_one)
	_fades = _check(row, "Fades into", func(on: bool) -> void:
		edit.remember()
		_slot = "to" if on else "color"
		edit.set_all("to", edit.one().get("to", Color(edit.one().color).darkened(0.5)) if on else null))
	_fades.size_flags_horizontal = SIZE_EXPAND_FILL
	_well(row, "to")
	_outline = _check(_one, "Only its outline", func(on: bool) -> void:
		edit.remember()
		edit.set_all("line", 16.0 if on else null))
	_thick_row = _row(_one)
	_text(_thick_row, "How thick ")
	_thick = _slider(_thick_row, THICK, func(to: float) -> void:
		edit.remember("line")
		edit.set_all("line", to))
	_thick.min_value = 2.0
	_hole = _check(_one, "Cut a hole with it", func(on: bool) -> void:
		edit.remember()
		edit.set_all("cut", true if on else null))
	row = _row(_one)
	for entry: Array in [["Duplicate", _copy], ["Flip", edit.flip], ["Delete", edit.remove]]:
		_button(row, entry[0], entry[1])


## Shows one of the two colors. Pressing it makes the swatches change that one.
func _well(row: Node, slot: String) -> void:
	var well := Button.new()
	well.custom_minimum_size = Vector2(60, 24)
	well.size_flags_vertical = SIZE_SHRINK_CENTER
	well.pressed.connect(func() -> void:
		_slot = slot
		if slot == "to" and not edit.one().has("to"):
			_fades.button_pressed = true
		_show_picked())
	row.add_child(well)
	_wells[slot] = well


static func _dress(button: Button, color: Color, is_it: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var look := StyleBoxFlat.new()
		look.bg_color = color.lightened(0.15) if state == "hover" else color
		look.set_corner_radius_all(5)
		look.border_color = Color.WHITE if is_it else Color(1, 1, 1, 0.25)
		look.set_border_width_all(3 if is_it else 1)
		if state == "focus":
			look.draw_center = false
			look.border_color = PieceTile.GOLD
			look.set_border_width_all(2)
			look.set_expand_margin_all(3)
		button.add_theme_stylebox_override(state, look)


# The pictures on the buttons at what is picked.

func _draw_copy(on: Button, color: Color) -> void:
	on.draw_rect(Rect2(-13, -13, 18, 18), color, false, 2.5)
	on.draw_rect(Rect2(-6, -6, 19, 19), color)


func _draw_flip(on: Button, color: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([Vector2(-4, -12), Vector2(-4, 12), Vector2(-18, 12)]), color)
	on.draw_polyline(PackedVector2Array([Vector2(5, -12), Vector2(5, 12), Vector2(19, 12), Vector2(5, -12)]), color, 2.0)


func _draw_hole(on: Button, color: Color) -> void:
	for side: Array in [[-PI / 2.0, PI / 2.0, 1.0], [PI / 2.0, PI * 1.5, -1.0]]:
		var around := PackedVector2Array([Vector2(0, -14), Vector2(15 * side[2], -14), Vector2(15 * side[2], 14), Vector2(0, 14)])
		for i in 13:
			around.append(Vector2.from_angle(PI / 2.0 - side[2] * PI * i / 12.0) * 8.0)
		on.draw_colored_polygon(around, color)


func _draw_bin(on: Button, color: Color) -> void:
	color = color * Color(1.0, 0.5, 0.45)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-10, -6), Vector2(10, -6), Vector2(8, 14), Vector2(-8, 14)]), color)
	on.draw_rect(Rect2(-13, -11, 26, 3), color)
	on.draw_rect(Rect2(-4, -14, 8, 3), color)


func _draw_undo(on: Button, color: Color) -> void:
	on.draw_arc(Vector2(1, 2), 9.5, -PI * 0.75, PI * 0.75, 20, color, 3.5)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-14, -2), Vector2(-9, -14), Vector2(0, -3)]), color)


# --- Showing what there is ---

func _on_changed() -> void:
	if edit.is_new:
		_save_timer.start()
	_show_list()
	_show_picked()


func _say(words := "") -> void:
	_said.text = words if words else "%d of %d shapes used. %s" % [edit.pieces.size(), Logos.MOST, "Saving..." if edit.is_new else "Saved."]


func _show_list() -> void:
	var count := edit.pieces.size()
	while _rows.size() < count:
		var line := Button.new()
		line.custom_minimum_size.y = 37
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.draw.connect(_draw_row.bind(line))
		line.gui_input.connect(_on_row_input.bind(line))
		line.pressed.connect(func() -> void: edit.pick(edit.pieces.size() - 1 - line.get_index(), Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL)))
		_list.add_child(line)
		_rows.append({})
	while _rows.size() > count:
		_rows.pop_back()
		var gone := _list.get_child(-1)
		_list.remove_child(gone)
		gone.queue_free()
	for i in count:
		var piece: Dictionary = edit.pieces[count - 1 - i]
		if _rows[i] != piece:
			_rows[i] = piece.duplicate()
			var line: Button = _list.get_child(i)
			line.text = "            " + piece.shape + ("  (hole)" if piece.get("cut", false) else "")
			line.queue_redraw()


func _draw_row(line: Button) -> void:
	if line.get_index() >= _rows.size():
		return
	var piece: Dictionary = _rows[line.get_index()]
	# On a lighter spot, so that dark shapes can be seen too.
	line.draw_rect(Rect2(8, 2, 36, line.size.y - 4), Color("59627a"))
	var most := maxf(absf(piece.size.x), absf(piece.size.y))
	line.draw_set_transform(Vector2(26, line.size.y / 2.0), deg_to_rad(piece.turn), Vector2.ONE * 27.0 / most)
	LogoArt.draw_piece(line, piece.merged({"see": 1.0}, true))


func _on_row_input(event: InputEvent, line: Button) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK:
		edit.pick(edit.pieces.size() - 1 - line.get_index(), true)
		line.accept_event()


func _show_picked() -> void:
	_filling = true
	var any := not edit.picked.is_empty()
	var one := edit.one()
	var is_picked := {}
	for at in edit.picked:
		is_picked[edit.pieces.size() - 1 - at] = true
	for i in _list.get_child_count():
		var line: Button = _list.get_child(i)
		if is_picked.has(i) != line.has_theme_stylebox_override("normal"):
			if is_picked.has(i):
				line.add_theme_stylebox_override("normal", theme.get_stylebox("pressed", "Button"))
				if edit.picked.size() == 1 and not line.has_focus():
					_scroll.ensure_control_visible.call_deferred(line)
			else:
				line.remove_theme_stylebox_override("normal")
	for what: Node in _one.find_children("*", "Control", true, false):
		if what is BaseButton:
			what.disabled = not any
		elif what is Slider:
			what.editable = any
	_one.modulate.a = 1.0 if any else 0.4
	_order.Up.disabled = not any or edit.picked[-1] == edit.pieces.size() - 1
	_order.Down.disabled = not any or edit.picked[0] == 0
	_order.Group.disabled = edit.picked.size() < 2
	_order.Group.text = "Ungroup" if edit.is_group() else "Group"
	_which.text = "Nothing picked" if not any else "This one: " + one.shape if edit.picked.size() == 1 else "%d shapes picked" % edit.picked.size()
	_both.button_pressed = edit.has_twins() if any else _wants_both
	if not one.has("to"):
		_slot = "color"
	var own: Color = one.get("color", _color)
	var now: Color = one.get(_slot, own)
	_dress(_wells.color, own, _slot == "color" and any)
	_dress(_wells.to, one.get("to", Color(1, 1, 1, 0.08)), _slot == "to")
	for i in COLORS.size():
		_dress(_spots[i], COLORS[i], any and COLORS[i].is_equal_approx(now))
	_show_mix(now)
	_see.value = (1.0 - one.get("see", 1.0)) * 100.0
	_see_text.text = "%d %%" % roundi(_see.value)
	_fades.button_pressed = one.has("to")
	_outline.button_pressed = one.has("line")
	_thick_row.visible = one.has("line")
	_thick.value = one.get("line", 16.0)
	_hole.button_pressed = one.get("cut", false)
	_hole_tool.text = "Fill again" if one.get("cut", false) else "Cut hole"
	_undo_button.disabled = not edit.can_undo()
	_undo_tool.disabled = not edit.can_undo()
	_redo_button.disabled = not edit.can_redo()
	_filling = false
	_say()
	_show_hints()


func _show_mix(now: Color) -> void:
	# Grey has no color of its own, and black no strength either, so those stay where they are.
	if now.s > 0.0 and now.v > 0.0:
		_mix.h.value = now.h
	if now.v > 0.0:
		_mix.s.value = now.s
	_mix.v.value = now.v
	var h: float = _mix.h.value
	var s: float = _mix.s.value
	var v: float = _mix.v.value
	var steps := {"h": range(7).map(func(i: int) -> Color: return Color.from_hsv(i / 6.0, 1.0, 1.0)), "s": [Color.from_hsv(h, 0.0, maxf(v, 0.3)), Color.from_hsv(h, 1.0, maxf(v, 0.3))], "v": [Color.BLACK, Color.from_hsv(h, s, 1.0)]}
	for part: String in steps:
		var fade: Gradient = _mix[part].get_theme_stylebox("slider").texture.gradient
		fade.offsets = PackedFloat32Array(range(steps[part].size()).map(func(i: int) -> float: return i / (steps[part].size() - 1.0)))
		fade.colors = PackedColorArray(steps[part])


func _show_hints() -> void:
	var picked := not edit.picked.is_empty()
	var on_board := board.has_focus()
	var hints := []
	if Prompts.style == "keys":
		_tip.text = TIPS.get(board.points_at, TIPS[""] if edit.picked.size() == 1 else "Drag to move them all. Corners resize, the orange dial turns.") if picked or board.points_at == "shape" else "Drag a shape from the left into here, or click it." if edit.pieces.is_empty() else "Click any shape to change it. The mouse wheel zooms."
		hints = [["turn", "Turn"], ["zoom", "Size"], ["more", "Pick more"], ["delete", "Delete"], ["undo", "Undo"]] if picked else [["undo", "Undo"]] if edit.can_undo() else []
	elif board.holds:
		_tip.text = "Move it where you want it, then drop it."
		hints = [["select", "Drop"], ["change", "Move"], ["look", "Turn"], ["zoom", "Size"], ["stretch", "Stretch"], ["delete", "Delete"], ["back", "Cancel"]]
	elif on_board:
		_tip.text = "Move the cursor onto a shape and grab it."
		hints = [["select", "Grab"], ["change", "Move"], ["zoom", "Zoom"], ["more", "Pick more"], ["undo", "Undo"], ["delete", "Delete"], ["back", "Shapes"]]
	else:
		_tip.text = "Pick a shape to add it. Go right to work on the logo."
		hints = [["select", "Select"], ["tabs", "Shapes"], ["undo", "Undo"], ["delete", "Delete"], ["back", "Back"]]
	if hints != _hints.hints:
		_hints.hints = hints
		_hints._draw_hints()


# --- Changing it ---

func _add_here(kind: String) -> void:
	# A little further down and right of the last one, so that it doesn't hide it.
	var at := board.to_logo(board.position_of_middle())
	if LogoShapes.words().has(kind):
		_add(kind, at)
		if Prompts.style != "keys" and edit.picked:
			board.take_up(true)
		return
	if _wants_both:
		at.x = LogoEdit.ASIDE
	while edit.pieces.any(func(piece: Dictionary) -> bool: return piece.at.distance_to(at) < 1.0):
		at += LogoEdit.COPY_BY
	_add(kind, at)
	if Prompts.style != "keys" and edit.picked:
		board.take_up(true)


func _add(kind: String, at: Vector2) -> void:
	var half := Vector2.ONE * LogoBoard.WHOLE / 2.0
	at = at.clamp(-half, half)
	if not (edit.add_group(LogoShapes.word(kind, WORD_SIZE, at)) if LogoShapes.words().has(kind) else edit.add(kind, at, {"color": _color}, _wants_both)):
		_say(NO_ROOM)


func _copy() -> void:
	if not edit.copy():
		_say(NO_ROOM)


func _on_both(on: bool) -> void:
	_wants_both = on
	# With nothing picked it is only about the next shape.
	if edit.picked and not edit.set_twins(on) and on:
		_say("It lies in the middle, so it is on both sides already." if edit.pieces.size() < Logos.MOST else NO_ROOM)


func _paint(color: Color, what: String) -> void:
	edit.remember(what)
	_color = color if _slot == "color" else _color
	edit.set_all(_slot, color)


func _on_mixed() -> void:
	_paint(Color.from_hsv(_mix.h.value, _mix.s.value, _mix.v.value), "mix")


# --- The files ---

func save() -> void:
	_save_timer.stop()
	if not edit.is_new:
		return
	var at := Logos.save(path, {"name": title, "by": by, "pieces": edit.pieces})
	if at == "":
		_say("It couldn't be saved.")
		return
	edit.is_new = false
	path = at
	_last_path = at
	_show_files()
	_say()


func _show_files() -> void:
	_all = Logos.all()
	_files.clear()
	if path == "":
		_files.add_item(title)
		_files.set_item_metadata(0, "")
	for one in _all:
		_files.add_item(one.name if one.name else "Logo")
		_files.set_item_metadata(-1, one.path)
		if one.path == path:
			_files.select(_files.item_count - 1)
	_files.add_separator()
	_files.add_item("Delete this logo...")
	_files.set_item_metadata(-1, "delete")


func _on_file_picked(index: int) -> void:
	var what: String = _files.get_item_metadata(index)
	if what == "delete":
		_show_files()
		AskBox.ask(self, "Delete \"%s\" for good?" % title, [["Delete", _delete], ["Keep it", func() -> void: pass]])
	elif what != path:
		save()
		_open(what)


func _open(at: String) -> void:
	var logo := Logos.open(at)
	if logo.is_empty():
		_say("That logo can't be read.")
		_show_files()
		return
	path = at
	_last_path = at
	_take(logo)


func _take(logo: Dictionary) -> void:
	title = logo.name if logo.name else "Logo"
	by = logo.get("by", "")
	_name.text = title
	_color = Color.WHITE
	_wants_both = false
	edit.start(logo.pieces)
	_show_files()
	_say()


func _new() -> void:
	save()
	path = ""
	var names := Logos.all().map(func(one: Dictionary) -> String: return one.name)
	var number := 1
	title = "New logo"
	while title in names:
		number += 1
		title = "New logo %d" % number
	_take({"name": title, "by": Net.my_name(), "pieces": []})


func _delete() -> void:
	_save_timer.stop()
	edit.is_new = false
	if path:
		Logos.delete(path)
	path = ""
	_all = Logos.all()
	if _all:
		_open(_all[0].path)
	else:
		_new()


func _on_name_changed(text: String) -> void:
	title = Logos.clean_name(text)
	title = title if title else "Logo"
	edit.is_new = true
	_save_timer.start()
	_say()


func leave() -> void:
	save()
	Loader.go(MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


# --- Codes ---

## A new connection to the server, or none if one is still busy.
func _reach() -> bool:
	if _link:
		return false
	var server := Net.address()
	_link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	_link.closed.connect(func(why: String) -> void:
		_link = null
		_say("There is no logo with that code." if why == "no logo" else Net.REASONS.get(why, "That didn't work.")))
	return true


func _share() -> void:
	if edit.pieces.is_empty():
		_say("There is nothing in it yet.")
		return
	save()
	if not _reach():
		return
	_say("Sharing...")
	_link.shared.connect(func(code: String) -> void:
		_link = null
		_say()
		AskBox.ask(self, "Code: " + code, [["OK", func() -> void: pass]]))
	_link.share_logo(Net.my_name(), Logos.pack({"name": title, "by": by, "pieces": edit.pieces}))


func _fetch() -> void:
	var code := _code.text.strip_edges().to_upper()
	if code.length() != CODE_LENGTH:
		_say("A code has %d letters and digits." % CODE_LENGTH)
		return
	if not _reach():
		return
	_say("Looking for %s..." % code)
	_link.fetched.connect(func(file: PackedByteArray) -> void:
		_link = null
		_got(Logos.unpack(file)))
	_link.fetch_logo(code)


## It becomes a logo of its own here, beside the others.
func _got(logo: Dictionary) -> void:
	if logo.is_empty():
		_say("That logo can't be read.")
		return
	save()
	var at := Logos.save("", logo)
	if at == "":
		_say("It couldn't be saved.")
		return
	_code.clear()
	_code_row.hide()
	_open(at)
	_say("Got \"%s\"%s." % [title, " by " + by if by else ""])


func _process(delta: float) -> void:
	if _link:
		_link.poll(delta)


# --- Keys and buttons ---

func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _first())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or AskBox.showing:
		return
	if event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				if not board.holds:
					var names := LogoShapes.groups()
					_show_group(names[posmod(names.find(_group) + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), names.size())])
					_first().grab_focus()
			JOY_BUTTON_X:
				if not board.holds:
					edit.undo()
			JOY_BUTTON_Y:
				_remove()
			JOY_BUTTON_B:
				leave()
			_:
				return
	elif event is InputEventKey:
		if event.ctrl_pressed:
			match event.keycode:
				KEY_Z:
					if event.shift_pressed:
						edit.redo()
					else:
						edit.undo()
				KEY_Y: edit.redo()
				KEY_C, KEY_D: _copy()
				KEY_G: edit.group()
				KEY_S: save()
				_: return
		else:
			match event.keycode:
				KEY_DELETE: _remove()
				KEY_PAGEUP: edit.lift(true)
				KEY_PAGEDOWN: edit.lift(false)
				KEY_ESCAPE:
					if event.is_echo():
						return
					if edit.picked:
						edit.pick(-1)
					else:
						leave()
				_: return
	else:
		return
	get_viewport().set_input_as_handled()


func _remove() -> void:
	if board.holds:
		board.put_down()
	edit.remove()
