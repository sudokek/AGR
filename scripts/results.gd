class_name Results
extends CanvasLayer
## Shown once the player has finished: everybody's place and time, filling in while
## the rest come home. After three laps against the clock it has the time of each lap.

signal restart_pressed
signal leave_pressed

const ROWS := 16
## How big the faces in the table are.
const FACE := 30
const MEDAL_FACE := 64
const YOU := Color(1.0, 0.85, 0.3)
const OUT := Color(1.0, 1.0, 1.0, 0.45)
## How clear a racing number is next to its name.
const SOFT := 0.6

## Nobody, in a time trial.
var racers: Racers
var _center := CenterContainer.new()
var _list := VBoxContainer.new()
var _title := Hud._label(56, HORIZONTAL_ALIGNMENT_CENTER)
var _table := GridContainer.new()
var _cells: Array[Label] = []
var _faces: Array[TextureRect] = []
## The laps of a time trial, as names and times.
var _laps := GridContainer.new()
## The medal it brought, and whose time that was.
var _medal := HBoxContainer.new()
var _note := Hud._label(24, HORIZONTAL_ALIGNMENT_CENTER)
var _again: Button
var _wait := 0.0


func _ready() -> void:
	# Against the clock, everything else stands still behind it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 9
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_list.add_theme_constant_override("separation", 14)
	_center.add_child(_list)
	_center.resized.connect(_fit)
	_list.minimum_size_changed.connect(_fit)
	_list.add_child(_title)
	# Place, racing number, face, name and time, twice across.
	_table.columns = 10
	_table.add_theme_constant_override("h_separation", 14)
	_table.add_theme_constant_override("v_separation", 0)
	_list.add_child(_table)
	for i in ROWS * 8:
		if i % 4 == 2:
			_faces.append(Portraits.frame(FACE))
			_table.add_child(_faces[-1])
		var cell := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT if i % 4 == 2 else HORIZONTAL_ALIGNMENT_RIGHT)
		# The places of the right half stay clear of the times of the left one.
		cell.custom_minimum_size.x = [84 if i % 8 == 4 else 44, 28, 190, 130][i % 4]
		_table.add_child(cell)
		_cells.append(cell)
	_table.visible = racers != null
	_laps.visible = racers == null
	_laps.columns = 3
	_laps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_laps.add_theme_constant_override("h_separation", 40)
	_list.add_child(_laps)
	_medal.alignment = BoxContainer.ALIGNMENT_CENTER
	_medal.add_theme_constant_override("separation", 14)
	_medal.visible = false
	_list.add_child(_medal)
	_list.add_child(_note)
	_note.visible = false
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	_list.add_child(buttons)
	# A race of the career is settled once.
	if Career.racing():
		_again = MenuKit.button(buttons, "Continue", leave_pressed.emit)
		return
	_again = MenuKit.button(buttons, "Back to the lobby" if Net.racing else "Race again", restart_pressed.emit)
	MenuKit.button(buttons, "Leave the server" if Net.racing else "Leave race", leave_pressed.emit)


## Smaller when the menus are set so big that it wouldn't fit on the screen.
func _fit() -> void:
	# Where there is too much it starts at the top and goes past the bottom.
	_center.pivot_offset.x = _center.size.x * 0.5
	_center.scale = Vector2.ONE * minf((get_viewport().get_visible_rect().size.y - 12.0) / maxf(_list.get_combined_minimum_size().y, 1.0), 1.0)


func open() -> void:
	visible = true
	if Career.racing() and racers.order.size() < ROWS:
		# There are two in a duel, which don't need the room of 32.
		for i in _table.get_child_count():
			_table.get_child(i).visible = i / 10 < racers.order.size() and i % 10 < 5
		_table.columns = 5
		_table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title.text = title_of(racers)
	_fill()
	_again.grab_focus()


## The end of a time trial: what to call it, and how long each lap took.
func open_laps(title: String, splits: Array[float]) -> void:
	visible = true
	_title.text = title
	for old in _laps.get_children():
		old.free()
	for i in splits.size():
		for text: String in ["LAP %d" % (i + 1), Hud.format_time(splits[i])]:
			var cell := Hud._label(28, HORIZONTAL_ALIGNMENT_LEFT)
			cell.text = text
			_laps.add_child(cell)
		# Against the lap before.
		var change := Hud._label(28, HORIZONTAL_ALIGNMENT_LEFT)
		_laps.add_child(change)
		Hud.show_change(change, splits[i] - splits[i - 1] if i else 0.0)
		if i == 0:
			change.text = ""
	get_tree().paused = true
	_again.grab_focus()


## A medal that was won, as Medals.won says it, with the face of the racer who had that time.
## Empty for none.
func show_medal(won: Dictionary) -> void:
	_medal.visible = not won.is_empty()
	for old in _medal.get_children():
		old.free()
	if won.is_empty():
		return
	var mark := Medals.mark(won.medal, 34.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_medal.add_child(mark)
	var title := Hud._label(30, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = Medals.title(won)
	title.modulate = Medals.COLORS[won.medal]
	_medal.add_child(title)
	var face := Portraits.frame(MEDAL_FACE)
	face.texture = Portraits.of(won.racer)
	_medal.add_child(face)
	var beaten := Hud._label(24, HORIZONTAL_ALIGNMENT_LEFT)
	beaten.text = Medals.beaten(won)
	_medal.add_child(beaten)


## A line under the laps.
func note(text: String) -> void:
	_note.text = text
	_note.visible = text != ""


func close() -> void:
	visible = false
	if racers == null:
		get_tree().paused = false


func _process(delta: float) -> void:
	_wait -= delta
	if visible and racers and _wait <= 0.0:
		_wait = 0.25
		_fill()


func _fill() -> void:
	var mine := racers.own()
	for i in racers.order.size():
		var ship := racers.order[i]
		var first := (i % ROWS) * 8 + (i / ROWS) * 4
		var time := "DSQ" if _is_late(ship) else "OUT" if racers.outs.has(ship) else "racing" if not racers.times.has(ship) else Hud.format_time(racers.times[ship])
		# Nobody wins with a wreck.
		var texts := ["–" if racers.outs.has(ship) else str(i + 1), ShipBuild.plate(racers.numbers.get(ship, 0)), racers.name_of(ship), time]
		var face := _faces[first / 4]
		face.texture = racers.portrait_of(ship)
		face.modulate = Color.WHITE if racers.times.has(ship) or ship == mine else OUT
		for k in 4:
			_cells[first + k].text = texts[k]
			_cells[first + k].modulate = YOU if ship == mine else Color.WHITE if racers.times.has(ship) else OUT
			if k == 1:
				_cells[first + k].modulate.a *= SOFT


## How it went for the player, in large.
static func title_of(all: Racers) -> String:
	var mine := all.own()
	return "OUT OF TIME" if all is OnlineRacers and all.late.has(mine) else "WRECKED" if all.outs.has(mine) else "YOU WIN!" if mine.place == 1 else "%s PLACE" % Hud.nth(mine.place).to_upper()


## Whether the race was over before it was home. Only online, see OnlineRacers.
func _is_late(ship: Ship) -> bool:
	return racers is OnlineRacers and racers.late.has(ship)


func _input(event: InputEvent) -> void:
	if visible:
		MenuKit.rescue(event, self, _again)
