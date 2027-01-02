class_name GarageNotes
extends CanvasLayer
## The few words that belong to whatever the player looks at. They stand next to the thing or at
## the edge of the screen, come when the camera gets there and go when it leaves. No boxes and
## no lists of buttons: only what a caption on the broadcast would have. The line along the top
## and what a note says come from whoever uses it.

const BIG := 50
const NAME := 40
const MID := 25
const SMALL := 18
const EDGE := 56.0
const YOU := Color(1.0, 0.85, 0.3)
const GOOD := Color(0.45, 1.0, 0.6)
const BAD := Color(1.0, 0.56, 0.46)
const SOFT := Color(1, 1, 1, 0.72)
const ICON := 38.0
const DARK := Color(0.01, 0.015, 0.03)
## Where a name hangs that belongs to the line along the top: right after its words, or at the
## top in the middle where there is no such line. Give it instead of a spot in the world.
const BY_STRIP := "by the strip"
## A name with an arrow is a button: how high it is, how far its key is from its end, the room
## between that and the word, and the room at the word's end.
const BUTTON := 34.0
const KEY := 22.0
const KEY_PAD := 8.0
const WORD_PAD := 15.0
## How far such a button stays from the edges of the screen, and from its top but for BY_STRIP.
const RIM := Vector2(36, 28)
const BELOW_STRIP := 78.0
## With real buttons: how much bigger the names with arrows are, where the line along the top is
## then, below the row of places, and how high a note may reach.
const BIGGER := 1.35
const STRIP_LOW := 78.0
const NOTE_LOW := 122.0
## How far the name of a thing is from the mouse that is on it.
const BY_MOUSE := Vector2(20, 26)
## Seconds until a button that is held down goes on by itself, and between two steps then.
const HOLD_WAIT := 0.35
const HOLD_STEP := 0.07

## Somebody clicked on a line that says what a button does: "select", "extra", "back", "up",
## "down", or whatever word act() was given.
signal clicked(what: String)
## The mouse is on one of the buttons that hang on things, see hang().
signal pointed_at(what: String)

## The name under the mouse, by its spot.
var hover := ""
## Pictures of what there is to pick from, along the bottom. Nothing is shown there until
## somebody fills it.
var tray := GarageTray.new()
var groups := GarageGroups.new()
## Whether what can be done here are real buttons, as long as the mouse and the keyboard are in
## use. The campaign has that. With a controller there are lines with the button to press.
var buttons := false
## What the mouse is on, as {text, at}, if that has a name to show.
var pointed := {}
var _root := Control.new()
var _strip := HBoxContainer.new()
var _tags := Control.new()
var _above := TextureRect.new()
## A shade behind a note, and one that comes in from the right edge for what stands there.
var _shade := TextureRect.new()
var _side_shade := TextureRect.new()
var _note: VBoxContainer
## Where the note hangs: a spot in the world, a share of the screen, or one of its corners.
var _at: Variant = null
## The camera without its zoom.
var _still := Transform3D.IDENTITY
var _still_fov := 50.0
var _side := 1
var _camera: Camera3D
var _space: Node3D
var _names: Array[Dictionary] = []
var _shown := 0.0
var _coming := false
var _plans: Array[Control] = []
## The buttons right on things, each with its `at`.
var _hung: Array[Dictionary] = []
var _bar: Control
## By how much the row of places is less high than usual, where the screen is narrow.
var bar_saves := 0.0
var _holding := ""
var _hold := 0.0
## Draws every rounded shape of the buttons, one after the other.
var _box := StyleBoxFlat.new()


func _init() -> void:
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.texture = _fade([Color(DARK, 0.72), Color(DARK, 0.54), Color(DARK, 0.0)], [0.0, 0.5, 1.0], true)
	_side_shade.texture = _fade([Color(DARK, 0.0), Color(DARK, 0.66), Color(DARK, 0.8)], [0.0, 0.4, 1.0])
	_above.texture = _fade([Color(DARK, 0.6), Color(DARK, 0.0)], [0.0, 1.0])
	(_above.texture as GradientTexture2D).fill_to = Vector2(0, 1)
	for shade: TextureRect in [_shade, _side_shade, _above]:
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(shade)
	_shade.modulate.a = 0.0
	_side_shade.modulate.a = 0.0
	_above.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_above.offset_bottom = 120.0
	_above.hide()
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_tags)
	_tags.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tags.draw.connect(_draw_tags)
	_box.corner_detail = 12
	_strip.add_theme_constant_override("separation", 22)
	_strip.position = Vector2(EDGE, 34)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_strip)
	_root.add_child(tray)
	_root.add_child(groups)


