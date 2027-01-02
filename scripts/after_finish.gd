class_name AfterFinish
extends CanvasLayer
## Over the line: the ship goes on with its laps by itself, and the others are still racing. Who
## comes home fills in at the side until the intro of the finish song is over. Then the results
## open, where the rest fills in. A button opens them sooner. Only the best few have this: for
## everybody else the results are there at once.

signal wanted

## The last place that has it.
const BEST := 3
const LINES := 8
const FACE := 24
## Whoever still had a finger on a button at the line doesn't close it with that.
const DEAF := 1.2

var racers: Racers
var _title := Hud._label(56, HORIZONTAL_ALIGNMENT_CENTER)
var _time := Hud._label(28, HORIZONTAL_ALIGNMENT_CENTER)
var _home := Hud._label(22, HORIZONTAL_ALIGNMENT_LEFT)
var _rows: Array[Array] = []
var _wait := 0.0
var _clock := 0.0


func _ready() -> void:
	layer = 8
	visible = false
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuLook.title(_title, 84)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home.add_theme_font_override("font", MenuLook.LETTERS)
	top.add_child(_title)
	top.add_child(_time)
	add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	var side := VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 2)
	side.add_child(_home)
	add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	for i in LINES:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		var cells := [Hud._label(18, HORIZONTAL_ALIGNMENT_RIGHT), Portraits.frame(FACE), Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT), Hud._label(18, HORIZONTAL_ALIGNMENT_RIGHT)]
		cells[0].custom_minimum_size.x = 28
		cells[2].custom_minimum_size.x = 150
		cells[3].custom_minimum_size.x = 84
		for cell: Control in cells:
			row.add_child(cell)
		side.add_child(row)
		_rows.append(cells)
	var hints := ButtonHints.new()
	hints.hints = [["select", "Results"], ["camera", "View"]]
	hints.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN


func open() -> void:
	visible = true
	_clock = 0.0
	_wait = 0.0
	var mine := racers.own()
	_title.text = Results.title_of(racers)
	_time.text = Hud.format_time(racers.times[mine])


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.2
		_fill()
	if _clock >= Music.FINISH_INTRO:
		wanted.emit()


## Those who came home last, the latest at the bottom.
func _fill() -> void:
	var home := racers.order.filter(func(ship: Ship) -> bool: return racers.times.has(ship))
	_home.text = "HOME  %d / %d" % [home.size(), racers.order.size()]
	var from := maxi(home.size() - LINES, 0)
	for i in LINES:
		var cells := _rows[i]
		(cells[0] as Control).get_parent().visible = from + i < home.size()
		if from + i >= home.size():
			continue
		var ship: Ship = home[from + i]
		cells[0].text = str(from + i + 1)
		cells[1].texture = racers.portrait_of(ship)
		cells[2].text = racers.name_of(ship)
		cells[3].text = Hud.format_time(racers.times[ship])
		for cell: Label in [cells[0], cells[2], cells[3]]:
			cell.modulate = Results.YOU if ship == racers.own() else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if visible and opens(event, _clock):
		get_viewport().set_input_as_handled()
		wanted.emit()


## Whether this asks for the results, so many seconds after the finish.
static func opens(event: InputEvent, since: float) -> bool:
	if since < DEAF or event.is_echo():
		return false
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("pause") or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
