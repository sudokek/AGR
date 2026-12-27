class_name GarageArcadeStats
extends PanelContainer
## How a ship drives, beside the ship: a line for each stat with its points, and what a point of
## it does behind its [?]. The advanced page opens it up to a wall of figures, with what the part
## in hand changes. It stands in a note (put_in) or, while the advanced page is open, on a layer
## of its own along the right side. Whoever has the buttons lends them to it, see `reading`.

## Points of a stat above and below what it was, or above and below the plain ship's.
const BETTER := GarageNotes.GOOD
const WORSE := GarageNotes.BAD
const EVEN := Color(0.75, 0.85, 1.0)
const NOTICE := Color(1.0, 0.75, 0.35)
const SOFT := GarageNotes.SOFT
## How wide the advanced page is, and how much room it leaves around it.
const WALL := 500.0
const ROOM := 20.0
const HEAD := 18
const FACT := 15
const BAR := Vector2(150, 20)
const TIP_WIDE := 340.0
## The key for the advanced page, where the controller has its upper button.
const KEY := KEY_E

## The advanced page was opened or shut.
signal turned_over

## Whether the advanced page is open, which is kept with the ships.
var advanced: bool = ShipBuild._read("advanced", false)
## Whether the highlight is on a [?] or a line, instead of on the ship.
var reading := false
## How much of the screen something else takes from below (px at 900 lines).
var low := 0.0
var _ship := {}
var _before := {}
var _box := VBoxContainer.new()
var _layer := CanvasLayer.new()
var _bars := {}
var _points := {}
var _facts := {}
var _cells := {}
var _parts := VBoxContainer.new()
## What a ship past +5 or -5 races with online.
var _online := Hud._label(FACT, HORIZONTAL_ALIGNMENT_LEFT)
var _buttons := HBoxContainer.new()
## Everything there is to read about, from the top: {node, text}. The node lights up.
var _marks: Array[Dictionary] = []
var _at := 0
var _tip := PanelContainer.new()
var _tip_text := Hud._label(16, HORIZONTAL_ALIGNMENT_LEFT)
var _tip_of: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 1)
	add_child(_box)
	var shows := ShipTune.STATS.merged({"weight": "Weight"})
	for stat: String in shows:
		_add_stat(stat, shows[stat])
	_parts.add_theme_constant_override("separation", -2)
	_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_parts)
	_online.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_online.modulate = NOTICE
	_box.add_child(_online)
	_buttons.add_theme_constant_override("separation", 22)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_buttons)
	# It lies over everything and isn't lined up with the rest.
	_tip.top_level = true
	_tip.z_index = 5
	_tip.hide()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", Garage._box(Color(0.05, 0.06, 0.1, 0.96), 10.0))
	_tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_text.custom_minimum_size.x = TIP_WIDE
	_tip.add_child(_tip_text)
	add_child(_tip)


func _ready() -> void:
	Prompts.device_changed.connect(_show_buttons)
	_show_buttons()


## One for a place, which may be any node.
static func make(place: Node) -> GarageArcadeStats:
	var made := GarageArcadeStats.new()
	made._layer.layer = 2
	place.add_child(made._layer)
	made._move_to(made._layer)
	made.hide()
	return made


func _move_to(parent: Node) -> void:
	if get_parent():
		get_parent().remove_child(self)
	parent.add_child(self)


## Puts it into a note, or on its own layer while the advanced page is open. Call this or
## put_away() each time a note is written, or it goes away along with the last one.
func put_in(note: Node) -> void:
	_move_to(_layer if advanced else note)
	show()
	add_theme_stylebox_override("panel", Garage._box(Color(0.03, 0.04, 0.08, 0.86), 12.0) if advanced else StyleBoxEmpty.new())
	custom_minimum_size.x = WALL if advanced else 0.0
	scale = Vector2.ONE
	for lines: Control in _facts.values():
		lines.visible = advanced
	_parts.visible = advanced
	_online.custom_minimum_size.x = 0.0 if advanced else 400.0
	_say_again()


## Takes it out of sight, such as while the player is at the paint.
func put_away() -> void:
	stop_reading()
	_move_to(_layer)
	hide()


# --- What it shows ---

