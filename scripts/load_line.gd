class_name LoadLine
extends VBoxContainer
## How far the game is with getting everything ready, at the bottom of the main menu for whoever
## left Opening early. It is the same bar as there, and gone for good once all of it is done.

const FONT := 14
const BAR := Vector2(460, 8)
## How much of the page over it has to stay free.
const APART := 12.0
## Seconds it stays full before it goes, and how quickly it fades.
const FULL := 0.6
const FADE := 2.0

static var _is_done := false

## What it keeps out of the way of.
var page: Control
var _says := Hud._label(FONT, HORIZONTAL_ALIGNMENT_CENTER)
var _bar := LoadingScreen.bar()
var _full := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 5)
	_bar.custom_minimum_size = BAR
	_bar.size_flags_horizontal = SIZE_SHRINK_CENTER
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_says)
	add_child(_bar)
	var under := Control.new()
	under.custom_minimum_size.y = APART
	under.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(under)
	modulate.a = 0.0
	_is_done = _is_done or Loader.whole() >= 1.0
	visible = not _is_done


func _process(delta: float) -> void:
	if not visible:
		return
	var done := Loader.whole()
	_bar.value = done
	_says.text = "%s  %d%%" % [Loader.doing(), floori(done * 100.0)] if done < 1.0 else "Everything is loaded"
	if done >= 1.0:
		_is_done = true
		_full += delta
	var fits := page.get_global_rect().end.y + APART < get_global_rect().position.y
	modulate.a = move_toward(modulate.a, 0.9 if fits and _full < FULL else 0.0, delta * FADE)
	if _full >= FULL and modulate.a == 0.0:
		hide()
