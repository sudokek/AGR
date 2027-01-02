class_name BigTitle
extends Control
## How a race went, as large as it gets: the place and the word after it, or all of it. Next to it is
## what comes after two spaces, like a time.

## The font's size for the first part and for the rest, and the room between them.
const LARGE := 220
const SMALL := 80
const APART := 44.0
## How high the letters are, for each unit of that size.
const HIGH := 0.7
## What stays free under it.
const BELOW := 10.0
## Seconds it takes to come down to its size, and how large it starts.
const LANDS := 0.26
const FROM := 1.35

## The widest it may get.
var room := 1180.0
var _parts: PackedStringArray = []
var _large := LARGE
var _small := SMALL


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func say(text: String) -> void:
	_parts = text.split("  ", false, 1)
	if _parts.size() == 1 and text.ends_with(" PLACE"):
		_parts = text.rsplit(" ", false, 1)
	_large = LARGE
	_small = SMALL
	var wide := _wide()
	if wide > room:
		_large = floori(LARGE * room / wide)
		_small = floori(SMALL * room / wide)
	custom_minimum_size = Vector2(_wide(), _large * HIGH + BELOW)
	queue_redraw()


## For the moment it appears.
func land() -> void:
	modulate.a = 0.0
	pivot_offset = Vector2(0.0, custom_minimum_size.y)
	scale = Vector2.ONE * FROM
	var lands := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	lands.tween_property(self, "modulate:a", 1.0, LANDS * 0.6)
	lands.tween_property(self, "scale", Vector2.ONE, LANDS)


func _wide() -> float:
	var wide := 0.0
	for i in _parts.size():
		wide += MenuLook.LETTERS.get_string_size(_parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _large if i == 0 else _small).x + (APART if i else 0.0)
	return wide


func _draw() -> void:
	var at := Vector2(0.0, _large * HIGH)
	for i in _parts.size():
		var font: Font = MenuLook.CUT if i == 0 else MenuLook.LETTERS
		var big := _large if i == 0 else _small
		if i:
			at.x += APART
		draw_string(font, at, _parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big)
		at.x += font.get_string_size(_parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
