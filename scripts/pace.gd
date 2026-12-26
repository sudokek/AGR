class_name Pace
extends RefCounted
## When a ship was where: the time at every few metres of a race. With that, how far apart
## two ships are can be said in seconds: how long ago the one ahead was where the one
## behind is now.

const STEP := 10.0

## The times at the marks from the first one it came to.
var _times := PackedFloat64Array()
var _first := 0
var _at := NAN
var _then := 0.0


func note(at: float, time: float) -> void:
	if is_nan(_at):
		_first = ceili(at / STEP)
	else:
		var next := (_first + _times.size()) * STEP
		while next <= at:
			_times.append(lerpf(_then, time, clampf(inverse_lerp(_at, at, next), 0.0, 1.0)) if at > _at else time)
			next += STEP
	_at = at
	_then = time


## When it was there. NAN from before its first mark, and INF if it isn't there yet.
func when(at: float) -> float:
	var mark := at / STEP - _first
	if is_nan(_at) or mark < 0.0:
		return NAN
	var i := int(mark)
	if i + 1 < _times.size():
		return lerpf(_times[i], _times[i + 1], mark - i)
	if i >= _times.size() or at > _at:
		return INF
	# Since its last mark.
	return lerpf(_times[i], _then, clampf(inverse_lerp((_first + i) * STEP, _at, at), 0.0, 1.0)) if _at > (_first + i) * STEP else _then
