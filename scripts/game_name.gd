class_name GameName
extends Control
## The game's name on the main menu, in letters made like its icon, which
## art/title/letters.py draws. It may be wider than the list it stands in.

const LETTERS := preload("res://assets/title.svg")
const HIGH := 84.0
const BELOW := 36.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size.y = HIGH + BELOW


func _draw() -> void:
	var wide := HIGH * LETTERS.get_width() / LETTERS.get_height()
	draw_texture_rect(LETTERS, Rect2((size.x - wide) * 0.5, 0.0, wide, HIGH), false)
