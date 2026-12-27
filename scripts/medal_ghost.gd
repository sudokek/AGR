class_name MedalGhost
extends Ghost
## In Time Trial, the next medal the player doesn't have yet: the run of the racer who set
## that time drives along in the medal's color, beside the player's own ghost. Only once
## the player's best time comes near it, so there is never one without a best time.

## Seconds the best time may be behind the medal's, for one lap and for three.
const REACH := {false: 3.0, true: 10.0}

var _own: Ghost
var _runs: Array = []
var _player_best := 0.0
## Which of the runs is under way, or -1.
var _medal := -1


## Goes along with the player's own ghost from now on. `best` is their best time, 0 for none.
func chase(own: Ghost, runs: Array, best: float) -> void:
	_own = own
	_track = own._track
	_kind = own._kind
	_every = Medals.EVERY
	_runs = runs
	visible = false
	learn(best)


## The player's best time is this now.
func learn(best: float) -> void:
	_player_best = best
	var next := Medals.earned(_runs, best) + 1
	if best <= 0.0 or next >= _runs.size() or best - _runs[next].time > REACH[_kind]:
		_medal = -1
	elif next != _medal:
		_medal = next
		_best = Medals.notes_of(_track, _runs[next])
		_color = Color(Medals.COLORS[next], COLOR.a)
		_dress({"ship": _runs[next].racer})
	if _medal < 0:
		_best.clear()


## Into a new lap, or off at GO!. `time` is that of the one just driven, or 0.
func next_lap(time: float) -> void:
	if time > 0.0 and (_player_best <= 0.0 or time < _player_best):
		learn(time)
	_clock = 0.0
	_show()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _clock < 0.0:
		return
	_show()
	_clock += delta


## One that the player picked by hand drives alone.
func _show() -> void:
	super()
	visible = visible and not _own._is_picked
