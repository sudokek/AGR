class_name GameName
extends Control
## The game's name on the main menu and the loading screen, in letters made like its icon,
## which art/title/letters.py draws. In the middle it may be wider than the list it stands in.

const LETTERS := preload("res://assets/title.svg")
const HIGH := 84.0
const BELOW := 36.0

var _on_left := false


func _init(on_left := false) -> void:
	_on_left = on_left
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size.y = HIGH + (0.0 if on_left else BELOW)


func _draw() -> void:
	var wide := HIGH * LETTERS.get_width() / LETTERS.get_height()
	draw_texture_rect(LETTERS, Rect2(0.0 if _on_left else (size.x - wide) * 0.5, 0.0, wide, HIGH), false)
