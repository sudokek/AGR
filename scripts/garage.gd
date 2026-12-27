class_name Garage
extends Node3D
## Where the player picks the ship to race and gives it colors, and makes ships
## of their own from parts. The one shown is the one raced.

const SCENE := "res://scenes/garage.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const PARTS := {"body": "Body", "nose": "Nose", "cockpit": "Cockpit", "engine": "Engine", "mount": "Engine position", "wings": "Wings"}
const COLORS := {"main": "Main color", "accent": "Accent color", "flame": "Engine flame"}
## Under the colors, as there is no button for it.
const SAVES := "Colors save as you pick them."
const TURN_SPEED := 0.5
## Turned by hand, the ship stays that way for this long. Then it slowly gets back up to
## its own spin, over this many seconds. Seconds and radians.
const REST := 4.0
const SPIN_UP := 5.0
const BY_MOUSE := 0.008
const BY_STICK := 3.0
const MOST_TILT := 1.1
const FLAME_LENGTH := 2.6
const FACE := 256
## The color of a stat above and below the plain ship's.
const BETTER := Color(0.35, 1.0, 0.6)
const WORSE := Color(1.0, 0.45, 0.35)
const EVEN := Color(0.75, 0.85, 1.0)
const NOTICE := Color(1.0, 0.75, 0.35)
## How wide the advanced page is, and how far down it and the card start.
const WALL := 500.0
const WALL_TOP := 20.0
const CARD_TOP := 50.0
const EDGE := 60.0
## How far the camera looks past the ship. That puts it right of the list, and between
## the list and the advanced page while that is open. And how long the move takes.
const VIEW := -3.7
const VIEW_ADVANCED := -0.6
const SLIDE := 0.35

## Where Back leads: the multiplayer screen, when the garage was opened from there.
static var back_to := MENU_SCENE

## The id of the ship shown. While making a new one it is "".
var shown := ShipBuild.flying()
## The ship shown, as ShipBuild takes it, with the player's changes.
var ship := {}
## Whether its parts are being changed. Then nothing is kept until it is saved.
var building := false
var changed := false
var _title := Hud._label(56, HORIZONTAL_ALIGNMENT_LEFT)
var _picker := PickRow.new("Ship", 170)
var _rows := {}
var _name := LineEdit.new()
var _name_row := HBoxContainer.new()
var _pilot := PickRow.new("Pilot", 170)
## The player's racing number, the same in every ship.
var _number := PickRow.new("Number", 170)
var _note := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
var _create: Button
var _edit: Button
var _delete: Button
var _save: Button
## The face of whoever flies the ship shown, and their name once they have one.
var _face := Portraits.frame(FACE)
var _driver := Hud._label(20, HORIZONTAL_ALIGNMENT_CENTER)
## How the ship shown drives: a bar for each stat, and its points.
var _bars := {}
var _points := {}
## The same for the advanced page: the [?] of each stat, the box of lines under it, and
## the cells of every line by its key.
var _marks := {}
var _facts := {}
var _cells := {}
var _card := PanelContainer.new()
var _card_box := VBoxContainer.new()
var _parts_box := VBoxContainer.new()
## Under the stats: what a ship past +5 or -5 races with online.
var _online := Hud._label(14, HORIZONTAL_ALIGNMENT_LEFT)
## What a [?] or a line of the advanced page is about, and which one that is. It shows
## under the stats, or next to the line while the advanced page is open.
var _tip := PanelContainer.new()
var _tip_text := Hud._label(15, HORIZONTAL_ALIGNMENT_LEFT)
var _tip_of: Control
## Whether the advanced page is open, which is kept with the ships.
var advanced: bool = ShipBuild._read("advanced", false)
var _advanced_button := Button.new()
var _sliding: Tween
## The ship as it was before the part in the row that is lit was changed.
var _before := {}
var _before_slot := ""
## Where the highlight was before it went over to the stats.
var _left: Control
## While making a ship: the part whose row is lit up, which the note is about.
var _slot := "body"
## Which way the ship on show is turned, how fast it spins now and when it was last
## turned by hand.
var _yaw := 0.0
var _tilt := 0.0
var _spin := TURN_SPEED if Settings.of("garage_spin") else 0.0
var _rest := 0.0
var _held := false
var _spin_button := Button.new()

