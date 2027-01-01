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
## Now and then somebody right behind wants to be let past, and offers something for it: at the most
## so often in a race, not before so many seconds, and once they have been there for a while.
const OFFERS := 2
const OFFERS_FROM := 25.0
const OFFERS_AT := Vector2(-55.0, -9.0)
const OFFERS_AFTER := 1.5
## How likely, each second from then on.
const OFFERS_OFTEN := 0.15
## Seconds to say yes, and after that to let them by, and how long they then keep the others off.
const ANSWER_IN := 5.0
const GETS_BY := 9.0
const GUARDS := 25.0
## How likely somebody keeps their word, by how they drive. The least of it counts.
const HONEST := {"sneaky": 0.35, "ruthless": 0.35, "gambler": 0.5, "showoff": 0.65, "reckless": 0.7, "vengeful": 0.7, "booster": 0.8, "fast starter": 0.8, "daredevil": 0.85, "blocker": 0.85, "nimble": 0.9, "patient": 0.9, "fair": 1.0}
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
## Who waits for an answer, and until when. Who has a deal, until when they have to be past, and
## whether they mean it.
var _asks: Ship
var _asks_until := 0.0
var _deal: Ship
var _deal_until := 0.0
var _means_it := false
var _offers := 0
## The last one who asked doesn't ask again.
var _asked: Ship
var _behind: Ship
var _behind_for := 0.0
var _yes := ButtonHints.new()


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
	_yes.hints = [["answer", "Yes"]]
	_yes.visible = false
	words.add_child(_yes)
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
		_drop_deal()
		return
	_deals(delta, me)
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
	if _asks:
		return
	if not now and (_quiet > 0.0 or _clock - _last.get(who.racer, -SAME) < SAME):
		return
	_put_up(who, DriverLines.of(who.racer, moment), STAYS)


func _put_up(who: Ship, line: String, stays: float) -> void:
	if line == "":
		return
	_last[who.racer] = _clock
	_left = stays
	_yes.visible = _asks != null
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


# --- Deals ---

func _deals(delta: float, me: Ship) -> void:
	if _asks:
		if _clock > _asks_until or not _asks.alive or _asks.place < me.place:
			_asks = null
			_left = 0.0
		return
	if _deal:
		if not _deal.alive or _deal.finished:
			_drop_deal()
		elif _deal.raced() > me.raced() + 8.0 * me.layout.big:
			if _means_it:
				_deal.pilot.guards_until = _racers.clock + GUARDS
			else:
				_deal.pilot.guards = null
			_put_up(_deal, DriverLines.of("_deals", "kept" if _means_it else "broke"), STAYS)
			_deal = null
		elif _clock > _deal_until:
			_put_up(_deal, DriverLines.of("_deals", "late"), STAYS)
			_drop_deal()
		return
	if _offers >= OFFERS or _racers.clock < OFFERS_FROM or _quiet > 0.0:
		return
	var close: Ship = null
	for other in _racers.near(me, -OFFERS_AT.x):
		if other.gap < OFFERS_AT.y and other.ship != _asked and _would_deal(other.ship, me):
			close = other.ship
			break
	_behind_for = _behind_for + delta if close and close == _behind else 0.0
	_behind = close
	if close and _behind_for > OFFERS_AFTER and randf() < OFFERS_OFTEN * delta and Prompts.icons("answer"):
		_offers += 1
		_behind_for = 0.0
		_asks = close
		_asked = close
		_asks_until = _clock + ANSWER_IN
		_put_up(close, DriverLines.of("_deals", "offer"), ANSWER_IN)


## Nobody offers anything to somebody they can't stand, and the champion never says a word.
func _would_deal(who: Ship, me: Ship) -> bool:
	return who.pilot != null and who.racer != Career.CHAMPION and who.racer != _rival and not who.finished and not who.pilot._has_feud(me) and not who.pilot._angry.has(me) and who.velocity.x > me.velocity.x - 6.0


func _unhandled_input(event: InputEvent) -> void:
	if _asks and event.is_action_pressed("answer"):
		get_viewport().set_input_as_handled()
		say_yes()


func say_yes() -> void:
	_deal = _asks
	_asks = null
	_deal_until = _clock + GETS_BY
	var word := 0.95
	for tag: String in Pilot.file().ships.get(_deal.racer, {}).get("driving", []):
		word = minf(word, HONEST.get(tag, 1.0))
	_means_it = randf() < word
	# On the way past there is peace, whatever comes after it.
	_deal.pilot.guards = _racers.player
	_deal.pilot.guards_until = _racers.clock + GETS_BY
	_put_up(_deal, DriverLines.of("_deals", "yes"), STAYS)


func _drop_deal() -> void:
	if _asks:
		_asks = null
		_left = 0.0
	if _deal and _deal.pilot:
		_deal.pilot.guards = null
	_deal = null


## Where it is out of the way of everything else. The settings can change that in a pause.
func _place() -> void:
	var up := maxf(_edge(), _hud.hints_top() + OVER_HINTS)
	_card.position = Vector2(_edge(), get_viewport().get_visible_rect().size.y - up - _card.size.y)


func _edge() -> float:
	return EDGE_LOOP if Settings.of("map") == "loop" else EDGE
