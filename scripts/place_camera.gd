class_name PlaceCamera
extends Camera3D
## A camera that glides from one thing in a place to the next, round whatever it looks at. It
## can be sent on while it is still on its way, and it never stands quite still.

## How far it sways by itself (radians), and how fast.
const SWAY := 0.004
const TEMPO := 0.23

## About how long a glide takes (s).
var pace := 0.9
## What it looks at, how it stands to that (how far round, how high, how far away), how wide
## it sees and how far to the side what it looks at is: where it is, where to, and how fast.
var _now := PackedFloat64Array()
var _goal := PackedFloat64Array()
var _speed := PackedFloat64Array()
var _time := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	far = 5000.0
	near = 0.1


## Glides to `eye`, looking at `aim`. `side` moves the picture over, so that what it looks at is
## left (above 0) or right (below 0) of the middle, as a share of the picture's height. Straight
## there with `at_once`.
func go(eye: Vector3, aim: Vector3, wide := 50.0, side := 0.0, at_once := false) -> void:
	var out := eye - aim
	var round_it := atan2(out.x, out.z)
	if not _now.is_empty():
		# The short way round.
		round_it = _now[3] + wrapf(round_it - _now[3], -PI, PI)
	_goal = [aim.x, aim.y, aim.z, round_it, asin(clampf(out.y / maxf(out.length(), 0.001), -1.0, 1.0)), out.length(), wide, side]
	if at_once or _now.is_empty():
		_now = _goal.duplicate()
		_speed.resize(_goal.size())
		_speed.fill(0.0)
	_stand()


## Whether it has as good as arrived.
func arrived() -> bool:
	for i in _goal.size():
		if absf(_goal[i] - _now[i]) > 0.02:
			return false
	return true


func _process(delta: float) -> void:
	if _goal.is_empty():
		return
	_time += delta
	# A spring that never swings past its goal.
	var stiff := 5.6 / maxf(pace, 0.01)
	var fade := exp(-stiff * delta)
	for i in _goal.size():
		var off := _now[i] - _goal[i]
		var push := (_speed[i] + stiff * off) * delta
		_now[i] = _goal[i] + (off + push) * fade
		_speed[i] = (_speed[i] - stiff * push) * fade
	_stand()


func _stand() -> void:
	var aim := Vector3(_now[0], _now[1], _now[2])
	var way := Vector3(sin(_now[3]) * cos(_now[4]), sin(_now[4]), cos(_now[3]) * cos(_now[4]))
	fov = _now[6]
	h_offset = _now[7] * 2.0 * _now[5] * tan(deg_to_rad(fov) * 0.5)
	look_at_from_position(aim + way * maxf(_now[5], 0.1), aim, Vector3.UP)
	var sway := SWAY * Settings.share("shake")
	basis = basis * Basis.from_euler(Vector3(sin(_time * TAU * TEMPO * 0.7) * sway, sin(_time * TAU * TEMPO * 0.41) * sway, 0.0))