@onready var stand: Node3D = $Stand


func _ready() -> void:
	$Sun.shadow_enabled = Settings.of("shadows") > 0
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	$Ui.add_child(list)
	list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	list.offset_left = 60
	list.offset_right = 580
	list.grow_vertical = Control.GROW_DIRECTION_BOTH
	list.add_child(_title)
	_picker.stepped.connect(_on_ship_stepped)
	list.add_child(_picker)
	list.add_child(_name_row)
	var label := Hud._label(20, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = "Name"
	label.custom_minimum_size.x = 170
	_name_row.add_child(label)
	_name.max_length = 16
	_name.custom_minimum_size.y = 44
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_changed.connect(_on_name_changed)
	_name_row.add_child(_name)
	_pilot.stepped.connect(change.bind("pilot"))
	list.add_child(_pilot)
	_number.stepped.connect(func(by: int) -> void:
		ShipBuild.set_number(ShipBuild.number() + by)
		_number.value.text = ShipBuild.plate(ShipBuild.number())
		# On a server, the others see it right away.
		Net.tell_look())
	list.add_child(_number)
	for slot: String in PARTS.merged(COLORS):
		var row := PickRow.new(PARTS.get(slot, COLORS.get(slot)), 170)
		row.stepped.connect(change.bind(slot))
		if PARTS.has(slot):
			row.value.focus_entered.connect(_explain.bind(slot))
		list.add_child(row)
		_rows[slot] = row
	list.add_child(_note)
	_create = MenuKit.button(list, "Create a ship", create)
	_edit = MenuKit.button(list, "Change its parts", edit)
	_delete = MenuKit.button(list, "Delete ship", _ask_delete)
	_save = MenuKit.button(list, "Save ship", save)
	MenuKit.button(list, "Back", back)
	var hints := ButtonHints.new()
	hints.hints = [["change", "Change"], ["select", "Select"], ["back", "Back"], ["stats", "Stats"]]
	list.add_child(hints)
	_add_card()
	_add_turning()
	show_ship(shown)


## Shows a ship, which is also the one to race from now on.
func show_ship(id: String) -> void:
	shown = id
	building = false
	changed = false
	_before = {}
	_before_slot = ""
	ship = ShipBuild.choice_of(id)
	ShipBuild.fly(id)
	# On a server, the others see it right away.
	Net.tell_look()
	_refresh()
	_picker.value.grab_focus()


## Starts a new ship of the player's own.
func create() -> void:
	shown = ""
	ship = ShipBuild.START.merged({"ship": "custom"})
	ship.name = _free_name()
	edit()


## Opens the ship shown for changing its parts.
func edit() -> void:
	building = true
	_name.text = ship.name
	_before = ship.duplicate()
	_before_slot = ""
	_refresh()
	_rows.body.value.grab_focus()


static func _free_name() -> String:
	var taken := ShipBuild.ships().values().map(func(other: Dictionary) -> String: return other.name)
	var n := 1
	while "Ship %d" % n in taken:
		n += 1
	return "Ship %d" % n


## Steps a part, a color or the pilot. A color or pilot outside the parts page is kept
## right away.
func change(by: int, slot: String) -> void:
	var ids: Array = (Portraits.PILOTS if slot == "pilot" else ShipBuild.SLOTS[slot] if PARTS.has(slot) else ShipPaint.SLOTS[slot]).keys()
	if PARTS.has(slot) and building:
		# The advanced page compares with the ship as it was before this row was touched.
		if slot != _before_slot:
			_before = ship.duplicate()
			_before_slot = slot
		_slot = slot
	ship[slot] = ids[posmod(ids.find(ship[slot]) + by, ids.size())]
	if building:
		changed = true
		_refresh()
		return
	ShipBuild.paint(shown, ship)
	_refresh()
	_note.text = _note.text.replace(SAVES, "Pilot saved." if slot == "pilot" else "Colors saved.")
	_note.modulate = Color(0.45, 1.0, 0.6)


func save() -> void:
	if ship.name.strip_edges() == "":
		ship.name = _free_name()
	var kept := ship.duplicate()
	kept.erase("ship")
	show_ship(ShipBuild.save_ship(kept, shown))


## Out of the parts page, or else to the menu.
func back() -> void:
	if not building:
		get_tree().change_scene_to_file(back_to)
	elif not changed:
		show_ship(ShipBuild.flying())
	else:
		AskBox.ask(self, "Save %s first?" % ship.name, [
			["Save", save],
			["Don't save", func() -> void: show_ship(ShipBuild.flying())],
			["Keep editing", func() -> void: pass]])


func _exit_tree() -> void:
	back_to = MENU_SCENE


func _on_ship_stepped(by: int) -> void:
	var ids := ShipBuild.everything()
	show_ship(ids[posmod(ids.find(shown) + by, ids.size())])


func _on_name_changed(text: String) -> void:
	ship.name = text
	changed = true


func _ask_delete() -> void:
	AskBox.ask(self, "Delete %s?" % ship.name, [["Delete", _delete_shown], ["Keep it", func() -> void: pass]])


func _delete_shown() -> void:
	ShipBuild.delete_ship(shown)
	show_ship(ShipBuild.flying())


func _refresh() -> void:
	var own: bool = ship.ship == "custom"
	_title.text = "GARAGE" if not building else "NEW SHIP" if shown == "" else "CHANGE SHIP"
	_picker.visible = not building
	_picker.value.text = ship.name
	_name_row.visible = building
	_pilot.visible = own
	for slot: String in PARTS:
		_rows[slot].visible = building
		if building:
			_rows[slot].value.text = ShipBuild.SLOTS[slot][ship[slot]].name
	for slot: String in COLORS:
		var picked: Array = ShipPaint.SLOTS[slot][ship[slot]]
		_rows[slot].value.text = picked[0]
		_rows[slot].swatch(picked[1], ship[slot] != ShipPaint.OWN)
	var ids := ShipBuild.everything()
	_note.text = "Ship %d of %d. You race the one shown.\n%s" % [ids.find(shown) + 1, ids.size(), SAVES]
	_note.modulate = Color.WHITE
	if building:
		_explain(_slot)
	_show_stats()
	_create.visible = not building
	_edit.visible = own and not building
	_delete.visible = own and not building
	_save.visible = building
	_face.texture = Portraits.in_ship(ship)
	_pilot.value.text = Portraits.PILOTS[Portraits.pilot_of(ship)]
	_number.value.text = ShipBuild.plate(ShipBuild.number())
	_driver.text = "" if own else str(Pilot.file().ships.get(shown, {}).get("driver", ""))
	_show_model()
	_show_mode()


## Says what the part picked in a row does to the ship.
func _explain(slot: String) -> void:
	_slot = slot
	if building:
		if slot != _before_slot:
			_before = ship.duplicate()
			_before_slot = slot
			_show_stats()
		_note.text = "%s: %s" % [ShipBuild.SLOTS[slot][ship[slot]].name, ShipTune.words(ShipTune.part(slot, ship[slot]))]


## The card in the corner the ship never reaches: who flies it and how it drives. With
## the advanced page open it is a wall of figures instead.
func _add_card() -> void:
	$Ui.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_theme_constant_override("separation", 1)
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_box)
	_face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_box.add_child(_face)
	_card_box.add_child(_driver)
	var shows := ShipTune.STATS.merged({"weight": "Weight"})
	for stat: String in shows:
		_add_stat(stat, shows[stat])
	_parts_box.add_theme_constant_override("separation", -2)
	_parts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(_parts_box)
	for label: Label in [_online, _tip_text]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_online.modulate = NOTICE
	_card_box.add_child(_online)
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", _box(Color(0.05, 0.06, 0.1, 0.96), 10.0))
	_tip_text.custom_minimum_size.x = 340
	_tip.add_child(_tip_text)
	$Ui.add_child(_tip)


