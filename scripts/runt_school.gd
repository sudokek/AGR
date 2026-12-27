class_name RuntSchool
extends CanvasLayer
## The driving lessons of the career's learning races: one line at the top of the screen at
## a time, when its moment comes. Nothing stops for it, and it goes once the player has done
## it or has let it be for a while.

## Each has the button it is about, or none, and what it says.
const LESSONS := {
	"throttle": ["accelerate", "Hold to speed up"],
	"steer": ["steer", "Steer. Half the stick is enough for most corners"],
	"help": ["", "Near walls a light hand helps you steer. It lets go as you get better"],
	"strafe": ["airbrakes", "Move sideways without turning. Good for gaps and walls"],
	"brake": ["brake", "Brake before the tightest corners. You get speed back fast"],
	"energy": ["", "The bar at the bottom right is your energy. Hits cost some, the glowing strips fill it"],
	"boost": ["boost", "Boost, from lap 2 on. It uses the same energy"],
	"drift": ["drift", "Hold while steering to get round tight corners"],
	"jump": ["nose", "In the air, tilt the nose until it lines up with the road below"],
	"land": ["", "The straighter you land, the less speed you lose. Far off, it costs energy too"],
	"ground": ["", "Sand slows you a little and throws up dust. Stay out of the dust of others to see"],
}
## Seconds a lesson stays when nothing comes of it, how long the player has to be at it for
## it to be done, how long it stays after that, and the wait until the next one.
const STAYS := 14.0
const DO_IT := 0.6
const GLAD := 0.9
const BETWEEN := 1.5
## Metres before a jump and before a tight corner from where those lessons come up.
const JUMP_AHEAD := 900.0
const CORNER_AHEAD := 350.0
const TIGHT := 80.0
const DONE := Color(0.45, 1.0, 0.6)

var _race: Node3D
var _all: Array = []
var _left: Array = []
var _now := ""
var _shown_for := 0.0
var _done_for := 0.0
var _wait := BETWEEN
var _glad := 0.0
var _card := PanelContainer.new()
var _row := HBoxContainer.new()


## `race` is the race it is in, and `lessons` those it goes through, in this order as far as
## their moments allow.
func start(race: Node3D, lessons: Array) -> void:
	_race = race
	race.ship.help = SteerHelp.new(race.ship, Career.race.number)
	_all = lessons.duplicate()
	# Told once, so that nobody wonders who is steering.
	if Career.race.number == 0:
		_all.insert(_all.find("steer") + 1, "help")
	_left = _all.duplicate()
	layer = 3
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.offset_top = 26
	_card.offset_bottom = 26
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", Garage._box(Color(0.03, 0.04, 0.08, 0.78), 12.0))
	_row.add_theme_constant_override("separation", 14)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_row)


## From the first lesson again, for a restart.
func again() -> void:
	_race.ship.help.again()
	_left = _all.duplicate()
	_glad = 0.0
	_end()


func _process(delta: float) -> void:
	var ship: Ship = _race.ship
	if not ship.alive or ship.finished:
		_card.visible = false
		return
	if ship.held:
		return
	if _now == "":
		_wait -= delta
		if _wait <= 0.0:
			for lesson: String in _left:
				if _is_time(lesson, ship):
					_show(lesson)
					break
		return
	_shown_for += delta
	if _glad > 0.0:
		_glad -= delta
		if _glad <= 0.0:
			_end()
		return
	_done_for += delta if _is_doing(ship) else 0.0
	if _done_for >= DO_IT:
		_glad = GLAD
		_card.modulate = DONE
	elif _shown_for >= STAYS:
		_end()


func _show(lesson: String) -> void:
	_now = lesson
	_left.erase(lesson)
	_shown_for = 0.0
	_done_for = 0.0
	for old in _row.get_children():
		_row.remove_child(old)
		old.queue_free()
	if LESSONS[lesson][0]:
		var button := ButtonHints.new()
		button.hints = [[LESSONS[lesson][0], ""]]
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size.x = ButtonHints.ICON_SIZE * Prompts.icons(LESSONS[lesson][0]).size() + 8.0
		_row.add_child(button)
	var words := Hud._label(24, HORIZONTAL_ALIGNMENT_LEFT)
	words.text = LESSONS[lesson][1]
	_row.add_child(words)
	_card.modulate = Color.WHITE
	_card.reset_size()
	_card.visible = true


func _end() -> void:
	_now = ""
	_wait = BETWEEN
	_card.visible = false


## Whether the moment for a lesson is here.
func _is_time(lesson: String, ship: Ship) -> bool:
	match lesson:
		"boost":
			return ship.boost_ready
		"drift", "brake":
			return _corner_ahead(ship)
		"jump":
			return ship.airborne or _jump_ahead(ship)
		"land":
			# Once the ship is back on the road from the jump before.
			return "jump" not in _left and not ship.airborne and not _jump_ahead(ship)
		"ground":
			return ship.feel != ""
		"help":
			return Settings.of("steer_help")
	return true


## Whether the player is at it. Those with nothing to do just stay a while.
func _is_doing(ship: Ship) -> bool:
	match _now:
		"throttle":
			return ship.controls.throttle > 0.5
		"steer":
			return absf(ship.controls.steer) > 0.2
		"strafe":
			return ship.controls.left != ship.controls.right
		"brake":
			return ship.controls.brake > 0.3
		"boost":
			return ship.boosting
		"drift":
			return bool(ship.controls.drift)
		"jump":
			return ship.airborne and absf(ship.controls.tilt) > 0.2
	return false


func _corner_ahead(ship: Ship) -> bool:
	var seg := ship.layout.piece_at(ship.s + CORNER_AHEAD)
	return absf(seg.get("turn", 0.0)) >= TIGHT


func _jump_ahead(ship: Ship) -> bool:
	for step in range(0, int(JUMP_AHEAD), 100):
		var index := ship.layout.piece_index(ship.s + step)
		if ship.layout.gap_of(index) != Vector2.ZERO and not ship.layout.on_stairs(ship.s + step):
			return true
	return false
