extends Node3D
## Where the player picks the ship to race and gives it colors, and makes ships
## of their own from parts. The one shown is the one raced.

const MENU_SCENE := "res://scenes/menu.tscn"
const PARTS := {"body": "Body", "nose": "Nose", "cockpit": "Cockpit", "engine": "Engine", "mount": "Engine position", "wings": "Wings"}
const COLORS := {"main": "Main color", "accent": "Accent color", "flame": "Engine flame"}
## Under the colors, as there is no button for it.
const SAVES := "Colors save as you pick them."
const TURN_SPEED := 0.5
const FLAME_LENGTH := 1.6
const FACE := 256
## The color of a stat above and below the plain ship's.
const BETTER := Color(0.35, 1.0, 0.6)
const WORSE := Color(1.0, 0.45, 0.35)
const EVEN := Color(0.75, 0.85, 1.0)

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
## While making a ship: the part whose row is lit up, which the note is about.
var _slot := "body"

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
	hints.hints = [["change", "Change"], ["select", "Select"], ["back", "Back"]]
	list.add_child(hints)
	var card := VBoxContainer.new()
	$Ui.add_child(card)
	# In the corner the ship never reaches.
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	card.offset_left = -60 - FACE
	card.offset_right = -60
	card.offset_top = 50
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_face)
	card.add_child(_driver)
	_add_bars(card)
	show_ship(shown)


## Shows a ship, which is also the one to race from now on.
func show_ship(id: String) -> void:
	shown = id
	building = false
	changed = false
	ship = ShipBuild.choice_of(id)
	ShipBuild.fly(id)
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
	_refresh()
	_rows.body.value.grab_focus()


static func _free_name() -> String:
	var taken := ShipBuild.ships().values().map(func(other: Dictionary) -> String: return other.name)
	var n := 1
	while "Ship %d" % n in taken:
		n += 1
	return "Ship %d" % n


## Steps a part or a color. A color outside the parts page is kept right away.
func change(by: int, slot: String) -> void:
	var ids: Array = (ShipBuild.SLOTS[slot] if PARTS.has(slot) else ShipPaint.SLOTS[slot]).keys()
	ship[slot] = ids[posmod(ids.find(ship[slot]) + by, ids.size())]
	if building:
		changed = true
		_refresh()
		return
	ShipBuild.paint(shown, ship)
	_refresh()
	_note.text = _note.text.replace(SAVES, "Colors saved.")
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
		get_tree().change_scene_to_file(MENU_SCENE)
	elif not changed:
		show_ship(ShipBuild.flying())
	else:
		AskBox.ask(self, "Save %s first?" % ship.name, [
			["Save", save],
			["Don't save", func() -> void: show_ship(ShipBuild.flying())],
			["Keep editing", func() -> void: pass]])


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
	_face.texture = Portraits.of(Portraits.MASKED if own else shown)
	_driver.text = "" if own else str(Pilot.file().ships.get(shown, {}).get("driver", ""))
	_driver.visible = _driver.text != ""
	_show_model()


## Says what the part picked in a row does to the ship.
func _explain(slot: String) -> void:
	_slot = slot
	if building:
		_note.text = "%s: %s" % [ShipBuild.SLOTS[slot][ship[slot]].name, ShipTune.words(ShipTune.part(slot, ship[slot]))]


func _add_bars(card: Control) -> void:
	var table := GridContainer.new()
	table.columns = 3
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.add_theme_constant_override("h_separation", 8)
	card.add_child(table)
	for stat: String in ShipTune.STATS:
		var title := Hud._label(17, HORIZONTAL_ALIGNMENT_LEFT)
		title.text = ShipTune.STATS[stat]
		table.add_child(title)
		var bar := ProgressBar.new()
		bar.max_value = ShipTune.MOST * 2.0 + 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(104, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
		table.add_child(bar)
		_bars[stat] = bar
		_points[stat] = Hud._label(17, HORIZONTAL_ALIGNMENT_RIGHT)
		_points[stat].custom_minimum_size.x = 26
		table.add_child(_points[stat])


func _show_stats() -> void:
	var points := ShipTune.points_of(ship)
	for stat: String in points:
		var n: int = points[stat]
		var color := BETTER if n > 0 else WORSE if n < 0 else EVEN
		_bars[stat].value = ShipTune.MOST + 1.0 + n
		_bars[stat].get_theme_stylebox("fill").bg_color = color
		_points[stat].text = "%+d" % n if n else "0"
		_points[stat].modulate = color


func _show_model() -> void:
	for old in stand.get_children():
		stand.remove_child(old)
		old.queue_free()
	var model := ShipBuild.model(ship)
	for flame in ShipBuild.flames(ship):
		flame.scale.y = FLAME_LENGTH
		flame.position.z += FLAME_LENGTH * 0.5
		model.add_child(flame)
	# It turns around its own middle.
	model.position.z = -model.get_child(0).mesh.get_aabb().get_center().z
	stand.add_child(model)


func _process(delta: float) -> void:
	stand.rotate_y(TURN_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		back()


func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _rows.body.value if building else _picker.value)
