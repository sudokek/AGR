class_name FirstKeys
extends HBoxContainer
## The keys of somebody who has never raced, along the bottom of their first races in the Arcade:
## the same pictures as the controls in the settings. Each goes for good the first time it is used,
## and all of them once a race has been driven to its end. Boost comes when it can be used.

const SHOWN := {"accelerate": "Accelerate", "steer": "Steer", "brake": "Brake", "drift": "Drift", "airbrakes": "Strafe", "boost": "Boost"}
const USED := Color(0.45, 1.0, 0.6)
## Seconds it stays lit, and until it is gone then.
const LIT := 0.35
const FADES := 0.4

var _ship: Ship
var _left := {}


func start(ship: Ship) -> void:
	_ship = ship
	add_theme_constant_override("separation", 20)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in SHOWN:
		if id not in Settings.to_learn:
			continue
		var key := ButtonHints.new()
		key.hints = [[id, SHOWN[id]]]
		# On one line, however many pictures it has.
		key.custom_minimum_size.x = ButtonHints.ICON_SIZE * Prompts.icons(id).size() + 24.0 + 9.5 * SHOWN[id].length()
		key.visible = id != "boost"
		add_child(key)
		_left[id] = key


func _process(_delta: float) -> void:
	visible = not Settings.of("hints")
	# It stands on its brakes until the start.
	if _ship.held:
		return
	if _ship.finished:
		Settings.learned(Settings.to_learn)
		queue_free()
		return
	for id: String in _left.keys():
		var key: ButtonHints = _left[id]
		if id == "boost":
			if _ship.boost_ready and not key.visible:
				key.show()
				if _left.size() == 1:
					# The only one left stands where the first one was.
					move_child(key, 0)
		if _is_used(id):
			_left.erase(id)
			Settings.learned([id])
			key.modulate = USED
			# Its place stays empty, so that the others don't jump.
			var going := key.create_tween()
			going.tween_interval(LIT)
			going.tween_property(key, "modulate:a", 0.0, FADES)


func _is_used(id: String) -> bool:
	var now := _ship.controls
	match id:
		"accelerate":
			return now.throttle > 0.5
		"steer":
			return absf(now.steer) > 0.2
		"brake":
			return now.brake > 0.3
		"drift":
			return bool(now.drift)
		"airbrakes":
			return now.left != now.right
	return _ship.boosting
