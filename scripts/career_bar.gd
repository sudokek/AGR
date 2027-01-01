class_name CareerBar
extends Control
## Every place of the campaign's hall or shed in one row along the top, each one click away from
## everywhere, and the way back. It is there while the mouse and the keyboard are in use. With a
## controller the names with their arrows are there instead, as GarageLook has them.

const EDGE := GarageNotes.EDGE
const TOP := 16.0
const HIGH := 46.0
const TYPE := 21
## The way back is as wide as this whatever it says, and this far from the places at least.
const WIDE := 168.0
const GAP := 24.0

var look: GarageLook
## The places in the order of the row, each {id, words}: `id` is a spot of `look`, and `words` all
## that it can be called, so that it is as wide with each of them. What it is called now and
## whether something waits there is asked of the spot.
var places: Array
## Called with the id of a place that was clicked.
var visit := Callable()
## Which place the player is at, if the look alone can't tell.
var here := Callable()
## Whether the places can be gone to now.
var open := Callable()
## Out of here, from the first spot.
var out := Callable()
var _row := HBoxContainer.new()
var _buttons := {}
var _back: GarageButton
var _out: GarageButton
## How big all of it is, as it gets smaller where the screen is too narrow for the row.
var _share := 0.0


static func make(for_look: GarageLook, all: Array) -> CareerBar:
	var made := CareerBar.new()
	made.look = for_look
	made.places = all
	for_look.row.assign(all.filter(func(place: Dictionary) -> bool: return not place.has("mouse")).map(func(place: Dictionary) -> String: return place.id))
	for_look.notes.add_bar(made)
	return made


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_row.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_row)
	_row.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_row.grow_horizontal = GROW_DIRECTION_BEGIN
	_row.offset_right = -EDGE
	_row.offset_top = TOP
	resized.connect(_fit)
	# The key on the way back has another picture with a controller, which may be in use now.
	Prompts.device_changed.connect(_build)
	_fit()


func _fit() -> void:
	_share = 1.0
	_build()
	var room := size.x - EDGE * 2.0 - WIDE - GAP
	var need := _row.get_combined_minimum_size().x
	if need > room and room > 0.0:
		_share = maxf(room / need * 0.985, 0.4)
		_build()
	look.notes.bar_saves = HIGH * (1.0 - _share)


func _build() -> void:
	for old: Control in _row.get_children() + [_back, _out]:
		if old:
			old.get_parent().remove_child(old)
			old.queue_free()
	_out = _add_way("Main menu", _go_out)
	_back = _add_way("Back", _go_back)
	_row.add_theme_constant_override("separation", roundi(7 * _share))
	var type := roundi(TYPE * _share)
	var font := get_theme_default_font()
	for place: Dictionary in places:
		var made := GarageButton.make("", HIGH * _share, type)
		made.label.custom_minimum_size.x = place.words.map(func(words: String) -> float: return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x).max()
		made.pressed.connect(_on_pressed.bind(place.id))
		_row.add_child(made)
		_buttons[place.id] = made
	_refresh()


func _add_way(words: String, does: Callable) -> GarageButton:
	var made := GarageButton.make(words, HIGH * _share, roundi(TYPE * _share), "more", Prompts.icons("back") if words == "Back" else [])
	made.custom_minimum_size.x = WIDE
	made.position = Vector2(EDGE, TOP)
	made.pressed.connect(does)
	add_child(made)
	return made


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	# Painting has a page of its own, with a way out of it.
	visible = look.notes.has_buttons() and not look.hand is ShipPainter
	if not visible:
		return
	_row.visible = not open.is_valid() or open.call()
	var first := look.hand == null and look.at == look.home
	_back.visible = not first and (look.hand != null or _row.visible)
	_out.visible = first
	var at: String = here.call() if here.is_valid() else look.at
	for id: String in _buttons:
		var button: GarageButton = _buttons[id]
		button.label.text = look._of(id, "name", id)
		var looks: String = "here" if id == at else "news" if look._of(id, "news", false) else "more"
		if button.look != looks:
			button.look = looks


func _is_free() -> bool:
	return look.active and not AskBox.showing


func _on_pressed(id: String) -> void:
	if _is_free():
		visit.call(id)


func _go_back() -> void:
	if _is_free():
		look.back()


func _go_out() -> void:
	if _is_free():
		out.call()
