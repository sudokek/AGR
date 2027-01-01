class_name LogoEdit
extends RefCounted
## A logo being worked on: its pieces, which of them are picked, and everything that can be done
## to those, with undo. Knows nothing of the screen.
##
## A piece with a number for its pair has a twin with the same number on the other side, which
## does whatever it does. Pieces with the same number for their group are picked together.

signal changed
signal picked_changed

const UNDO_STEPS := 200
## Seconds within which more of the same counts as one step to undo.
const SAME := 1.0
## How big a new shape is, and where its copy or its twin goes.
const NEW_SIZE := 260.0
const ASIDE := 200.0
const COPY_BY := Vector2(30, 30)
## Nearer to the middle line than this, something lies on both sides and needs no twin.
const MIDDLE := 12.0

var pieces: Array = []
## Places in `pieces`, lowest first.
var picked: Array[int] = []
## Since the last time it was saved.
var is_new := false

var _undo := []
var _redo := []
var _last := ""
var _last_at := 0


func start(with: Array) -> void:
	pieces = with
	picked = []
	_undo = []
	_redo = []
	_last = ""
	is_new = false
	changed.emit()
	picked_changed.emit()


func one() -> Dictionary:
	return pieces[picked[-1]] if picked else {}


# --- Undo ---

## Call it before something changes. Calls with the same words, soon after each other, are one step.
func remember(what := "") -> void:
	var now := Time.get_ticks_msec()
	if what == "" or what != _last or now - _last_at > SAME * 1000.0:
		_undo.append([pieces.duplicate(true), picked.duplicate()])
		if _undo.size() > UNDO_STEPS:
			_undo.pop_front()
		_redo = []
	_last = what
	_last_at = now
	is_new = true


## Takes back what was remembered last, as if it had never been done.
func forget() -> void:
	if _undo:
		_restore(_undo.pop_back())


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func undo() -> void:
	_go_back(_undo, _redo)


func redo() -> void:
	_go_back(_redo, _undo)


func _go_back(from: Array, to: Array) -> void:
	if from:
		to.append([pieces.duplicate(true), picked.duplicate()])
		is_new = true
		_restore(from.pop_back())


func _restore(was: Array) -> void:
	pieces = was[0]
	picked.assign(was[1])
	_last = ""
	changed.emit()
	picked_changed.emit()


# --- Picking ---

## Picks one and whatever is in its group. With `more`, beside what is picked already, or not any more.
func pick(at: int, more := false) -> void:
	var with: Array[int] = []
	if at >= 0:
		with.assign(range(pieces.size()).filter(func(i: int) -> bool: return i == at or pieces[at].has("group") and pieces[i].get("group") == pieces[at].group))
	if more and at >= 0:
		var rest: Array[int] = picked.filter(func(i: int) -> bool: return i not in with)
		if at not in picked:
			rest.append_array(with)
		with = rest
		with.sort()
	if with != picked:
		picked = with
		_last = ""
		picked_changed.emit()


## The topmost piece here, or -1.
func find(at: Vector2, off := 0.0) -> int:
	for i in range(pieces.size() - 1, -1, -1):
		if LogoArt.is_on(pieces[i], at, off):
			return i
	return -1


func is_picked_at(at: Vector2, off := 0.0) -> bool:
	return picked.any(func(i: int) -> bool: return LogoArt.is_on(pieces[i], at, off))


## The frame around what is picked: {at, size, turn}. That of a single piece is turned with it.
func frame() -> Dictionary:
	if picked.size() == 1:
		return {"at": one().at, "size": one().size.abs(), "turn": one().turn}
	var box := Rect2(pieces[picked[0]].at, Vector2.ZERO)
	for i in picked:
		for corner in LogoArt.corners(pieces[i]):
			box = box.expand(corner)
	return {"at": box.get_center(), "size": box.size, "turn": 0.0}


func twin_of(at: int) -> int:
	return _twins([at])[at]


## The place of the twin of each of these, or -1.
func _twins(of: Array) -> Dictionary:
	var pairs := {}
	for i: int in of:
		if pieces[i].has("pair"):
			pairs[pieces[i].pair] = []
	if pairs:
		for i in pieces.size():
			if pairs.has(pieces[i].get("pair")):
				pairs[pieces[i].pair].append(i)
	var found := {}
	for i: int in of:
		var both: Array = pairs.get(pieces[i].get("pair"), [])
		found[i] = both[0] + both[1] - i if both.size() == 2 else -1
	return found