## The stats of a ship, and with `before` how that ship was before what is looked at.
func show_ship(ship: Dictionary, before := {}) -> void:
	_ship = ship
	_before = before if before else ship
	var now := ShipTune.points_of(ship)
	var was := ShipTune.points_of(_before)
	_online.text = ShipFacts.in_bounds_words(now)
	_online.visible = _online.text != ""
	_show_figures(now, was)
	now.weight = ShipTune.weight_of(now)
	was.weight = ShipTune.weight_of(was)
	for stat: String in now:
		var n: int = now[stat]
		var b: int = was[stat]
		# Being heavy is no better or worse than being light.
		var color := EVEN if stat == "weight" and n != b else BETTER if n > b else WORSE if n < b else SOFT
		var cells: Dictionary = _points[stat]
		cells.title.modulate = Color.WHITE if n != b else SOFT
		cells.before.text = _signed(b)
		cells.arrow.text = ">" if n != b else ""
		cells.after.text = _signed(n) if n != b else ""
		cells.after.modulate = color
		_bars[stat].set_meta("points", Vector2i(b, n))
		_bars[stat].set_meta("color", color)
		_bars[stat].queue_redraw()
	_show_parts()
	_say_again()


static func _signed(n: int) -> String:
	return "%+d" % n if n else "0"


func _show_figures(now: Dictionary, was: Dictionary) -> void:
	if not advanced:
		return
	var figures := ShipFacts.of(now)
	var figures_was := ShipFacts.of(was)
	var plain := ShipFacts.of({})
	for line: Array in ShipFacts.LINES:
		var cells: Dictionary = _cells[line[1]]
		if line[1] == "kg":
			_show_weight(cells)
			continue
		var value: float = figures[line[1]]
		var before := ShipFacts.written(line, figures_was[line[1]], false)
		var differs := before != ShipFacts.written(line, value, false)
		cells.before.text = before if differs else ""
		cells.arrow.text = ">" if differs else ""
		cells.after.text = ShipFacts.written(line, value)
		cells.after.modulate = Color.WHITE if not differs else BETTER if (value - figures_was[line[1]]) * line[5] > 0.0 else WORSE
		var share := roundi((value / plain[line[1]] - 1.0) * 100.0)
		cells.share.text = "%+d%%" % share if share else "0%"
		cells.share.modulate = Color(EVEN, 0.45) if share == 0 else BETTER if share * line[5] > 0 else WORSE


## What the whole ship weighs, which is neither good nor bad, and there is no plain ship to go by.
func _show_weight(cells: Dictionary) -> void:
	var kg := ShipWeight.of(_ship)
	var kg_was := ShipWeight.of(_before)
	var before := ShipWeight.written(kg_was, false, kg)
	var differs := before != ShipWeight.written(kg, false)
	cells.before.text = before if differs else ""
	cells.arrow.text = ">" if differs else ""
	cells.after.text = ShipWeight.written(kg)
	cells.after.modulate = EVEN if differs else Color.WHITE


## The parts of a ship of the player's own, each with what it gives.
func _show_parts() -> void:
	for old in _parts.get_children():
		_parts.remove_child(old)
		old.queue_free()
	if GarageShip.is_ready_made(_ship) or not advanced:
		return
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_parts.add_child(gap)
	for slot: String in ShipBuild.SLOTS:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_parts.add_child(line)
		for words: String in ["%s: %s" % [Garage.PARTS[slot], ShipBuild.SLOTS[slot][_ship[slot]].name], ShipTune.words(ShipTune.part(slot, _ship[slot]))]:
			var label := Hud._label(FACT, HORIZONTAL_ALIGNMENT_RIGHT if line.get_child_count() else HORIZONTAL_ALIGNMENT_LEFT)
			label.text = words
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.modulate = Color.WHITE if _before[slot] != _ship[slot] else Color(EVEN, 0.8)
			line.add_child(label)


# --- How it is put together ---

