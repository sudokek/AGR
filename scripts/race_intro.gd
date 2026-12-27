class_name RaceIntro
extends CanvasLayer
## How the broadcast begins a race of a cup, or a duel: all of them on their way round to the
## grid, with the name of the map, then whoever everybody came to see, and then the player. It
## is filmed from the audience, by a drone and from beside the road (RaceFilm). Any button skips
## it. The countdown and the music wait until it is over.

signal over

## A part takes at least this long, and so long for each thing that is said in it (s).
const SHORTEST := 4.4
const TURN := 1.6
## A trigger counts as pressed from here on, and as let go below this.
const TRIGGER := Vector2(0.3, 0.5)
## A press that was still meant for the menu before doesn't count (s).
const DEAF := 0.3
const BAND := 64.0
## How wide what the booth says is, and how high one line of it.
const TALK := 860.0
const ROW := 52.0
## How fast they fly for it over the ground (m/s), and how far one is behind the next (m).
const PACE := 230.0
const APART := 11.0
## The speed their flames and their sound go by.
const FLAMES := 135.0
## How much of the first and the last part is over when they come past the camera.
const PASSES := Vector2(0.62, 0.55)
const STRIP := 128.0
const EDGE := 64.0

var _race: Node3D
var _camera: ChaseCamera
var _racers: Racers
var _road: TrackLayout
var _star: Ship
## All of them as they stand on the grid: Racers ranks them anew while they fly for this.
var _grid: Array[Ship] = []
var _map := {}
var _time := 0.0
## Seconds until each part ends: the map, the star, the player.
var _ends: Array[float] = []
## The triggers that are held down.
var _held := {}
## Where whoever is filmed is when each part begins, and where the camera beside the road is.
var _starts: Array[float] = [0.0, 0.0, 0.0]
var _eyes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _shown := -1
## What the booth says in each part.
var _talks: Array[Array] = []
var _side := 1.0
var _was := Vector3.INF
var _canvas := Control.new()


## Whether the race that is about to begin is on television.
static func wanted() -> bool:
	return Career.racing() and Career.race.kind != "small"


## Billions who watch the career's race.
static func viewers() -> float:
	return GarageFeed.VIEWERS.get(Career.race.get("cup", ""), GarageFeed.VIEWERS[""])


func start(race: Node3D, camera: ChaseCamera, racers: Racers, road: TrackLayout) -> void:
	_race = race
	_camera = camera
	_racers = racers
	_road = road
	_map = GarageCareer.map_of(TrackLayout.current_path)
	_grid = racers.order.duplicate()
	_star = _find_star()
	_talks = [Announcers.opening(_map_name(), str(_map.get("planet", ""))), Announcers.about_star(_star.racer), Announcers.about_you()]
	for talk in _talks:
		_ends.append((_ends[-1] if _ends else 0.0) + maxf(SHORTEST, 0.75 + talk.size() * TURN))
	for axis: JoyAxis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_held[axis] = Input.get_connected_joypads().any(func(pad: int) -> bool: return Input.get_joy_axis(pad, axis) > TRIGGER.x)
	layer = 5
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	_camera.set_physics_process(false)
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.set_cull_mask_value(10, true)
	_camera.filmed = true
	for ship in _grid:
		ship.set_physics_process(false)
		# They go by the same clock as the camera and the words here.
		ship.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_find_places()
	_fly(0.0)
	_see(0.0)


## The seat that sees the most of a plain piece of road, and two more such pieces.
func _find_places() -> void:
	var seats := CrowdSeats.new(_race.track)
	var best := 0.0
	var before := PACE * _long(0) * PASSES.x
	var from := RaceTape._stretch(_road) + 500.0
	_eyes[0] = RaceFilm.post(_road, from, 1.0)
	for seat in seats.seats:
		if seats.sees(seat, seat.s) and _road._is_plain(maxf(seat.s - before, 0.0), minf(seat.s + 120.0, _road.length)):
			var most: float = minf(-seat.from, before) + minf(seat.to, 120.0)
			if most > best:
				best = most
				from = seat.s
				_eyes[0] = seat.eye
	_starts[0] = from - before
	_starts[1] = _open_stretch(1)
	_starts[2] = _open_stretch(2)
	_side = -1.0 if _star.x > 0.0 else 1.0
	_eyes[2] = RaceFilm.post(_road, _starts[2] + PACE * _long(2) * PASSES.y, -1.0 if _racers.player.x > 0.0 else 1.0)


## A plain piece of road with as little as can be over it, which a drone would fly into, and
## with no roof if there is any such piece.
func _open_stretch(part: int) -> float:
	var over: Array = _race.track.passes().filter(func(thing: Vector3) -> bool: return int(thing.z) == RaceSounds.LARGE)
	var best := 0.0
	var least := INF
	for i in 16:
		var s := RaceTape._stretch(_road)
		var many := over.filter(func(thing: Vector3) -> bool: return thing.x > s - 60.0 and thing.x < s + PACE * _long(part) + 60.0).size()
		for k in int(PACE * _long(part) / 20.0) + 1:
			var at := fposmod(s + k * 20.0, _road.length)
			if _road.in_pipe(at) or _road.piece_at(at).get("tunnel", false) and not _road.big_at(at):
				many += 100
				break
		if many < least:
			least = many
			best = s
	return best


