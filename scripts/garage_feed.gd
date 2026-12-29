class_name GarageFeed
extends PlaceScreen
## The broadcast on the screens of the campaign's hall: the stars of the season in the best
## seconds of their last race (see RaceReplay), the next race and the first of the standings.
## Whoever looks at the screen itself reads the whole table. The player's own face is never on
## it: they are their ship, their name and their pilot with the helmet on. And they are only on
## it once they are famous, or after they won a race as somebody nobody knows.

## How many people watch, in billions, by the cup the player is in: the bigger, the more.
const VIEWERS := {"": 0.4, "dirt": 1.2, "frost": 1.9, "neon": 3.4, "middle_1": 6.8, "middle_2": 11.0, "top": 38.0}
## The table is read from close by, so it is drawn finer than it is laid out.
const FINER := 1.5
## How high a line of the table is, and the color of what is less important in it.
const ROW := 27.4
const FAINT := Color(1, 1, 1, 0.6)

## Shows the whole table instead of the show.
var table := false
var _rows := []
var _numbers := {}
var _replay := RaceReplay.new()
## The planet of the next race, and the one the replay is from.
var _live_from := ""
var _replay_from := ""
## Whether any of it is about the player.
var _shows_you := false
## Whether the replay is there to be drawn, and whether it is running.
var _is_ready := false
var _runs := false


func _init() -> void:
	super()
	add_child(_replay)
	size = Vector2i(SIZE * FINER)
	size_2d_override = Vector2i(SIZE)
	size_2d_override_stretch = true


## Reads the career again. `next` is the map of the next race: {name, planet, picture}, each of
## which may be missing.
func show_season(next: Dictionary) -> void:
	_rows = Career.ranked(Career.now.points)
	_numbers = Racers.numbers_beside([ShipBuild.number()])
	_numbers[Career.YOU] = ShipBuild.number()
	_live_from = str(next.get("planet", ""))
	var stars: Array = _rows.slice(0, 5).map(func(row: Array) -> String: return row[0])
	stars.erase(Career.YOU)
	_shows_you = Announcers.shows_you(Career.now.won_last)
	_replay.is_known = Announcers.shows_you(false)
	if _shows_you:
		# The biggest names and a surprise winner come first.
		stars.insert(0 if Career.now.won_last or Announcers.fame_of(Career.YOU) >= Announcers.FAMOUS else 1, Career.YOU)
	# What happened in the last race comes first.
	var pages: Array[Dictionary] = CareerNews.pages()
	for id: String in stars.slice(0, 4):
		pages.append(_star(id, next.get("picture")))
		pages.append(_first_rows())
		if next.get("name"):
			pages.append({"title": next.name, "note": "Next race", "picture": next.get("picture")})
	show_pages(pages)


## Somebody's page. Until there is a map for their replay it is their face, or for the player
## the next map.
func _star(id: String, map: Texture2D) -> Dictionary:
	var place := _place_of(id)
	var page := {"star": id, "title": _name_of(id), "note": "%s in the season" % Hud.nth(place + 1) if Career.now.points else "", "color": _color_of(id)}
	return page.merged({"picture": map} if id == Career.YOU else {"face": _face_of(id)})


## The first of the season. If it is about the player too and they are far behind, they are the
## last line.
func _first_rows() -> Dictionary:
	var shown := range(MOST_LINES)
	if _shows_you:
		shown[-1] = maxi(_place_of(Career.YOU), MOST_LINES - 1)
	var lines := []
	for at: int in shown:
		var id: String = _rows[at][0]
		var line := {"name": "%d  %s" % [at + 1, _name_of(id)], "value": str(int(_rows[at][1])), "color": _color_of(id), "lit": id == Career.YOU}
		lines.append(line.merged({"face": _face_of(id)}))
	return {"title": "Season %d" % Career.now.season, "lines": lines}


func _process(delta: float) -> void:
	band[2] = watching(VIEWERS.get(Career.now.cup, 0.4))
	super(delta)
	_get_replay()


