class_name Radio
extends CanvasLayer
## What the other drivers say during a race of the career: one short line at a time in the
## bottom left corner, over the controls if those are shown, with the face of whoever says
## it. See DriverLines.

## Seconds a line stays, how long it is quiet after it, and how long the same driver has
## nothing more to say.
const STAYS := 3.5
const QUIET := 7.0
const SAME := 25.0
## Going past somebody only counts for a remark once it has lasted this long.
const PASSED_FOR := 1.2
## Metres away at which a driver still bothers to say something.
const NEAR := 70.0
## How likely somebody says something about being passed or passing. The rival always does.
const CHATTY := 0.35
## How hard a hit has to be, in m/s.
const HARD := 4.0
## How far the card stays from the edges, also when the lap goes around the screen, from the
## controls under it, and from the right, where the speed and the energy are.
const EDGE := 24.0
const EDGE_LOOP := 60.0
const OVER_HINTS := 8.0
const RIGHT := 500.0
const FACE := 52
const BESIDE := 12
const PADDING := 10.0
const FONT := 20

var _racers: Racers
var _hud: Hud
var _rival := ""
var _card := PanelContainer.new()
var _face := Portraits.frame(FACE)
var _name := Hud._label(16, HORIZONTAL_ALIGNMENT_LEFT)
var _line := Hud._label(FONT, HORIZONTAL_ALIGNMENT_LEFT)
var _left := 0.0
var _quiet := 3.0
var _clock := 0.0
## By racer: when they last said something, and since when they are ahead of or behind the
## player, as [ahead, since when, told].
var _last := {}
var _side := {}


func start(racers: Racers, rival: String, hud: Hud) -> void:
	_racers = racers
	_rival = rival
	_hud = hud
	layer = 3
	add_child(_card)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", Garage._box(Color(0.03, 0.04, 0.08, 0.72), PADDING))
	_card.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", BESIDE)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	row.add_child(_face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	words.add_child(_name)
	words.add_child(_line)
	_name.modulate = Color(1.0, 1.0, 1.0, 0.65)
	racers.touched.connect(_on_touched)
	racers.finished_off.connect(func(who: Ship) -> void: _say(who, "out", true))


## The rival has a word before the start.
func greet() -> void:
	for who in _racers.order:
		if who.racer == _rival:
			_say(who, "grid", true)


func _process(delta: float) -> void:
	_clock += delta
	_left -= delta
	_quiet -= delta
	if _left <= 0.0:
		_card.visible = false
	else:
		_place()
	var me := _racers.player
	if not me.alive or me.finished or not _racers.running:
		return
	for who in _racers.order:
		if who == me or not who.alive:
			continue
		var ahead: bool = who.place < me.place
		var was: Array = _side.get(who.racer, [ahead, _clock, true])
		if was[0] != ahead:
			was = [ahead, _clock, false]
		if not was[2] and _clock - was[1] > PASSED_FOR:
			was[2] = true
			if who.position.distance_to(me.position) < NEAR and (who.racer == _rival or randf() < CHATTY):
				_say(who, "passes" if ahead else "passed")
		_side[who.racer] = was


func _on_touched(who: Ship, impact: float, by_player: bool) -> void:
	if by_player and impact > HARD and who.alive:
		_say(who, "hit")


## `now` says it even when somebody else was just talking.
func _say(who: Ship, moment: String, now := false) -> void:
	if not now and (_quiet > 0.0 or _clock - _last.get(who.racer, -SAME) < SAME):
		return
	var line := DriverLines.of(who.racer, moment)
	if line == "":
		return
	_last[who.racer] = _clock
	_left = STAYS
	_quiet = QUIET
	_face.texture = _racers.portrait_of(who)
	_name.text = _racers.name_of(who)
	var room := get_viewport().get_visible_rect().size.x - _edge() - RIGHT - FACE - BESIDE - PADDING * 2.0
	if _line.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x > room:
		# Too long for one line, so it is two.
		var middle := maxi(line.rfind(" ", line.length() / 2 + 4), 0)
		line = line.left(middle) + "\n" + line.substr(middle).strip_edges()
	_line.text = line
	_card.reset_size()
	_card.visible = true
	_place()


## Where it is out of the way of everything else. The settings can change that in a pause.
func _place() -> void:
	var up := maxf(_edge(), _hud.hints_top() + OVER_HINTS)
	_card.position = Vector2(_edge(), get_viewport().get_visible_rect().size.y - up - _card.size.y)


func _edge() -> float:
	return EDGE_LOOP if Settings.of("map") == "loop" else EDGE