func _long(part: int) -> float:
	return _ends[part] - (_ends[part - 1] if part > 0 else 0.0)


## Whom this part is about: the first of them all, the star, the player.
func _filmed(part: int) -> Ship:
	return [_grid[0], _star, _racers.player][part]


## The other one of a duel, and otherwise the first of the season or the champion before that.
func _find_star() -> Ship:
	var ids: Array = [Career.race.get("racer", "")]
	if Career.now.points:
		ids.append_array(GarageCareer.first_racers(3))
	ids.append(CareerShedShow.CHAMPION)
	for id: String in ids:
		for ship in _grid:
			if ship != _racers.player and ship.racer == id:
				return ship
	return _grid[0]


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		var axis: JoyAxis = event.axis
		if not _held.has(axis):
			return
		var pressed: bool = event.axis_value > TRIGGER.y and not _held[axis]
		if pressed or event.axis_value < TRIGGER.x:
			_held[axis] = pressed
		if pressed and _time > DEAF:
			get_viewport().set_input_as_handled()
			_finish()
		return
	var button := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if button:
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and _time > DEAF:
			_finish()


func _finish() -> void:
	set_process(false)
	set_process_input(false)
	_camera.filmed = false
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_camera.set_physics_process(true)
	for ship in _grid:
		ship.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	# The race begins in the order that was just shown.
	_racers.next_grid = _grid
	over.emit()
	queue_free()


func _process(delta: float) -> void:
	# A map that has just been put up takes a moment to be drawn.
	_time += minf(delta, 0.05)
	if _time >= _ends[-1]:
		_finish()
		return
	_fly(delta)
	_see(delta)
	_canvas.queue_redraw()


func _part() -> int:
	return _ends.find_custom(func(end: float) -> bool: return _time < end)


## How far the part that is on has come, 0 to 1.
func _share() -> float:
	var part := maxi(_part(), 0)
	var from := _ends[part - 1] if part > 0 else 0.0
	return clampf((_time - from) / (_ends[part] - from), 0.0, 1.0)


## Puts all of them where they are by now, in the order of the grid.
func _fly(delta: float) -> void:
	var part := _part()
	if part < 0:
		return
	var middle := _filmed(part)
	var s := _starts[part] + _share() * _long(part) * PACE
	for i in _grid.size():
		var ship := _grid[i]
		var on := fposmod(s + (_grid.find(middle) - i) * APART, _road.length)
		ship.s = on
		ship.velocity = Vector2(FLAMES, 0.0)
		ship.turn_input = clampf(_road.turn_curve(on) * 110.0, -0.8, 0.8)
		ship._place(delta)
		ship._animate_flames(1.0, delta)
	if part != _shown:
		_shown = part
		_was = Vector3.INF


func _see(delta: float) -> void:
	var part := maxi(_part(), 0)
	var ship := _filmed(part)
	var at := ship.global_transform.orthonormalized()
	var eye := _eyes[part]
	var to := at.origin
	var up := Vector3.UP
	if part == 1:
		var shot := RaceFilm.beside(true, _share(), _side, ship.x)
		eye = at * (shot[0] as Vector3)
		to = at * (shot[1] as Vector3)
		up = at.basis.y
		_camera.fov = shot[2]
	else:
		_camera.fov = RaceFilm.zoom(eye.distance_to(to), 2.1 if part == 0 else 1.0)
	_camera.look_at_from_position(eye, to, up)
	_camera.film_moves = (eye - _was) / delta if _was.is_finite() and delta > 0.0 else Vector3.ZERO
	_was = eye


# --- What is written over it ---