## Gets the next star's replay ready while the pages before it are on, and starts it as soon as
## both are there. The page then begins again, so that all of it is seen.
func _get_replay() -> void:
	var page := _shown()
	film = null
	_is_ready = false
	if not table and page and _replay.is_on():
		if _replay_from == "":
			_replay_from = str(GarageCareer.map_of(_replay.path()).get("planet", ""))
		var star := _next_star()
		_is_ready = star != "" and _replay.prepare(star, _behind(star))
		if page.has("star"):
			film = _replay.get_texture()
			if page.star == Career.YOU and _replay.about():
				page.note = _replay.about()
			if _is_ready and not _runs:
				_left = PAGE_TIME
				_wait = 0.0
	_runs = film != null and _is_ready
	mark = "REPLAY" if film else "NEWS" if page.has("headline") else "BOOTH" if page.has("talk") else "LIVE"
	var planet := _replay_from if film else _live_from
	band[0] = "FROM " + planet.to_upper() if planet and not (page.has("headline") or page.has("talk")) else ""
	# The map sleeps while nobody sees it.
	_replay.process_mode = Node.PROCESS_MODE_INHERIT if _runs else Node.PROCESS_MODE_DISABLED


## Whoever's page is on, or comes next.
func _next_star() -> String:
	for i in _pages.size():
		var page := _pages[(_page + i) % _pages.size()]
		if page.has("star"):
			return page.star
	return ""


## The next ones of the season after somebody, or those before the last ones.
func _behind(id: String) -> Array[String]:
	var from := clampi(_place_of(id) + 1, 0, _rows.size() - 4)
	var found: Array[String] = []
	for row: Array in _rows.slice(from, from + 5):
		if row[0] != id and found.size() < 4:
			found.append(row[0])
	return found


func _before_drawing() -> void:
	if _runs:
		_replay.draw(PAGE_TIME - _left)


## Only for the racers, see at the top.
static func _face_of(id: String) -> Texture2D:
	return Portraits.in_ship({"ship": "custom", "pilot": Career.now.pilot}) if id == Career.YOU else Portraits.of(id)


static func _color_of(id: String) -> Color:
	return GarageKit.color_of(Career.now.ship) if id == Career.YOU else GarageHall.team_color(id)


## The player goes by the name they race under. A career from before there was one goes by the
## ship's, unless that is a racer's one, who is in the list too.
static func _name_of(id: String) -> String:
	if id != Career.YOU:
		return Career.name_of(id)
	if Career.now.racer:
		return Career.now.racer
	return "You" if Career.is_racer_ship(Career.now.ship) else str(Career.now.ship.name)


func _place_of(id: String) -> int:
	return _rows.find_custom(func(row: Array) -> bool: return row[0] == id)


func _draw_page() -> void:
	if table and _rows:
		_draw_table()
	else:
		super()


## Everybody, for whoever comes to read it.
func _draw_table() -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("0c1017"))
	_say("Season %d" % Career.now.season, Vector2(30, 33), 25)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var half := ceili(_rows.size() / 2.0)
	var row := minf(ROW, (SIZE.y - 66.0) / half)
	for column in 2:
		_draw_headings(30.0 + column * 457.0)
	for i in _rows.size():
		_draw_row(i, Vector2(30.0 + (i / half) * 457.0, 60.0 + (i % half) * row), row)
	if Career.rival():
		_say("Beating your rival pays %d extra" % Career.BEAT_RIVAL, Vector2(490, 33), 15, RED.lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT, 440)


func _draw_headings(x: float) -> void:
	for one: Array in [["Place", 6.0], ["No.", 52.0], ["Driver", 114.0]]:
		_say(one[0], Vector2(x + one[1], 54), 13, FAINT)
	_say("Points", Vector2(x + 334, 54), 13, FAINT, HORIZONTAL_ALIGNMENT_RIGHT, 100)


func _draw_row(i: int, at: Vector2, row: float) -> void:
	var id: String = _rows[i][0]
	var mine := id == Career.YOU
	var large := roundi(18.0 * minf(row / ROW * 1.12, 1.0))
	var line := row * 0.5 + large * 0.33
	_canvas.draw_rect(Rect2(at, Vector2(443, row - 1.5)), Color(YOU, 0.22) if mine else Color(1, 1, 1, 0.055))
	_canvas.draw_rect(Rect2(at, Vector2(4, row - 1.5)), _color_of(id))
	_say(str(i + 1), at + Vector2(6, line), large, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 28)
	_say(ShipBuild.plate(_numbers.get(id, 0)), at + Vector2(52, line), large - 1, FAINT)
	_canvas.draw_texture_rect(_face_of(id), Rect2(at + Vector2(81, 0.5), Vector2.ONE * (row - 2.5)), false)
	_say(_name_of(id), at + Vector2(114, line), large, YOU if mine else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 175)
	if id == Career.rival():
		_say("Rival", at + Vector2(290, line), large - 2, RED.lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT, 70)
	_say(str(int(_rows[i][1])), at + Vector2(360, line), large, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 74)