static func _fade(colors: Array[Color], at: Array[float], round_it := false) -> GradientTexture2D:
	var made := GradientTexture2D.new()
	if round_it:
		made.fill = GradientTexture2D.FILL_RADIAL
		made.fill_from = Vector2(0.5, 0.5)
		made.fill_to = Vector2(1.0, 0.5)
	made.gradient = Gradient.new()
	made.gradient.colors = PackedColorArray(colors)
	made.gradient.offsets = PackedFloat32Array(at)
	return made


## The camera to see the world with, and whose space its spots are in. GarageLook does this.
func start(camera: Camera3D, space: Node3D) -> void:
	_camera = camera
	_space = space


## Whether there are real buttons now.
func has_buttons() -> bool:
	return buttons and Prompts.style == "keys"


## Puts the row of places along the top.
func add_bar(bar: Control) -> void:
	_bar = bar
	_root.add_child(bar)


# --- The line along the top ---

## Fills it anew. Each piece is [text], [text, size] or [text, size, color], small and soft if it
## doesn't say.
func strip(pieces: Array) -> void:
	for old in _strip.get_children():
		_strip.remove_child(old)
		old.queue_free()
	for piece: Array in pieces:
		text(_strip, piece[0], piece[1] if piece.size() > 1 else SMALL, piece[2] if piece.size() > 2 else SOFT).size_flags_vertical = Control.SIZE_SHRINK_END
	show_strip(_strip.visible)


func show_strip(shown: bool) -> void:
	_strip.position.y = STRIP_LOW - bar_saves if has_buttons() else 34.0
	_above.offset_bottom = 150.0 if has_buttons() else 120.0
	_strip.visible = shown
	_above.visible = shown and _strip.get_child_count() > 0


## The part of the screen the line's words take up, or nothing.
func _strip_area() -> Rect2:
	var there := _strip.visible and _strip.get_child_count() > 0
	return Rect2(_strip.position, _strip.get_combined_minimum_size()) if there else Rect2()


func show_all(shown: bool) -> void:
	_root.visible = shown


# --- A note ---

## Starts an empty note and drops the one before it. `at` is a spot in the world that it hangs
## next to (`side` 1 is right of it, -1 left), a Vector2 as a share of the screen, or null for
## the lower left corner (or the lower right, with `side` 1).
func begin(at: Variant = null, side := -1) -> VBoxContainer:
	clear()
	_at = at
	_side = side
	_note = VBoxContainer.new()
	_note.add_theme_constant_override("separation", 8 if has_buttons() else 5)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.modulate.a = 0.0
	_root.add_child(_note)
	return _note


func clear() -> void:
	_plans.clear()
	hang([])
	if _note:
		_root.remove_child(_note)
		_note.queue_free()
		_note = null
	_coming = false
	_shown = 0.0
	_shade.modulate.a = 0.0
	_side_shade.modulate.a = 0.0


## Lets the note come in, once the camera is nearly there.
func arrive(at_once := false) -> void:
	_coming = true
	if at_once:
		_shown = 1.0