func _draw_all() -> void:
	var size := _canvas.size
	var low := size.y - BAND
	_canvas.draw_rect(Rect2(0, low, size.x, BAND), Color(PlaceScreen.INK, 0.94))
	_canvas.draw_rect(Rect2(0, low, 128, BAND), PlaceScreen.RED)
	_say("LIVE", Vector2(0, low + 44), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 128)
	var many := PlaceScreen.watching(viewers())
	var room := size.x - EDGE - _wide(many, 28) - 32.0 - 156.0
	var title := str(Career.race.name)
	var high := 28
	while high > 14 and _wide(title, high) > room:
		high -= 1
	_say(title, Vector2(156, low + 43), high, Color.WHITE)
	_say(many, Vector2(size.x - EDGE - 520, low + 43), 28, PlaceScreen.YOU, HORIZONTAL_ALIGNMENT_RIGHT, 520)
	_say("Any button skips", Vector2(size.x - EDGE - 300, 52), 20, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_draw_talk(_part())
	if _part() >= 0:
		var words := _strip_words(_part())
		_strip(words[0], words[1], [PlaceScreen.RED, GarageHall.team_color(_star.racer), GarageKit.color_of(Career.now.ship)][_part()], Portraits.of(_star.racer) if _part() == 1 else null)


## The two lines of the strip on the left.
func _strip_words(part: int) -> Array[String]:
	match part:
		0:
			return [_map_name(), str(_map.get("planet", ""))]
		1:
			return [Career.name_of(_star.racer), _about_star()]
	return [Announcers.call_name(Career.YOU), _about_player()]


## How far to the right the strip goes, the face in it included.
func _strip_wide(title: String, note: String, face: bool) -> float:
	return EDGE + (STRIP + 26.0 if face else 0.0) + maxf(_wide(title, 62), _wide(note, 30)) + 60.0


## What the two in the booth say, one line under the other, to the right of the strip, or over
## it where the screen has no room for both.
func _draw_talk(part: int) -> void:
	if part < 0 or _talks[part].is_empty():
		return
	var turns := _talks[part]
	var step := (_long(part) - 0.9) / turns.size()
	var time := _share() * _long(part)
	var left := _canvas.size.x - TALK - EDGE
	var top := _canvas.size.y - BAND - 24.0 - turns.size() * ROW
	var strip := _strip_words(part)
	if _strip_wide(strip[0], strip[1], part == 1) + 16.0 > left - 16.0:
		top -= STRIP + 32.0
	for i in turns.size():
		var since := time - 0.15 - i * step
		if since < 0.0:
			break
		var tint := PlaceScreen.YOU if turns[i][0] == turns[0][0] else PlaceScreen.OTHER
		var y := top + i * ROW + 10.0 * (1.0 - minf(since / 0.12, 1.0))
		_canvas.draw_rect(Rect2(left, y, TALK, ROW - 6), Color(PlaceScreen.INK, 0.88))
		_canvas.draw_rect(Rect2(left, y, 6, ROW - 6), tint)
		_say(str(turns[i][0]).to_upper(), Vector2(left + 20, y + 32), 22, tint)
		var words: String = turns[i][1]
		var high := 26
		while high > 14 and _wide(words, high) > TALK - 130:
			high -= 1
		_say(words, Vector2(left + 112, y + 33), high, Color.WHITE)


func _map_name() -> String:
	return str(_map.get("name", Career.track_name(TrackLayout.current_path.get_file().get_basename())))


func _about_star() -> String:
	if Career.race.kind == "duel":
		return "%s credits are on the line" % Career.count(Career.race.stake)
	var at := Career.ranked(Career.now.points).find_custom(func(row: Array) -> bool: return row[0] == _star.racer)
	if Career.now.points:
		return "Season leader" if at == 0 else "%s in the standings" % Hud.nth(at + 1)
	return "Reigning champion" if Career.now.crown == _star.racer else "One to watch"


func _about_player() -> String:
	var place := "starts %s" % Hud.nth(_grid.find(_racers.player) + 1)
	if Career.now.crown == Career.YOU:
		return "Reigning champion, %s" % place
	if not Career.now.points.has(Career.YOU):
		return "Debut season, %s" % place if Career.now.season == 1 else "Season %d, %s" % [Career.now.season, place]
	return "%s in the standings, %s" % [Hud.nth(Career.standing(Career.now.points)), place]


func _strip(title: String, note: String, color: Color, face: Texture2D = null) -> void:
	var share := _share()
	# In from the left, and gone again just before the next part.
	var slides := (1.0 - ease(clampf(share / 0.12, 0.0, 1.0), 0.3)) + ease(clampf((share - 0.94) / 0.06, 0.0, 1.0), 3.0)
	var x := EDGE + (STRIP + 26.0 if face else 0.0)
	var wide := _strip_wide(title, note, face != null)
	var off := -slides * (wide + 40.0)
	var top := _canvas.size.y - BAND - STRIP - 44.0
	_canvas.draw_colored_polygon([Vector2(off, top), Vector2(off + wide, top), Vector2(off + wide - 34, top + STRIP), Vector2(off, top + STRIP)], Color(color.darkened(0.68), 0.95))
	_canvas.draw_colored_polygon([Vector2(off + wide, top), Vector2(off + wide + 16, top), Vector2(off + wide - 18, top + STRIP), Vector2(off + wide - 34, top + STRIP)], color.lightened(0.2))
	if face:
		_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_canvas.draw_texture_rect(face, Rect2(off + EDGE, top, STRIP, STRIP), false)
	_say(title, Vector2(off + x, top + 70), 62, Color.WHITE)
	_say(note, Vector2(off + x + 2, top + 109), 30, color.lerp(Color.WHITE, 0.75))


static func _wide(text: String, high: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x


func _say(text: String, at: Vector2, high: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	_canvas.draw_string(ThemeDB.fallback_font, at, text, align, wide, high, color)