func _add_stat(stat: String, title: String) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(head)
	var mark := Button.new()
	mark.text = "?"
	mark.custom_minimum_size = Vector2(22, 22)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_font_size_override("font_size", FACT)
	_light(mark, Color(1, 1, 1, 0.14), Color(0.25, 0.75, 1.0, 0.55), func() -> String: return ShipFacts.about(stat, ShipTune.points_of(_ship)))
	head.add_child(mark)
	var bar := Control.new()
	bar.custom_minimum_size = BAR
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(_draw_bar.bind(bar))
	_bars[stat] = bar
	_points[stat] = {}
	for cell: Array in [["title", 118, HORIZONTAL_ALIGNMENT_LEFT], ["before", 28, HORIZONTAL_ALIGNMENT_RIGHT], ["arrow", 12, HORIZONTAL_ALIGNMENT_CENTER], ["after", 28, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var label := Hud._label(HEAD, cell[2])
		label.custom_minimum_size.x = cell[1]
		label.add_theme_constant_override("outline_size", 6)
		label.modulate = SOFT
		head.add_child(label)
		_points[stat][cell[0]] = label
		if cell[0] == "title":
			label.text = title
			head.add_child(bar)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(lines)
	_facts[stat] = lines
	for line: Array in ShipFacts.LINES:
		if line[0] == stat:
			lines.add_child(_fact_row(line, lines.get_child_count() % 2 == 0))


## From the middle, with a mark where it was before.
func _draw_bar(bar: Control) -> void:
	var points: Vector2i = bar.get_meta("points", Vector2i.ZERO)
	var most := ShipTune.FURTHEST
	var from := 75.0 + clampi(points.x, -most, most) * 72.0 / most
	var till := 75.0 + clampi(points.y, -most, most) * 72.0 / most
	var changes := points.x != points.y
	bar.draw_rect(Rect2(3, 9, 144, 4), Color(1, 1, 1, 0.16))
	bar.draw_rect(Rect2(minf(75.0, till), 7, absf(till - 75.0), 8), bar.get_meta("color", SOFT) if changes else Color(1, 1, 1, 0.55))
	if changes:
		bar.draw_rect(Rect2(from - 1.5, 3, 3, 16), Color(1, 1, 1, 0.95))
	bar.draw_rect(Rect2(74, 5, 2, 12), Color(1, 1, 1, 0.5))


## A line of the advanced page: its name, the figure before and after the part in hand, and
## how far that is from the plain ship's.
func _fact_row(line: Array, shaded: bool) -> Button:
	var row := Button.new()
	row.custom_minimum_size.y = 20
	_light(row, Color(1, 1, 1, 0.05 if shaded else 0.0), Color(0.25, 0.75, 1.0, 0.25), func() -> String: return ShipFacts.tip(line))
	var cells := HBoxContainer.new()
	row.add_child(cells)
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.offset_left = 28
	cells.offset_right = -4
	cells.add_theme_constant_override("separation", 6)
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var made := {}
	for cell: Array in [["title", 0, HORIZONTAL_ALIGNMENT_LEFT], ["before", 52, HORIZONTAL_ALIGNMENT_RIGHT], ["arrow", 12, HORIZONTAL_ALIGNMENT_CENTER], ["after", 104, HORIZONTAL_ALIGNMENT_RIGHT], ["share", 48, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var label := Hud._label(FACT, cell[2])
		label.custom_minimum_size.x = cell[1]
		if cell[1] == 0:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.clip_text = true
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cells.add_child(label)
		made[cell[0]] = label
	made.title.text = line[2]
	_cells[line[1]] = made
	return row


## Makes something light up and say its words while the mouse or the highlight is on it.
func _light(at: Button, plain: Color, lit: Color, words: Callable) -> void:
	at.focus_mode = Control.FOCUS_NONE
	at.add_theme_stylebox_override("normal", Garage._box(plain, 0.0))
	for state: String in ["hover", "pressed"]:
		at.add_theme_stylebox_override(state, Garage._box(lit, 0.0))
	at.set_meta("plain", at.get_theme_stylebox("normal"))
	at.set_meta("lit", at.get_theme_stylebox("hover"))
	_marks.append({"node": at, "text": words})
	at.mouse_entered.connect(func() -> void:
		stop_reading()
		_say(at))
	at.mouse_exited.connect(func() -> void:
		if not reading:
			_hush())


# --- Reading it ---

func toggle_reading() -> void:
	if reading:
		stop_reading()
		return
	reading = true
	_at = 0
	_say_again()


func stop_reading() -> void:
	reading = false
	_hush()


## Up and down through what there is to read. Left leads back to the ship.
func step(way: Vector2i) -> void:
	if way.x < 0:
		stop_reading()
	if way.y == 0:
		return
	var next := _at + way.y
	while next >= 0 and next < _marks.size() and not (_marks[next].node as Button).is_visible_in_tree():
		next += way.y
	if next >= 0 and next < _marks.size():
		_at = next
		_say_again()


## The same line again, after it was moved or shows another ship.
func _say_again() -> void:
	if reading:
		# A line of the advanced page is gone once that is shut.
		while _at > 0 and not advanced and (_marks[_at].node as Button).text != "?":
			_at -= 1
		_say(_marks[_at].node)
	elif _tip_of and _tip_of.is_visible_in_tree():
		_say(_tip_of)
	else:
		_hush()


func _say(at: Button) -> void:
	_hush()
	_tip_of = at
	if reading:
		at.add_theme_stylebox_override("normal", at.get_meta("lit"))
	_tip_text.text = _marks[_marks.find_custom(func(one: Dictionary) -> bool: return one.node == at)].text.call()
	_tip.show()
	_tip.reset_size()


func _hush() -> void:
	if _tip_of:
		_tip_of.add_theme_stylebox_override("normal", _tip_of.get_meta("plain"))
	_tip_of = null
	_tip.hide()


## Where a name goes so that it ends left of the advanced page, this far below the middle of the
## screen. As in Garage.in_view().
func next_to(words: String, pose: Dictionary, down: float) -> Vector3:
	var full := get_viewport_rect().size
	var long := _buttons.get_theme_default_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, GarageNotes.SMALL).x
	return Garage.in_view(pose, (_left_edge() - long * 0.5 - 38.0 - full.x * 0.5) / full.y, down)


## The advanced page is as small as it takes to fit, where the menus are set very big.
func _fitting() -> float:
	return minf(1.0, (get_viewport_rect().size.y - ROOM * 2.0 - low) / maxf(get_combined_minimum_size().y, 1.0))


func _left_edge() -> float:
	return get_viewport_rect().size.x - GarageNotes.EDGE - WALL * _fitting()


func _process(_delta: float) -> void:
	var full := get_viewport_rect().size
	if advanced:
		reset_size()
		scale = Vector2.ONE * _fitting()
		position = Vector2(_left_edge(), ROOM)
	if _tip.visible and _tip_of:
		_tip.scale = Vector2.ONE * minf(1.0, (full.y - ROOM * 2.0) / maxf(_tip.size.y, 1.0))
		var line := _tip_of.global_position
		_tip.global_position = Vector2(maxf(global_position.x - _tip.size.x * _tip.scale.x - 12.0, 8.0), clampf(line.y - 8.0, 10.0, maxf(full.y - _tip.size.y * _tip.scale.y - 10.0, 10.0)))


# --- Its two buttons ---

func _show_buttons() -> void:
	for old in _buttons.get_children():
		_buttons.remove_child(old)
		old.queue_free()
	_add_button(Prompts.icons("stats"), "Stats", toggle_reading)
	_add_button(Prompts.icons("advanced") if Prompts.style != "keys" else [Prompts.picture("k%d" % KEY)], "Advanced: on" if advanced else "Advanced: off", turn_over)


## An icon with words, in the size of small print, that can be clicked too.
func _add_button(icons: Array, words: String, does: Callable) -> void:
	_buttons.add_child(small_button(icons, words, does))


static func small_button(icons: Array, words: String, does := Callable()) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", 6)
	for icon: Variant in icons:
		if icon is Texture2D:
			var picture := TextureRect.new()
			picture.texture = icon
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size = Vector2(32, 32)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			made.add_child(picture)
	var label := Hud._label(HEAD, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = words
	label.modulate = Color(1, 1, 1, 0.85)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.add_child(label)
	if does.is_valid():
		made.mouse_filter = Control.MOUSE_FILTER_STOP
		made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		made.mouse_entered.connect(func() -> void: label.modulate = GarageNotes.YOU)
		made.mouse_exited.connect(func() -> void: label.modulate = Color(1, 1, 1, 0.85))
		made.gui_input.connect(func(event: InputEvent) -> void:
			var button := event as InputEventMouseButton
			if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
				does.call())
	else:
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## Opens or shuts the advanced page.
func turn_over() -> void:
	advanced = not advanced
	ShipBuild._write("advanced", advanced)
	_show_buttons()
	turned_over.emit()


func _unhandled_input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	var wanted := pad and pad.pressed and pad.button_index == JOY_BUTTON_Y or key and key.pressed and not key.echo and key.physical_keycode == KEY
	if wanted and is_visible_in_tree() and not AskBox.showing and not get_viewport().gui_get_focus_owner() is LineEdit:
		turn_over()
		get_viewport().set_input_as_handled()
