class_name PlaceScreen
extends SubViewport
## What the big screens in a hall show: the broadcast. Its pages come one after the other, and
## a band along the bottom says that it is live. Hand it to PlaceHall.show_on_screen().
##
## A page has any of: title, note, picture (a Texture2D behind it all, seen moving slowly),
## face (a Texture2D as high as the screen), color (behind the face), and lines, up to six of
## {face, badge, name, value, color, lit}. The badge is a short word in the place of a face.

const SIZE := Vector2(960, 540)
const BAND := 60.0
const RED := Color("ff4a38")
const INK := Color(0.03, 0.035, 0.05)
const YOU := Color(1.0, 0.85, 0.3)
## Seconds a page stays, and between two drawings.
const PAGE_TIME := 7.0
const REDRAW := 0.05
const MOST_LINES := 6
## How wide the dark line round the whole picture is. A screen that is seen small and from the
## side shows a little of the picture's other edge at each edge.
const RIM := 3.0

## What the band says on the left, in the middle and on the right.
var band: Array[String] = ["", "", ""]
## What the red box says.
var mark := "LIVE"
## While this is set, it is the whole picture, and the page is a strip along its lower third, or
## at its top where something stands in front of the lower corner.
var film: Texture2D
var strip_on_top := false
var _pages: Array[Dictionary] = []
var _canvas := Control.new()
var _page := 0
var _left := PAGE_TIME
var _time := 0.0
var _wait := 0.0


func _init() -> void:
	size = Vector2i(SIZE)
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_canvas.size = SIZE
	_canvas.draw.connect(_draw_page)
	_canvas.draw.connect(_draw_rim)
	add_child(_canvas)


## Shows these from now on. The page that is on stays on if there still is one there.
func show_pages(pages: Array[Dictionary]) -> void:
	_pages = pages
	if _page >= pages.size():
		_page = 0
		_left = PAGE_TIME
	_wait = 0.0


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left <= 0.0:
		_left = PAGE_TIME
		_page = (_page + 1) % maxi(_pages.size(), 1)
	_wait -= delta
	if _wait <= 0.0:
		_wait = REDRAW
		_before_drawing()
		_canvas.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE


## The page that is on, or an empty one.
func _shown() -> Dictionary:
	return {} if _pages.is_empty() else _pages[_page]


## For what has to be there before the page is drawn.
func _before_drawing() -> void:
	pass