func text(parent: Node, words: String, high := MID, color := Color.WHITE, wide := 0.0) -> Label:
	var label := Hud._label(high, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = words
	label.modulate = color
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_constant_override("line_spacing", 0)
	if wide > 0.0:
		label.custom_minimum_size.x = wide
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func row(parent: Node, gap := 12) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


func column(parent: Node, gap := 0) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


## Some room between two lines.
func space(parent: Node, high: float) -> void:
	_blank(parent, Vector2(0, high))


func _blank(parent: Node, size: Vector2) -> Control:
	var made := Control.new()
	made.custom_minimum_size = size
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


func face(parent: Node, picture: Texture2D, wide: int) -> TextureRect:
	var made := Portraits.frame(wide)
	made.texture = picture
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(made)
	return made


## A square of a color.
func dab(parent: Node, color: Color, wide := 34.0) -> void:
	var made := _blank(parent, Vector2(wide, wide))
	made.draw.connect(func() -> void: made.draw_rect(Rect2(Vector2.ZERO, made.size), color))


## How hard a map is, as in Arcade's list, from 1 to 10.
func bars(parent: Node, hard: float) -> void:
	var made := _blank(parent, Vector2(5 * 15, 12))
	var full := clampi(roundi(hard * 0.5), 1, 5)
	made.draw.connect(func() -> void:
		for i in 5:
			made.draw_rect(Rect2(i * 15, 2, 12, 8), Color(0, 0, 0, 0.5), false, 3.0)
			made.draw_rect(Rect2(i * 15, 2, 12, 8), MapList.HARD if i < full else Color(1, 1, 1, 0.25)))


## The course of a map from above, by the path of its file. See GaragePlans.prepare().
func plan(parent: Node, path: String, wide: float) -> void:
	var made := _blank(parent, Vector2(wide, wide))
	made.draw.connect(func() -> void:
		var line := GaragePlans.of(path)
		if line.size() < 2:
			return
		var shown := PackedVector2Array()
		for spot in line:
			shown.append(spot * wide)
		made.draw_polyline(shown, Color(0, 0, 0, 0.6), 8.0, true)
		made.draw_polyline(shown, Color.WHITE, 3.0, true)
		var across := (shown[1] - shown[0]).orthogonal().normalized() * 8.0
		made.draw_line(shown[0] - across, shown[0] + across, YOU, 3.5, true))
	_plans.append(made)


## Once a course has been worked out.
func redraw_plans() -> void:
	for one in _plans:
		one.queue_redraw()


## What a button does here, with its icon: `hint` is one of Prompts', such as "select", "stats"
## or "back". Clicking on it emits clicked(what). Without `can` it is dim.
func act(parent: Node, hint: String, words: String, what: String, can := true, high := MID) -> HBoxContainer:
	if has_buttons():
		return _button(parent, hint, words, what, can, 46.0 if high >= MID else 38.0, 23 if high >= MID else SMALL, "first" if hint == "select" else "more")
	var made := _clickable(parent, what, 9)
	for icon: Variant in Prompts.icons(hint) if hint else []:
		if icon is Texture2D:
			var picture := TextureRect.new()
			picture.texture = icon
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size = Vector2(ICON, ICON)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			made.add_child(picture)
		else:
			# A key without a picture stands there by its name.
			text(made, str(icon), SMALL, SOFT).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text(made, words, high).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.modulate.a = 1.0 if can else 0.45
	return made


## The way to the race. It stands out from everything else there is to do.
func go(parent: Node, words: String, what: String, can := true) -> HBoxContainer:
	return _button(parent, "select", words, what, can, 74.0, 38, "go") if has_buttons() else act(parent, "select", words, what, can)


func _button(parent: Node, hint: String, words: String, what: String, can: bool, high: float, type: int, looks: String) -> GarageButton:
	var made := GarageButton.make(words, high, type, looks, Prompts.icons(hint) if hint else [], can)
	made.pressed.connect(_on_button.bind(what))
	parent.add_child(made)
	return made


## Not before it can be seen: that press was meant for something else.
func _on_button(what: String) -> void:
	if _shown > 0.5:
		clicked.emit(what)


## Buttons right on things, instead of the ones before. Each is {at, words, what}, and more if
## wanted: `above` small words over it, `color` theirs, `can`, `look`, and `hint` for a key. `at` is
## a spot in the world.
func hang(all: Array) -> void:
	for old in _hung:
		old.box.queue_free()
	_hung.clear()
	for one: Dictionary in all:
		var box := column(_root, 2)
		box.modulate.a = 0.0
		if one.get("above"):
			var words := text(box, one.above, SMALL, one.get("color", Color.WHITE))
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var made := _button(box, one.get("hint", ""), one.words, one.what, one.get("can", true), 44.0, 22, one.get("look", "more"))
		made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		made.custom_minimum_size.x = one.get("wide", 0.0)
		made.mouse_entered.connect(func() -> void: pointed_at.emit(one.what))
		_hung.append({"box": box, "button": made, "at": one.at, "what": one.what})


func _place_hung() -> void:
	for one in _hung:
		var box: Control = one.box
		box.reset_size()
		box.modulate.a = _shown
		box.position = (_screen_spot(one.at) - Vector2(box.size.x * 0.5, 0.0)).clamp(Vector2(RIM.x, NOTE_LOW), _root.size - box.size - RIM).round()


## Two things to choose from side by side, the one that is on in full. The button changes it.
func either(parent: Node, hint: String, first: String, second: String, second_on: bool, what: String) -> void:
	if has_buttons():
		var line := row(parent, 8)
		for i in 2:
			_button(line, hint if (i == 1) != second_on else "", second if i else first, what, (i == 1) != second_on, 46.0, 23, "more" if (i == 1) != second_on else "here").modulate.a = 1.0
		return
	var made := act(parent, hint, first, what)
	made.get_child(-1).modulate.a = 0.45 if second_on else 1.0
	text(made, "/", MID, SOFT).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var other := text(made, second)
	other.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	other.modulate.a = 1.0 if second_on else 0.45


func _clickable(parent: Node, what: String, gap: int) -> HBoxContainer:
	var made := row(parent, gap)
	made.mouse_filter = Control.MOUSE_FILTER_STOP
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Only as wide as its words, or the empty room beside them could be clicked too.
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	made.gui_input.connect(func(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(what))
	return made


## What up and down lead to, in one line.
func steps(parent: Node, above: String, below: String) -> void:
	var line := row(parent, 10 if has_buttons() else 26)
	for i in 2:
		if has_buttons():
			var button := _button(line, "", above if i == 0 else below, "up" if i == 0 else "down", true, 52.0, 26, "more")
			button.custom_minimum_size.x = 112.0
			button.add_arrow(i == 0)
			button.pressed.connect(_hold_down.bind("up" if i == 0 else "down"))
			continue
		var made := _clickable(line, "up" if i == 0 else "down", 8)
		var arrow := _blank(made, Vector2(12, 24))
		arrow.draw.connect(func() -> void:
			var way := -1.0 if i == 0 else 1.0
			arrow.draw_colored_polygon([Vector2(6, 13 + way * 5), Vector2(0, 13 - way * 4), Vector2(12, 13 - way * 4)], Color.WHITE))
		text(made, above if i == 0 else below, SMALL, Color(1, 1, 1, 0.85))


## The button goes on by itself while it is held, though each step writes the note anew.
func _hold_down(what: String) -> void:
	if _holding == "":
		_holding = what
		_hold = HOLD_WAIT


func _go_on(delta: float) -> void:
	if _holding == "":
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_holding = ""
		return
	_hold -= delta
	if _hold <= 0.0:
		_hold = HOLD_STEP
		clicked.emit(_holding)


## The six stats of a ship, before and after a change with the changed ones in color. For one
## ship by itself, give the same points twice. See ShipTune.points_of().
## The bars go up to `most`.
func stats(parent: Node, before: Dictionary, after: Dictionary, most := ShipTune.FURTHEST) -> void:
	var grid := GridContainer.new()
	var same := before == after
	grid.columns = 3 if same else 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 1)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(grid)
	for stat: String in ShipTune.STATS:
		var a: int = before[stat]
		var b: int = after[stat]
		var color := GOOD if b > a else BAD if b < a else SOFT
		text(grid, ShipTune.STATS[stat], SMALL, Color.WHITE if a != b else SOFT).custom_minimum_size.x = 118
		_stat_bar(grid, a, b, color, most)
		_figure(grid, a, SOFT)
		if same:
			continue
		text(grid, ">" if a != b else "", SMALL, SOFT).custom_minimum_size.x = 12
		if a != b:
			_figure(grid, b, color)
		else:
			text(grid, "", SMALL).custom_minimum_size.x = 28


func _figure(parent: Node, points: int, color: Color) -> void:
	var label := text(parent, "%+d" % points if points else "0", SMALL, color)
	label.custom_minimum_size.x = 28
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A stat as a bar from its middle, with a mark where it was before.
func _stat_bar(parent: Node, a: int, b: int, color: Color, most: int) -> void:
	var bar := _blank(parent, Vector2(150, 20))
	bar.draw.connect(func() -> void:
		var from := 75.0 + clampi(a, -most, most) * 72.0 / most
		var till := 75.0 + clampi(b, -most, most) * 72.0 / most
		bar.draw_rect(Rect2(3, 9, 144, 4), Color(1, 1, 1, 0.16))
		bar.draw_rect(Rect2(minf(75.0, till), 7, absf(till - 75.0), 8), color if a != b else Color(1, 1, 1, 0.55))
		if a != b:
			bar.draw_rect(Rect2(from - 1.5, 3, 3, 16), Color(1, 1, 1, 0.95))
		bar.draw_rect(Rect2(74, 5, 2, 12), Color(1, 1, 1, 0.5)))


## A line to type a name in. `done` gets the text when Enter is pressed or it is left. While it
## is being typed in, GarageLook leaves the buttons alone.
func field(parent: Node, words: String, most: int, done: Callable) -> LineEdit:
	var made := LineEdit.new()
	made.text = words
	made.max_length = most
	made.select_all_on_focus = true
	made.custom_minimum_size = Vector2(300, 0)
	made.add_theme_font_size_override("font_size", NAME)
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0, 0, 0, 0.0)
	plain.border_color = Color(1, 1, 1, 0.5)
	plain.border_width_bottom = 2
	var lit := plain.duplicate() as StyleBoxFlat
	lit.border_color = YOU
	made.add_theme_stylebox_override("normal", plain)
	made.add_theme_stylebox_override("focus", lit)
	made.text_submitted.connect(func(_text: String) -> void: made.release_focus.call_deferred())
	made.focus_exited.connect(func() -> void: done.call(made.text.strip_edges()))
	parent.add_child(made)
	return made


