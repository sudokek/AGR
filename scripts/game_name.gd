class_name GameName
extends Control
## The game's name on the main menu, on every page that opens from it and on the loading screen,
## in letters made like its icon, which art/title/letters.py draws. In the middle it may be wider
## than the list it stands in.

const LETTERS := preload("res://assets/title.svg")
const HIGH := 84.0
const BELOW := 36.0
## Over a page's title: how far apart they are, how big the title is, and how small the name may
## get where the page needs the room.
const OVER := 2.0
const TITLE_FONT := 40
const TITLE_SMALL := 26
const LEAST := 40.0

var _on_left := false
var _high := HIGH


func _init(on_left := false) -> void:
	_on_left = on_left
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size.y = HIGH + (0.0 if on_left else BELOW)


## One over the title of a page, which is smaller than the name.
static func over(title: Label, high := HIGH) -> GameName:
	var made := GameName.new()
	title.add_theme_font_size_override("font_size", TITLE_FONT)
	title.get_parent().add_child(made)
	title.get_parent().move_child(made, title.get_index())
	made.make(high, OVER)
	return made


func make(high: float, below := 0.0) -> void:
	_high = high
	custom_minimum_size.y = high + below
	queue_redraw()


## Gets smaller along with the title, by what a page is too high for the screen.
func give(room: float, title: Label) -> void:
	if room <= 0.0:
		return
	var before := title.get_minimum_size().y
	title.add_theme_font_size_override("font_size", TITLE_SMALL)
	make(maxf(minf(_high - room + before - title.get_minimum_size().y, _high), LEAST), OVER)


func _draw() -> void:
	var wide := _high * LETTERS.get_width() / LETTERS.get_height()
	draw_texture_rect(LETTERS, Rect2(0.0 if _on_left else (size.x - wide) * 0.5, 0.0, wide, _high), false)