func _say(text: String, at: Vector2, high: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	var font := ThemeDB.fallback_font
	# Smaller where it would be cut off.
	if wide > 0.0:
		while high > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x > wide:
			high -= 2
	_canvas.draw_string(font, at, text, align, wide, high, color)


func _draw_page() -> void:
	var high := SIZE.y - BAND
	var page := _shown()
	var color: Color = page.get("color", Color("2a4a78"))
	if film:
		_draw_film(page, color)
		_draw_band()
		return
	_canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), color.darkened(0.72))
	var picture: Texture2D = page.get("picture")
	if picture:
		var full := picture.get_size()
		var seen := full * (0.8 + 0.08 * sin(_time * 0.13))
		seen.y = seen.x * high / SIZE.x
		_canvas.draw_texture_rect_region(picture, Rect2(0, 0, SIZE.x, high), Rect2((full - seen) * Vector2(0.5 + 0.45 * sin(_time * 0.09), 0.5), seen))
	var face: Texture2D = page.get("face")
	var lines: Array = page.get("lines", [])
	var title := str(page.get("title", ""))
	var note := str(page.get("note", ""))
	if face:
		_canvas.draw_rect(Rect2(0, 0, SIZE.x, high), Color(INK, 0.5))
		_canvas.draw_colored_polygon([Vector2(0, 0), Vector2(460, 0), Vector2(375, high), Vector2(0, high)], color.darkened(0.4))
		_canvas.draw_colored_polygon([Vector2(460, 0), Vector2(475, 0), Vector2(390, high), Vector2(375, high)], color.lightened(0.3))
		_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_canvas.draw_texture_rect(face, Rect2(0, high - 420, 420, 420), false)
		_say(title, Vector2(500, 236), 72, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 430)
		_say(note, Vector2(503, 288), 32, color.lerp(Color.WHITE, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 430)
	elif lines:
		_canvas.draw_rect(Rect2(0, 0, SIZE.x, high), Color(INK, 0.72))
		_say(title, Vector2(44, 58), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 600)
		_say(note, Vector2(640, 56), 26, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 276)
		_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for i in mini(lines.size(), MOST_LINES):
			_draw_line(lines[i], 80.0 + i * 65.0)
	else:
		_canvas.draw_colored_polygon([Vector2(0, high - 130), Vector2(620, high - 130), Vector2(560, high), Vector2(0, high)], Color(INK, 0.75))
		_say(title, Vector2(44, high - 62), 64, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 500)
		_say(note, Vector2(46, high - 22), 28, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 490)
	_draw_band()


func _draw_film(page: Dictionary, color: Color) -> void:
	var high := SIZE.y - BAND
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_canvas.draw_texture_rect(film, Rect2(0, 0, SIZE.x, high), false)
	var title := str(page.get("title", ""))
	var note := str(page.get("note", ""))
	var face: Texture2D = page.get("face")
	var strip := Rect2(0, 24.0 if strip_on_top else high - 112.0, 0, 88 if note else 64)
	var x := strip.size.y + 22.0 if face else 34.0
	var font := ThemeDB.fallback_font
	strip.size.x = x + 50.0 + clampf(maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x, font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x), 180.0, 560.0)
	var end := strip.end
	_canvas.draw_colored_polygon([strip.position, Vector2(end.x, strip.position.y), Vector2(end.x - 20, end.y), Vector2(0, end.y)], color.darkened(0.45))
	_canvas.draw_colored_polygon([Vector2(end.x, strip.position.y), Vector2(end.x + 12, strip.position.y), Vector2(end.x - 8, end.y), Vector2(end.x - 20, end.y)], color.lightened(0.3))
	if face:
		_canvas.draw_texture_rect(face, Rect2(strip.position, Vector2.ONE * strip.size.y), false)
	_say(title, Vector2(x, strip.position.y + 47), 42, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 560)
	_say(note, Vector2(x + 1, strip.position.y + 76), 24, color.lerp(Color.WHITE, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 560)


## A small yellow box with a short word in it.
func _badge(text: String, box: Rect2, high: int) -> void:
	_canvas.draw_rect(box, YOU)
	_say(text, Vector2(box.position.x, box.get_center().y + high * 0.36), high, INK, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)


func _draw_line(line: Dictionary, y: float) -> void:
	var lit: bool = line.get("lit", false)
	_canvas.draw_rect(Rect2(44, y, 872, 59), Color(1, 1, 1, 0.16 if lit else 0.07))
	_canvas.draw_rect(Rect2(44, y, 8, 59), line.get("color", Color.WHITE))
	if line.get("face"):
		_canvas.draw_texture_rect(line.face, Rect2(66, y + 1, 57, 57), false)
	elif line.get("badge"):
		_badge(line.badge, Rect2(65, y + 15, 60, 29), 24)
	_say(str(line.get("name", "")), Vector2(142, y + 42), 34, YOU if lit else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 500)
	_say(str(line.get("value", "")), Vector2(660, y + 42), 32, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 236)


func _draw_band() -> void:
	var y := SIZE.y - BAND
	_canvas.draw_rect(Rect2(0, y, SIZE.x, BAND), Color(INK, 0.95))
	var wide := 100.0 if mark.length() < 5 else 142.0
	_canvas.draw_rect(Rect2(0, y, wide, BAND), RED)
	_say(mark, Vector2(0, y + 41), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, wide)
	_say(band[0], Vector2(wide + 18, y + 40), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 350 - wide)
	_say(band[1], Vector2(376, y + 40), 26, YOU, HORIZONTAL_ALIGNMENT_CENTER, 220)
	_say(band[2], Vector2(604, y + 40), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 336)


func _draw_rim() -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, SIZE).grow(-RIM * 0.5), INK, false, RIM)


## How many watch, for the band: `most` billions, a little more every second.
static func watching(most: float) -> String:
	var time := Time.get_ticks_msec() * 0.001
	return "%.2f BILLION WATCHING" % (most * (1.0 + 0.02 * sin(time * 0.05) + time * 0.0002))