## A click anywhere but on the line is the end of typing, and does what it is for right after.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if not buttons or button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	var typing := get_viewport().gui_get_focus_owner() as LineEdit
	if typing and _root.is_ancestor_of(typing) and not typing.get_global_rect().has_point(button.position):
		typing.release_focus()


# --- The names of what lies in each direction ---

## Each is {spot, text, at, way}: `way` is "left", "right", "up", "down", or "" for a name right
## on its thing. Those with a way are buttons with an arrow, so that nobody takes them for
## something written in the place. `at` is a spot in the world, or BY_STRIP. With `news` true it
## stands out, and with `here` it stays on its thing wherever that is on the screen. With `still` it
## doesn't move when the player zooms.
func set_names(names: Array[Dictionary]) -> void:
	# A name that is there already can be clicked at once, and not only after the next drawing.
	for old in _names if _coming else []:
		for one in names:
			if one.spot == old.spot and one.text == old.text and old.has("area"):
				one.area = old.area
	_names = names
	hover = ""
	_tags.queue_redraw()


func _screen_spot(at: Vector3) -> Vector2:
	var there := _space.to_global(at)
	var size := _root.size
	if _camera.is_position_behind(there):
		var side := (_camera.global_transform.affine_inverse() * there).x
		return Vector2(size.x * (2.0 if side > 0.0 else -1.0), size.y * 0.5)
	return _camera.unproject_position(there)