static func _box(color: Color, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(padding)
	box.set_corner_radius_all(4)
	return box


## A stat's own line with its [?], and under it the lines the advanced page has for it.
func _add_stat(stat: String, title: String) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(head)
	var mark := Button.new()
	mark.text = "?"
	mark.custom_minimum_size = Vector2(22, 22)
	mark.add_theme_font_size_override("font_size", 14)
	mark.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.14), 0.0))
	for state: String in ["hover", "pressed", "focus"]:
		mark.add_theme_stylebox_override(state, _box(Color(0.25, 0.75, 1.0, 0.55), 0.0))
	_point_at(mark, func() -> String: return ShipFacts.about(stat, ShipTune.points_of(ship)))
	head.add_child(mark)
	_marks[stat] = mark
	var titled := Hud._label(17, HORIZONTAL_ALIGNMENT_LEFT)
	titled.text = title
	titled.custom_minimum_size.x = 112
	head.add_child(titled)
	var bar := ProgressBar.new()
	bar.max_value = ShipTune.FURTHEST * 2.0 + 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(60, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	head.add_child(bar)
	_bars[stat] = bar
	_points[stat] = Hud._label(17, HORIZONTAL_ALIGNMENT_RIGHT)
	_points[stat].custom_minimum_size.x = 30
	head.add_child(_points[stat])
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(lines)
	_facts[stat] = lines
	for line: Array in ShipFacts.LINES:
		if line[0] == stat:
			lines.add_child(_fact_row(line, lines.get_child_count() % 2 == 0))


## A line of the advanced page: its name, the figure before and after the part that was
## just changed, and how far that is from the plain ship's.
func _fact_row(line: Array, shaded: bool) -> Button:
	var row := Button.new()
	row.custom_minimum_size.y = 20
	row.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.05 if shaded else 0.0), 0.0))
	for state: String in ["hover", "pressed", "focus"]:
		row.add_theme_stylebox_override(state, _box(Color(0.25, 0.75, 1.0, 0.25), 0.0))
	_point_at(row, func() -> String: return ShipFacts.tip(line))
	var cells := HBoxContainer.new()
	row.add_child(cells)
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.offset_left = 28
	cells.offset_right = -4
	cells.add_theme_constant_override("separation", 6)
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var made := {}
	for cell: Array in [["title", 0, HORIZONTAL_ALIGNMENT_LEFT], ["before", 52, HORIZONTAL_ALIGNMENT_RIGHT], ["arrow", 12, HORIZONTAL_ALIGNMENT_CENTER], ["after", 100, HORIZONTAL_ALIGNMENT_RIGHT], ["share", 48, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var label := Hud._label(14, cell[2])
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


## What `at` is about shows for as long as the mouse or the highlight is on it.
func _point_at(at: Button, text: Callable) -> void:
	for comes: Signal in [at.mouse_entered, at.focus_entered]:
		comes.connect(_say.bind(at, text))
	for goes: Signal in [at.mouse_exited, at.focus_exited]:
		goes.connect(_hush.bind(at))


func _say(at: Button, text: Callable) -> void:
	_tip_of = at
	_tip_text.text = text.call()
	_tip.visible = true
	_tip.size = Vector2.ZERO


func _hush(at: Button) -> void:
	if _tip_of == at and not at.has_focus() and not at.is_hovered():
		_tip_of = null
		_tip.visible = false


## Next to its line on the advanced page, and otherwise under the stats.
func _place_tip() -> void:
	var lowest := maxf(get_viewport().get_visible_rect().size.y - _tip.size.y - 10.0, 10.0)
	if advanced:
		_tip.global_position = Vector2(_card.global_position.x - _tip.size.x - 10.0, clampf(_tip_of.global_position.y - 8.0, 10.0, lowest))
	else:
		_tip.global_position = Vector2(_card.global_position.x + _card.size.x - _tip.size.x, minf(_card.global_position.y + _card.size.y + 8.0, lowest))


## The card is as small as what is on it, and grows to the left and down from its corner.
func _fit_card() -> void:
	_card.offset_top = WALL_TOP if advanced else CARD_TOP
	_card.offset_bottom = _card.offset_top
	_card.offset_right = -EDGE
	_card.offset_left = -EDGE


static func _signed(n: int) -> String:
	return "%+d" % n if n else "0"


func _show_stats() -> void:
	var now := ShipTune.points_of(ship)
	var was := ShipTune.points_of(_before) if building and not _before.is_empty() else now
	var figures := ShipFacts.of(now)
	var figures_was := ShipFacts.of(was)
	var plain := ShipFacts.of({})
	_online.text = ShipFacts.in_bounds_words(now)
	_online.visible = _online.text != ""
	now.weight = ShipTune.weight_of(now)
	was.weight = ShipTune.weight_of(was)
	for stat: String in now:
		var n: int = now[stat]
		var b: int = was[stat] if advanced else n
		# Being heavy is no better or worse than being light.
		var color := EVEN if n == 0 or stat == "weight" else BETTER if n > 0 else WORSE
		_bars[stat].value = ShipTune.FURTHEST + 1.0 + n
		_bars[stat].get_theme_stylebox("fill").bg_color = color
		_points[stat].text = _signed(n) if n == b else "%s > %s" % [_signed(b), _signed(n)]
		_points[stat].modulate = color if n == b or stat == "weight" else BETTER if n > b else WORSE
	for line: Array in ShipFacts.LINES:
		var cells: Dictionary = _cells[line[1]]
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
	_show_parts()
	_fit_card.call_deferred()


## The parts of a ship of the player's own, each with what it gives.
func _show_parts() -> void:
	for old in _parts_box.get_children():
		_parts_box.remove_child(old)
		old.queue_free()
	if ship.ship != "custom":
		return
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_parts_box.add_child(gap)
	for slot: String in PARTS:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_parts_box.add_child(line)
		var lit: bool = building and slot == _before_slot and _before.get(slot) != ship[slot]
		for text: String in ["%s: %s" % [PARTS[slot], ShipBuild.SLOTS[slot][ship[slot]].name], ShipTune.words(ShipTune.part(slot, ship[slot]))]:
			var label := Hud._label(13, HORIZONTAL_ALIGNMENT_RIGHT if line.get_child_count() else HORIZONTAL_ALIGNMENT_LEFT)
			label.text = text
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.modulate = Color.WHITE if lit else Color(EVEN, 0.8)
			line.add_child(label)


## Opens or shuts the advanced page. The ship moves over to make room for it.
func _set_advanced(now: bool) -> void:
	advanced = now
	ShipBuild._write("advanced", now)
	_show_mode(SLIDE)
	_show_stats()


func _show_mode(slide := 0.0) -> void:
	_face.visible = not advanced
	_driver.visible = not advanced and _driver.text != ""
	for lines: Control in _facts.values():
		lines.visible = advanced
	_parts_box.visible = advanced
	_tip.visible = false
	_tip_of = null
	_card.add_theme_stylebox_override("panel", _box(Color(0.03, 0.04, 0.08, 0.86), 12.0) if advanced else StyleBoxEmpty.new())
	_card_box.custom_minimum_size.x = WALL - 24.0 if advanced else float(FACE)
	_advanced_button.text = "Advanced: On" if advanced else "Advanced: Off"
	_fit_card.call_deferred()
	if _sliding:
		_sliding.kill()
	var to := VIEW_ADVANCED if advanced else VIEW
	if slide > 0.0:
		_sliding = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_sliding.tween_property($Camera, "h_offset", to, slide)
	else:
		$Camera.h_offset = to


func _show_model() -> void:
	for old in stand.get_children():
		stand.remove_child(old)
		old.queue_free()
	var model := ShipBuild.model(ship)
	for flame in ShipBuild.flames(ship):
		flame.scale.y = FLAME_LENGTH
		model.add_child(flame)
	# It turns around its own middle.
	model.position.z = -model.get_child(0).mesh.get_aabb().get_center().z
	stand.add_child(model)


## The corner that says how to turn the ship, with the buttons that open the advanced
## page and lock the spin.
func _add_turning() -> void:
	var corner := HBoxContainer.new()
	$Ui.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -EDGE
	corner.offset_bottom = -40
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.add_theme_constant_override("separation", 12)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var how := Hud._label(18, HORIZONTAL_ALIGNMENT_RIGHT)
	how.text = "Drag to turn the ship"
	corner.add_child(how)
	var turn := ButtonHints.new()
	turn.hints = [["look", "Turn the ship"]]
	corner.add_child(turn)
	var show_how := func() -> void:
		how.visible = Prompts.style == "keys"
		turn.visible = not how.visible
	Prompts.device_changed.connect(show_how)
	show_how.call()
	for pair: Array in [["advanced", _advanced_button, func() -> void: _set_advanced(not advanced)], ["view", _spin_button, _lock_spin]]:
		var hint := ButtonHints.new()
		hint.hints = [[pair[0], ""]]
		corner.add_child(hint)
		var button: Button = pair[1]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(150 if pair[0] == "advanced" else 120, 40)
		button.pressed.connect(pair[2])
		corner.add_child(button)
	_name_spin()


func _name_spin() -> void:
	_spin_button.text = "Spin: On" if Settings.of("garage_spin") else "Spin: Off"


func _lock_spin() -> void:
	Settings.set_value("garage_spin", not Settings.of("garage_spin"))
	_spin = 0.0
	_rest = 0.0
	_name_spin()


func _turn(by: Vector2) -> void:
	_yaw += by.x
	_tilt = clampf(_tilt + by.y, -MOST_TILT, MOST_TILT)
	_spin = 0.0
	_rest = REST


func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick:
		_turn(stick * BY_STICK * delta)
	if _held:
		_rest = REST
	_rest = maxf(_rest - delta, 0.0)
	if Settings.of("garage_spin") and _rest <= 0.0:
		_spin = move_toward(_spin, TURN_SPEED, TURN_SPEED / SPIN_UP * delta)
		_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-_spin * 2.0 * delta))
	_yaw += _spin * delta
	if _tip.visible and _tip_of:
		_place_tip()
	stand.basis = Basis(Vector3.RIGHT, _tilt) * Basis(Vector3.UP, _yaw)


