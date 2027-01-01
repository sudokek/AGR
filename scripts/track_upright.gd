class_name TrackUpright
extends RefCounted
## Rolls the road back upright where it has to be: at the end of the lap, and before jumps, stairs,
## drops and splits. However far a corkscrew before that was turned, the lap can be finished.
## What it adds is a barrel roll, which runs straight on, so it takes the place of a bit of
## straight road and nothing else moves. Editor only.

## Metres of road for a whole roll, and the least for any, as the editor has them.
const WHOLE := 240.0
const LEAST := 40.0
## Level road that stays before the start line, for the grid (m).
const GRID := 200.0


## How far over the road is after so many rolls, in rolls: above -0.5, up to 0.5, and 0 is upright.
static func tilt(rolls: float) -> float:
	var over := rolls - ceilf(rolls - 0.5)
	return over if absf(over) > 0.0015 else 0.0


## How often a piece rolls over in all.
static func rolls_of(seg: Dictionary) -> float:
	if seg.has("paths"):
		return rolls_in(seg.paths[0])
	return seg.get("rolls", 1.0) if seg.get("type", "") == "corkscrew" else 0.0


static func rolls_in(pieces: Array) -> float:
	var sum := 0.0
	for seg: Dictionary in pieces:
		sum += rolls_of(seg)
	return sum


## The roll that puts a road upright again which is that far over, the short way round.
static func roll_back(over: float) -> Dictionary:
	return {"type": "corkscrew", "length": maxf(roundf(WHOLE * absf(over)), LEAST), "rolls": -over, "still": true}


## A track's pieces with the rolls that are missing: {pieces, added, longer}. `added` is where the new
## ones are, and `longer` says that there was no straight for one, so that the lap has to be joined
## up again. The end of a road that isn't a lap yet stays as it is.
static func mended(from: Array, is_lap: bool) -> Dictionary:
	var made := {"pieces": from.duplicate(true), "added": [], "longer": false}
	var list: Array = made.pieces
	var rolled := 0.0
	var since := 0
	var i := 0
	while i < list.size() or i == list.size() and is_lap:
		var at_end := i == list.size()
		var over := tilt(rolled)
		if over and (at_end or list[i].has("paths") or list[i].get("type", "") in ["jump", "drop", "stairs"]):
			var before := list.size()
			_put(made, since, i, roll_back(over))
			i += list.size() - before
			rolled = 0.0
		if at_end:
			break
		if rolls_of(list[i]):
			rolled += rolls_of(list[i])
			since = i + 1
		i += 1
	return made


## Puts a roll in before a piece, or before the end: into the last straight since the road was
## tilted that is long enough, or else between two pieces.
static func _put(made: Dictionary, since: int, before: int, roll: Dictionary) -> void:
	var list: Array = made.pieces
	for i in range(before - 1, since - 1, -1):
		var stays := GRID if i == list.size() - 1 and before == list.size() else 0.0
		var seg: Dictionary = list[i]
		if not _has_room(seg) or seg.length < roll.length + stays + TrackShaper.MIN_LENGTH:
			continue
		for key: String in ["open", "layer", "layer_set"]:
			if seg.has(key):
				roll[key] = seg[key]
		if stays:
			list.insert(i + 1, seg.merged({"length": stays}, true))
		seg["length"] = snappedf(seg.length - roll.length - stays, 0.001)
		list.insert(i + 1, roll)
		made.added.append(i + 1)
		return
	made.longer = true
	var at := before
	if before == list.size():
		# Not where the grid stands.
		if before - 1 >= since:
			at = before - 1
		else:
			list.append({"type": "straight", "length": GRID})
	list.insert(at, roll)
	made.added.append(at)


static func _has_room(seg: Dictionary) -> bool:
	return TrackShaper.is_plain(seg) and not seg.has("paths") and not ["bank", "hop", "dip", "tunnel", "pipe", "ground", "true_lean"].any(func(key: String) -> bool: return seg.has(key) and seg[key])