## Where the camera would be without zooming: words that only lie beside a thing stay there.
func stand_at(eye: Vector3, aim: Vector3, fov: float) -> void:
	_still = Transform3D(Basis.looking_at(aim - eye), eye)
	_still_fov = fov


func _still_spot(at: Vector3) -> Vector2:
	var there := _still.affine_inverse() * _space.to_global(at)
	if there.z >= 0.0:
		return _screen_spot(at)
	return _root.size * 0.5 + Vector2(there.x, -there.y) / -there.z * _root.size.y * 0.5 / tan(deg_to_rad(_still_fov * 0.5))


func _draw_tags() -> void:
	if not _coming or _camera == null:
		return
	var font := _tags.get_theme_default_font()
	var taken: Array[Rect2] = []
	if _strip_area().has_area():
		taken.append(_strip_area().grow(6.0))
	if _note:
		taken.append(_note.get_rect().grow(6.0))
	if tray.visible:
		taken.append(tray.get_rect().grow(6.0))
	if groups.visible:
		taken.append(groups.get_rect().grow(6.0))
	var big := BIGGER if has_buttons() else 1.0
	for one in _names:
		var long := font.get_string_size(one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
		var half := Vector2(long * 0.5 + 26.0, 20.0) if one.way == "" else Vector2(KEY_PAD * 2.0 + KEY + long + WORD_PAD, BUTTON) * 0.5 * big
		var at := _tag_spot(one, half)
		# Off whatever is there already, but not off the screen.
		for go in 14:
			var area := Rect2(at - half, half * 2.0)
			if (one.way == "" or Rect2(Vector2.ZERO, _root.size).encloses(area)) and not taken.any(func(other: Rect2) -> bool: return other.intersects(area)):
				break
			at.y += 44.0 * (go + 1) * (1.0 if go % 2 == 0 else -1.0)
		one.area = Rect2(at - half, half * 2.0)
		taken.append((one.area as Rect2).grow(4.0))
		if one.way == "":
			_draw_name(one, at + Vector2(-long * 0.5, 5), font)
		else:
			_draw_button(one, font, big)
	if pointed and has_buttons():
		_draw_pointed(font)


## The name of the thing the mouse is on, next to it.
func _draw_pointed(font: Font) -> void:
	var long := font.get_string_size(pointed.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var size := Vector2(long + 28.0, 38.0)
	var from := ((pointed.at as Vector2) + BY_MOUSE).min(_root.size - size - RIM).round()
	_draw_box(Rect2(from, size), Color(DARK, 0.9), GarageButton.RADIUS, YOU, 2.0)
	_tags.draw_string(font, from + Vector2(14.0, 27.0), pointed.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, YOU)


func _draw_name(one: Dictionary, from: Vector2, font: Font) -> void:
	var lit: bool = hover == one.spot
	_tags.draw_string_outline(font, from, one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, 9, Color(0, 0, 0, 0.8))
	_tags.draw_string(font, from, one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Color(YOU if lit or one.get("news", false) else Color.WHITE, 1.0 if lit else 0.85))


## A dark button with a light edge and its arrow on a key, left of the word if it leads left.
## Its shapes are drawn in the screen's own pixels, so that they are sharp at every UI size.
func _draw_button(one: Dictionary, font: Font, big: float) -> void:
	var px := _tags.get_viewport().get_stretch_transform().get_scale().x
	var dot := px
	px *= big
	var gold: bool = hover == one.spot or one.get("news", false)
	var from: Vector2 = ((one.area as Rect2).position * dot).round()
	var size: Vector2 = ((one.area as Rect2).size * dot).round()
	var inset := roundf((BUTTON - KEY) * 0.5 * px)
	var side := size.y - inset * 2.0
	var pad := roundf(KEY_PAD * px)
	var key := Rect2(from + Vector2(pad if one.way == "left" else size.x - pad - side, inset), Vector2(side, side))
	_tags.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / dot)
	_draw_box(Rect2(from, size), Color(DARK, 0.86), size.y * 0.5, YOU if gold else Color(1, 1, 1, 0.6), 1.5 * px)
	_draw_box(key, Color(0.93, 0.94, 0.97), 5.0 * px)
	var way: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[one.way]
	var middle := key.get_center()
	var wide := way.orthogonal() * 5.5 * px
	var arrow := PackedVector2Array([middle + way * 4.0 * px, middle - way * 3.5 * px + wide, middle - way * 3.5 * px - wide])
	_tags.draw_colored_polygon(arrow, DARK)
	arrow.append(arrow[0])
	_tags.draw_polyline(arrow, DARK, 1.0, true)
	_tags.draw_set_transform(Vector2.ZERO)
	# Capitals are 0.72 of the type size high, and those should be in the middle.
	var word := from + Vector2((KEY_PAD * 2.0 + KEY if one.way == "left" else WORD_PAD) * px, roundf(size.y * 0.5 + SMALL * 0.36 * px))
	_tags.draw_string(font, word / dot, one.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(SMALL * big), YOU if gold else Color.WHITE)


func _draw_box(area: Rect2, color: Color, radius: float, edge := Color.WHITE, wide := 0.0) -> void:
	_box.bg_color = color
	_box.border_color = edge
	_box.set_border_width_all(roundi(wide))
	_box.set_corner_radius_all(roundi(radius))
	_tags.draw_style_box(_box, area)


## Where the middle of a name goes: on its thing if that can be seen on its side, and else to
## that edge. `half` is half of its size.
func _tag_spot(one: Dictionary, half: Vector2) -> Vector2:
	var size := _root.size
	var above := Vector2(size.x * 0.5, 50.0 + half.y)
	if one.at is String:
		var strip := _strip_area()
		if not strip.has_area():
			return above
		# In line with the small words, or under them where the screen is too narrow.
		var after := Vector2(strip.end.x + 22.0 + half.x, strip.end.y - 12.0)
		return after if after.x + half.x < size.x - RIM.x else Vector2(strip.position.x + half.x, strip.end.y + 10.0 + half.y)
	var at := (_still_spot(one.at) if one.get("still", false) else _screen_spot(one.at)) + Vector2(0, -5)
	if one.way == "":
		return at
	var inside := Rect2(half + Vector2(RIM.x, BELOW_STRIP), size - half * 2.0 - Vector2(RIM.x * 2.0, BELOW_STRIP + RIM.y))
	if one.get("here", false) and inside.has_point(at):
		return at
	var fits: bool = {"left": at.x < size.x * 0.5, "right": at.x > size.x * 0.5, "up": at.y < size.y * 0.6, "down": false}[one.way]
	if fits and inside.has_point(at):
		return at
	match one.way:
		"left":
			return Vector2(inside.position.x, clampf(at.y, size.y * 0.3, size.y * 0.7) if fits else size.y * 0.5)
		"right":
			return Vector2(inside.end.x, clampf(at.y, size.y * 0.3, size.y * 0.7) if fits else size.y * 0.5)
		"up":
			return above
	# Beside a note that reaches so far.
	var note := _note.get_rect() if _note else Rect2()
	var free := note.end.x + half.x + 12.0 if note.end.y > size.y - 70.0 and note.position.x < size.x * 0.5 else 0.0
	return Vector2(minf(maxf(size.x * 0.5, free), inside.end.x), inside.end.y)


## The spot whose name is under the mouse, or "".
func name_at(at: Vector2) -> String:
	for one in _names:
		if one.has("area") and one.way != "" and (one.area as Rect2).has_point(at):
			return one.spot
	return ""


func _process(delta: float) -> void:
	_shown = minf(_shown + delta * 6.0, 1.0) if _coming else 0.0
	_tags.modulate.a = _shown
	_tags.queue_redraw()
	_go_on(delta)
	if _camera:
		_place_hung()
	if _note == null or _camera == null:
		return
	_note.modulate.a = _shown
	_note.reset_size()
	var size := _note.size
	var full := _root.size
	var at := Vector2(EDGE if _side < 0 else full.x - EDGE - size.x, full.y - (64.0 if has_buttons() else 52.0) - size.y)
	if _at is Vector3:
		at = _still_spot(_at) - Vector2(0.0 if _side > 0 else size.x, size.y * 0.5)
	elif _at is Vector2:
		at = full * (_at as Vector2)
	at.x = clampf(at.x, EDGE, maxf(full.x - EDGE - size.x, EDGE))
	var top := NOTE_LOW - bar_saves if has_buttons() else 86.0
	at.y = clampf(at.y, top, maxf(full.y - maxf(46.0, tray.room()) - size.y, top))
	_note.position = at.round()
	var grow := Vector2(150, 110)
	var at_side: bool = _at is Vector2 and at.x > full.x * 0.5
	_shade.position = at - grow
	_shade.size = size + grow * 2.0
	_shade.modulate.a = 0.0 if at_side else _shown
	_side_shade.modulate.a = _shown if at_side else 0.0
	_side_shade.position = Vector2(at.x - 230.0, 0)
	_side_shade.size = Vector2(full.x - at.x + 230.0, full.y)
