extends Node3D
## Where the player makes, saves and picks ships. The one shown is the one raced.

const MENU_SCENE := "res://scenes/menu.tscn"
const SLOTS := {"engine": "Engine", "mount": "Engine position", "wings": "Wings"}
const NEW := "new"
const TURN_SPEED := 0.5

## Which ship is shown: "apollo_01", a saved ship's id, or "new".
var shown := ShipBuild.flying()
## The shown ship with the player's changes. Empty for Apollo 01.
var ship := {}
var changed := false
var _picker := PickRow.new("Ship", 170)
var _rows := {}
var _name := LineEdit.new()
var _name_row := HBoxContainer.new()
var _note := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
var _save: Button
var _delete: Button

@onready var stand: Node3D = $Stand


func _ready() -> void:
	$Sun.shadow_enabled = Settings.of("shadows") > 0
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	$Ui.add_child(list)
	list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	list.offset_left = 60
	list.offset_right = 580
	list.grow_vertical = Control.GROW_DIRECTION_BOTH
	var title := Hud._label(56, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = "GARAGE"
	list.add_child(title)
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
	for slot: String in SLOTS:
		var row := PickRow.new(SLOTS[slot], 170)
		row.stepped.connect(change.bind(slot))
		list.add_child(row)
		_rows[slot] = row
	list.add_child(_note)
	_save = MenuKit.button(list, "Save ship", save)
	_delete = MenuKit.button(list, "Delete ship", _ask_delete)
	MenuKit.button(list, "Back", leave)
	var hints := ButtonHints.new()
	hints.hints = [["change", "Change"], ["select", "Select"], ["back", "Back"]]
	list.add_child(hints)
	show_ship(shown)
	_picker.value.grab_focus()


## Shows a ship. Unless it is a new one, it is also the one to race from now on.
func show_ship(id: String) -> void:
	var saved := ShipBuild.ships()
	shown = id
	changed = false
	ship = saved.get(id, {})
	if id == NEW:
		ship = ShipBuild.START.duplicate()
		ship.name = _free_name(saved)
	else:
		ShipBuild.fly(id)
	_name.text = ship.get("name", "")
	_refresh()


static func _free_name(saved: Dictionary) -> String:
	var taken := saved.values().map(func(other: Dictionary) -> String: return other.name)
	var n := 1
	while "Ship %d" % n in taken:
		n += 1
	return "Ship %d" % n


func change(by: int, slot: String) -> void:
	var ids := ShipBuild.options(slot).keys()
	ship[slot] = ids[posmod(ids.find(ship[slot]) + by, ids.size())]
	changed = true
	_refresh()


func save() -> void:
	if ship.name.strip_edges() == "":
		ship.name = _free_name(ShipBuild.ships())
	show_ship(ShipBuild.save_ship(ship, "" if shown == NEW else shown))
	# The Save button is gone now, so the highlight needs a new place.
	_picker.value.grab_focus()


func leave() -> void:
	_leaving(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))


## Asks about unsaved changes first, then goes on.
func _leaving(next: Callable) -> void:
	if not changed:
		next.call()
		return
	AskBox.ask(self, "Save %s first?" % ship.name, [
		["Save", func() -> void:
			save()
			next.call()],
		["Don't save", func() -> void:
			changed = false
			next.call()],
		["Keep editing", func() -> void: pass]])


func _on_ship_stepped(by: int) -> void:
	var ids := [ShipBuild.APOLLO_ID] + ShipBuild.ships().keys() + [NEW]
	var next: String = ids[posmod(ids.find(shown) + by, ids.size())]
	_leaving(show_ship.bind(next))


func _on_name_changed(text: String) -> void:
	ship.name = text
	changed = true
	_refresh(false)


func _ask_delete() -> void:
	AskBox.ask(self, "Delete %s?" % ship.name, [["Delete", _delete_shown], ["Keep it", func() -> void: pass]])


func _delete_shown() -> void:
	ShipBuild.delete_ship(shown)
	show_ship(ShipBuild.APOLLO_ID)
	_picker.value.grab_focus()


func _refresh(rebuild := true) -> void:
	var custom := not ship.is_empty()
	_picker.value.text = "+ New ship" if shown == NEW else ship.name if custom else "Apollo 01"
	_name_row.visible = custom
	for slot: String in _rows:
		_rows[slot].visible = custom
		if custom:
			_rows[slot].value.text = ShipBuild.option_name(slot, ship[slot])
	_save.visible = shown == NEW or changed
	_delete.visible = custom and shown != NEW
	_note.text = "Save it to race it." if shown == NEW else "You have unsaved changes." if changed else "You race this ship."
	if not rebuild:
		return
	for old in stand.get_children():
		stand.remove_child(old)
		old.queue_free()
	stand.add_child(ShipBuild.model(ShipBuild.choice_of(ship)))


func _process(delta: float) -> void:
	stand.rotate_y(TURN_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		leave()


func _input(event: InputEvent) -> void:
	MenuKit.rescue(event, self, _picker.value)