func _unhandled_input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	if event.is_action_pressed("ui_cancel"):
		# From the stats, back to the list first.
		if _in_stats():
			_to_stats()
		else:
			back()
	elif event.is_action_pressed("change_view"):
		_lock_spin()
	elif pad and pad.pressed and pad.button_index == JOY_BUTTON_Y and not AskBox.showing:
		_set_advanced(not advanced)
	elif pad and pad.pressed and pad.button_index == JOY_BUTTON_X and not AskBox.showing:
		_to_stats()
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_held = event.pressed
	elif event is InputEventMouseMotion and _held:
		_turn(event.relative * BY_MOUSE)


func _input(event: InputEvent) -> void:
	# Let go over a button, too.
	if event is InputEventMouseButton and not event.pressed:
		_held = false
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_TAB and not AskBox.showing:
		_to_stats()
		get_viewport().set_input_as_handled()
		return
	MenuKit.rescue(event, self, _rows.body.value if building else _picker.value)


func _in_stats() -> bool:
	var lit := get_viewport().gui_get_focus_owner()
	return lit != null and _card.is_ancestor_of(lit)


## Moves the highlight over to the stats, or back to where it was.
func _to_stats() -> void:
	if not _in_stats():
		_left = get_viewport().gui_get_focus_owner()
		_marks.speed.grab_focus()
	elif is_instance_valid(_left) and _left.is_visible_in_tree():
		_left.grab_focus()
	else:
		(_rows.body.value if building else _picker.value).grab_focus()