## What is picked, and the twins of it.
func _with_twins() -> Array[int]:
	var all := {}
	var twins := _twins(picked)
	for i in picked:
		all[i] = true
		if twins[i] >= 0:
			all[twins[i]] = true
	var places: Array[int] = []
	places.assign(all.keys())
	places.sort()
	return places


# --- Changing what is picked ---

## Brings the twins along. Two that are both picked and moved off their places are twins no more.
func settle() -> void:
	var twins := _twins(picked)
	var are_picked := {}
	for i in picked:
		Logos.fit(pieces[i])
		are_picked[i] = true
	for i in picked:
		var twin: int = twins[i]
		if twin < 0:
			continue
		var like := mirrored(pieces[i])
		if not are_picked.has(twin):
			# It is in a group of its own side, if in any.
			like.erase("group")
			if pieces[twin].has("group"):
				like.group = pieces[twin].group
			pieces[twin] = like
		elif not like.at.is_equal_approx(pieces[twin].at) or not like.size.is_equal_approx(pieces[twin].size) or absf(angle_difference(deg_to_rad(like.turn), deg_to_rad(pieces[twin].turn))) > 0.001:
			pieces[i].erase("pair")
			pieces[twin].erase("pair")
	changed.emit()


static func mirrored(piece: Dictionary) -> Dictionary:
	var made := piece.duplicate()
	made.at.x = -made.at.x
	made.size.x = -made.size.x
	made.turn = fposmod(-made.turn, 360.0)
	return made


func move(by: Vector2) -> void:
	for i in picked:
		pieces[i].at += by
	settle()


## Makes it all bigger by this much, while `around` stays where it is.
func scale(by: float, around: Vector2) -> void:
	for i in picked:
		var piece: Dictionary = pieces[i]
		# Never so far that one of them would be too big or too small, as they'd lose their proportions.
		by = clampf(by, Logos.SMALLEST / minf(absf(piece.size.x), absf(piece.size.y)), Logos.BIGGEST / maxf(absf(piece.size.x), absf(piece.size.y)))
	for i in picked:
		var piece: Dictionary = pieces[i]
		piece.at = around + (piece.at - around) * by
		piece.size *= by
		if piece.has("line"):
			piece.line *= by
	settle()


func turn(by: float, around: Vector2) -> void:
	for i in picked:
		pieces[i].at = around + (pieces[i].at - around).rotated(deg_to_rad(by))
		pieces[i].turn += by
	settle()


## Makes the only one that is picked wider and higher by so much. `held` is the side that stays
## where it is, in its own frame, or nothing for its middle.
func stretch(by: Vector2, held := Vector2.ZERO) -> void:
	var piece := one()
	var was: Vector2 = piece.size.abs()
	var now := (was + by).clamp(Vector2.ONE * Logos.SMALLEST, Vector2.ONE * Logos.BIGGEST)
	piece.size = now * piece.size.sign()
	piece.at -= (held * (now - was) / 2.0).rotated(deg_to_rad(piece.turn))
	settle()


## Sets something about each of them, or takes it away with null.
func set_all(key: String, value: Variant) -> void:
	for i in picked:
		if value == null:
			pieces[i].erase(key)
		else:
			pieces[i][key] = value
	settle()


# --- Adding and taking away ---

func _free(key: String) -> int:
	return pieces.reduce(func(most: int, piece: Dictionary) -> int: return maxi(most, piece.get(key, 0)), 0) + 1


## On top of everything else. With `both`, one on the other side too. Returns whether there was room.
func add(shape: String, at: Vector2, like: Dictionary, both: bool) -> bool:
	both = both and absf(at.x) >= MIDDLE
	if pieces.size() + 1 + int(both) > Logos.MOST:
		return false
	remember()
	var piece := {"shape": shape, "at": at, "size": LogoShapes.natural(shape) * NEW_SIZE, "turn": 0.0, "color": like.get("color", Color.WHITE)}
	if both:
		piece.pair = _free("pair")
		pieces.append(mirrored(piece))
	pieces.append(piece)
	picked = [pieces.size() - 1]
	changed.emit()
	picked_changed.emit()
	return true


