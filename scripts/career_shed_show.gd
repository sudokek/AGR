class_name CareerShedShow
extends PlaceScreen
## What runs on the old screen in the shed: the end of the grand final, which the champion wins,
## then their face, who came in behind them, and all of it once more. The race is a real one
## (CareerShedRace). Until its map is ready there are only the champion and the result.

const CHAMPION := Career.CHAMPION
## The first of the race, with their time or how far behind the winner they were.
const RESULT := [[CHAMPION, "3:41.02"], ["zeus_01", "+ 0.09"], ["nike_01", "+ 0.31"], ["orion_01", "+ 0.58"], ["ares_01", "+ 0.77"], ["artemis_01", "+ 1.46"]]
## What the commentator talks about, and from when on. See Announcers.line().
const SAYS := [[0.6, "shed_corner"], [4.6, "shed_behind"], [8.9, "shed_win"], [13.2, "shed_after"]]
const FACE_TIME := 6.0
const RESULT_TIME := 7.0
## Seconds of noise between two parts of the show.
const NOISE := 0.22

## How bright the old thing is right now, for its glow in the room.
var bright := 1.0
var race := CareerShedRace.new()
var _clock := 0.0
## Whether the race has been on yet. Until then it begins the moment its map is ready.
var _raced := false
## What is said right now, and since when.
var _words := ""
var _said_at := -1.0
var _still: Texture2D
var _color := Color(Fleet.all()[CHAMPION].flame)


func _init() -> void:
	super()
	add_child(race)
	var picture := "res://assets/loading/%s.webp" % str(Career.CUPS[-1].tracks[-1])
	_still = load(picture) if ResourceLoader.exists(picture) else null


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, CareerShedRace.LONG + FACE_TIME + RESULT_TIME)
	_time += delta
	# A tube that has seen better days.
	bright = 0.93 + 0.05 * sin(_time * 9.0) * sin(_time * 3.7) + (-0.3 if fmod(_time, 7.3) < 0.06 else 0.0)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = REDRAW
	if not _raced and race.is_on():
		_raced = true
		rewind()
	if _clock < CareerShedRace.LONG:
		if race.is_on():
			race.draw(_clock)
		else:
			_clock = CareerShedRace.LONG
	_canvas.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Starts the show from its beginning.
func rewind() -> void:
	_clock = 0.0


func _draw_page() -> void:
	var left := _clock - CareerShedRace.LONG
	if left < 0.0:
		_draw_race()
	elif left < FACE_TIME:
		_pages = [{"title": Career.name_of(CHAMPION), "note": "Champion, three years running", "face": Portraits.of(CHAMPION), "color": _color, "picture": _still}]
		super()
	else:
		var lines := RESULT.map(func(one: Array) -> Dictionary:
			return {"face": Portraits.of(one[0]), "name": "%d  %s" % [RESULT.find(one) + 1, Career.name_of(one[0])], "value": one[1], "color": Color(Fleet.all()[one[0]].flame), "lit": one[0] == CHAMPION})
		_pages = [{"title": str(Career.CUPS[-1].name), "note": "Grand final", "lines": lines, "picture": _still}]
		super()
	_draw_tube(minf(_clock, absf(left)))


func _draw_race() -> void:
	var seen := Rect2(0, 0, SIZE.x, SIZE.y - BAND)
	if race.is_on():
		_canvas.draw_texture_rect(race.get_texture(), seen, false)
	else:
		_canvas.draw_rect(seen, INK)
	var words := ""
	for one: Array in SAYS:
		if _clock >= one[0] and _clock < one[0] + 3.6:
			if _said_at != one[0]:
				_said_at = one[0]
				_words = Announcers.line(one[1])
			words = _words
	if words:
		_canvas.draw_rect(Rect2(0, seen.end.y - 66, SIZE.x, 66), Color(INK, 0.72))
		_say(words, Vector2(30, seen.end.y - 21), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 60)
	_draw_band()


func _draw_band() -> void:
	band = ["GRAND FINAL", "", watching(GarageFeed.VIEWERS.top)]
	super()


## Noise when the picture changes, and a bar that wanders down.
func _draw_tube(since: float) -> void:
	var down := fmod(_time * 0.16, 1.4) * SIZE.y
	_canvas.draw_rect(Rect2(0, down - 60.0, SIZE.x, 60), Color(1, 1, 1, 0.035))
	if since < NOISE:
		for i in 26:
			_canvas.draw_rect(Rect2(randf() * SIZE.x - 200.0, randf() * SIZE.y, randf_range(120, 700), randf_range(4, 26)), Color(Color.WHITE if i % 2 else INK, 0.5))