## Several pieces as they are, as one group. Returns whether there was room.
func add_group(made: Array) -> bool:
	if pieces.size() + made.size() > Logos.MOST:
		return false
	remember()
	var number := _free("group")
	picked = []
	for piece: Dictionary in made:
		picked.append(pieces.size())
		pieces.append(piece.merged({"group": number}))
	changed.emit()
	picked_changed.emit()
	return true


## Whether all that is picked has a twin.
func has_twins() -> bool:
	return not picked.is_empty() and -1 not in _twins(picked).values()


## Gives everything that is picked a twin, or lets the twins go their own ways.
func set_twins(on: bool) -> bool:
	var twins := _twins(picked)
	var lone := picked.filter(func(i: int) -> bool: return twins[i] < 0 and absf(pieces[i].at.x) >= MIDDLE)
	if on and (lone.is_empty() or pieces.size() + lone.size() > Logos.MOST):
		return false
	remember()
	if on:
		for from in range(lone.size() - 1, -1, -1):
			var at: int = lone[from]
			pieces[at].pair = _free("pair")
			pieces.insert(at, mirrored(pieces[at]))
			picked.assign(picked.map(func(i: int) -> int: return i + int(i >= at)))
	else:
		for i in picked:
			pieces[i].erase("pair")
			if twins[i] >= 0:
				pieces[twins[i]].erase("pair")
	changed.emit()
	picked_changed.emit()
	return true


func remove() -> void:
	if picked.is_empty():
		return
	remember()
	var gone := _with_twins()
	for i in range(gone.size() - 1, -1, -1):
		pieces.remove_at(gone[i])
	picked = []
	changed.emit()
	picked_changed.emit()


## Right over what it copies, a little aside, with twins and groups of its own.
func copy() -> bool:
	var from := _with_twins()
	if picked.is_empty() or pieces.size() + from.size() > Logos.MOST:
		return false
	remember()
	var numbers := {}
	var made: Array[int] = []
	var onto: int = from[-1] + 1
	var count := 0
	for i in from:
		var piece: Dictionary = pieces[i].duplicate()
		for key: String in ["group", "pair"]:
			if piece.has(key):
				var was := [key, piece[key]]
				if not numbers.has(was):
					numbers[was] = _free(key) + numbers.size()
				piece[key] = numbers[was]
		pieces.insert(onto + count, piece)
		if i in picked:
			made.append(onto + count)
		count += 1
	picked = made
	picked_changed.emit()
	move(COPY_BY)
	return true


## Turns it over in place, left to right.
func flip() -> void:
	if picked.is_empty():
		return
	remember()
	var middle: float = frame().at.x
	for i in picked:
		var over := mirrored(pieces[i])
		over.at.x += middle * 2.0
		pieces[i] = over
	settle()


func is_group() -> bool:
	return picked.size() > 1 and one().has("group") and picked.all(func(i: int) -> bool: return pieces[i].get("group") == one().group)


## Ties them together, or apart again, and their twins on the other side likewise.
func group() -> void:
	if picked.size() < 2:
		return
	remember()
	var apart := is_group()
	var twins := _with_twins().filter(func(i: int) -> bool: return i not in picked)
	for side: Array in [picked, twins]:
		var number := _free("group")
		for i: int in side:
			pieces[i].erase("group")
			if not apart and side.size() > 1:
				pieces[i].group = number
	settle()
	picked_changed.emit()


## One place nearer to the top, or to the bottom. Twins go along.
func lift(up: bool) -> void:
	var all := _with_twins()
	if all.is_empty() or (all[-1] == pieces.size() - 1 if up else all[0] == 0):
		return
	remember("lift")
	var order := range(all.size() - 1, -1, -1) if up else range(all.size())
	var by := 1 if up else -1
	for n: int in order:
		var i := all[n]
		var moved: Dictionary = pieces[i]
		pieces[i] = pieces[i + by]
		pieces[i + by] = moved
	picked.assign(picked.map(func(i: int) -> int: return i + by))
	changed.emit()
	picked_changed.emit()
