class_name TrackLayers
extends RefCounted
## Keeps the roads of a track apart where they cross, for the track editor. As the
## track's `crossings` says, one road goes over the other on a level of its own,
## the earlier one hops over the later one, or they share the ground.
##
## Every piece has a level ("layer"): 0 is the ground, 1 is one road up. A piece is
## flat on its level, and the road next to it does the climbing. Levels that were
## picked by hand ("layer_set") stay. The others are worked out afresh every time.

## Metres from one level to the next.
const HEIGHT := 30.0
## How far above a road the next one up passes, at the least.
const CLEAR := 18.0
## A road that climbs is at least this many times as long as it goes up. Where
## that leaves two roads in each other's way, it may be as steep as the second.
const GENTLE := 6.0
const STEEP := 4.0
const HIGHEST := 6
const TRIES := 40
## For a hop: how deep and how long the hollow is that the other road passes
## through, and the shortest it may be.
const DIP := 14.0
const DIP_LENGTH := 260.0
const DIP_LEAST := 170.0
## How squarely two roads have to cross for one to hop over the other, as the
## sine of the angle between them. Any less and the gap isn't long enough.
const SQUARE := 0.77
## A hop may sit this far from the middle of the road below.
const HOP_SLACK := 20.0
## Road that stays as it is before the start line, where the grid stands, and
## after it.
const GRID := 130.0
const START := 150.0
## Lifting one of two roads has to put this many more metres between them. If it
## doesn't, the other one came up with it and they can't be kept apart.
const GAINED := 1.0
## What was done about two roads that meet.
enum {CANT, HOPPED, FIRST_UP, SECOND_UP}


## The pieces with every crossing seen to. Roads that can't be kept apart stay
## as they are, and `crossing` still finds them.
static func settle(pieces: Array, how: String) -> Array:
	return _settled(pieces, how).pieces


## The same, or [] if two roads still run into each other afterwards.
static func uncross(pieces: Array, how := "stack") -> Array:
	var made := _settled(pieces, how)
	return made.pieces if made.solved else []


## The same again, with what was in the way: {pieces, solved, stuck, let_go}.
## `stuck` is the two pieces that couldn't be kept apart, each as (split, path,
## place in that row), or [] if that isn't what went wrong. `let_go` is how many
## pieces lost the level that was picked for them, as the road can't climb to it.
static func tried(pieces: Array, how: String) -> Dictionary:
	return _settled(pieces, how)


static func _settled(pieces: Array, how: String) -> Dictionary:
	var bare := _bare(pieces, true)
	var let_go := _let_go(bare)
	var made := _resolve(bare, how, bare == pieces, GENTLE)
	if not made.solved:
		var steeper := _resolve(bare, how, bare == pieces, STEEP)
		if steeper.solved or made.pieces.is_empty():
			made = steeper
	if not made.solved and _all(pieces).any(func(seg: Dictionary) -> bool: return seg.has("bridge")):
		# Bridges from before there were levels may still be what it takes.
		var kept := _resolve(_bare(pieces, false), how, false, STEEP)
		if kept.solved or made.pieces.is_empty():
			made = kept
	if made.pieces.is_empty():
		made["pieces"] = pieces
	made["let_go"] = let_go
	return made


## Takes back the levels picked by hand that the road can no longer climb to, in
## the lap and in every path, so that the rest can still be worked out. Says how
## many pieces that were.
static func _let_go(pieces: Array) -> int:
	var count := _let_go_in(pieces, true, false)
	for seg: Dictionary in pieces:
		for path: Array in seg.get("paths", []):
			count += _let_go_in(path, false, true)
	return count


static func _let_go_in(list: Array, closed: bool, is_path: bool) -> int:
	var count := 0
	# Nothing is picked for the ends of a row: the start line and the grid stay on
	# the ground, and the ends of a path level with the road they leave.
	if closed or is_path:
		for i: int in [0, list.size() - 1]:
			if list[i].get("layer_set", false):
				list[i].erase("layer_set")
				list[i].erase("layer")
				count += 1
	if not _heights(list, closed, is_path, STEEP).is_empty():
		return count
	var picked := range(list.size()).filter(func(i: int) -> bool: return list[i].get("layer_set", false))
	# One piece is usually all that is in the way.
	for i: int in picked:
		var trial := list.duplicate(true)
		trial[i].erase("layer_set")
		trial[i].erase("layer")
		if not _heights(trial, closed, is_path, STEEP).is_empty():
			picked = [i]
			break
	for i: int in picked:
		list[i].erase("layer_set")
		list[i].erase("layer")
	return count + picked.size()


## A track's layout from its pieces, for looking at what crosses what.
static func build(pieces: Array, how: String) -> TrackLayout:
	var layout := TrackLayout.new()
	layout.crossings = how
	layout.segments = pieces
	layout.rebuild()
	return layout


## The two pieces of a track that run into each other, or [].
static func crossing(pieces: Array, how: String) -> Array:
	var layout := build(pieces, how)
	return layout.find_overlap(Track.CLEARANCE) if layout.errors.is_empty() else [0, 0]


## How many pieces of a track have something, in its splits' paths too.
static func count(pieces: Array, key: String) -> int:
	return _all(pieces).filter(func(seg: Dictionary) -> bool: return seg.has(key)).size()


## The pieces without anything that was worked out here.
static func bare(pieces: Array) -> Array:
	return _bare(pieces, true)


## Whether the road of a row can climb to every level that was picked for it.
static func reachable(list: Array, closed: bool, is_path: bool) -> bool:
	return not _heights(_bare(list, true), closed, is_path, STEEP).is_empty()


## Every piece of a track, with the pieces of its splits' paths.
static func _all(pieces: Array) -> Array:
	var all := []
	for seg: Dictionary in pieces:
		all.append(seg)
		for path: Array in seg.get("paths", []):
			all.append_array(path)
	return all


## A copy without anything that was worked out here before.
static func _bare(pieces: Array, bridges_too: bool) -> Array:
	var bare := pieces.duplicate(true)
	for seg: Dictionary in _all(bare):
		for key: String in ["climb", "hop", "dip"]:
			seg.erase(key)
		if not seg.get("layer_set", false):
			seg.erase("layer")
		if bridges_too and seg.erase("bridge"):
			seg.erase("hill")
			seg.erase("humps")
			if seg.get("type", "") == "hill":
				seg["type"] = "straight"
	return bare


## Parts every pair of roads that meet, one at a time, until none do: {pieces,
## solved, stuck}. The pieces are the lap as far as it got, or [] if it wouldn't
## join. Two roads that can't be parted are left as they were found, and `stuck`
## says which pieces they are. `gentle` is how many times as long as it goes up a
## climb has to be.
static func _resolve(from: Array, how: String, joined: bool, gentle: float) -> Dictionary:
	var work := from.duplicate(true)
	var best := []
	var solved := false
	var stuck := []
	# The lap as it was before anything was done about a pair of pieces.
	var found := {}
	# The lift that was just made, to see what it did: {pair, up, other, gap}.
	var lifted := {}
	for attempt in TRIES:
		var before := work.duplicate(true)
		if not climb(work, true, false, gentle) or work.any(func(seg: Dictionary) -> bool: return seg.has("paths") and not _climb_paths(seg, gentle)):
			break
		if not joined or work != before:
			var shaper := TrackShaper.new(work)
			if not shaper.join():
				break
			work = shaper.segments
		joined = true
		_spread(work)
		for seg: Dictionary in work:
			for path: Array in seg.get("paths", []):
				_spread(path)
		var layout := build(work, how)
		if not layout.errors.is_empty():
			break
		if not lifted.is_empty() and _height_now(layout, lifted.up) - _height_now(layout, lifted.other) < lifted.gap + GAINED:
			# The other road came up with it. Going higher won't part these two.
			best = found[lifted.pair]
			stuck = lifted.pair
			break
		lifted = {}
		best = work.duplicate(true)
		var met := layout.find_meeting(Track.CLEARANCE)
		if met.is_empty():
			solved = true
			break
		var first := _spot(work, layout, met[0], met[1])
		var second := _spot(work, layout, met[2], met[3])
		var pair := [first.at, second.at]
		pair.sort()
		if not found.has(pair):
			found[pair] = best
		var done := _part(work, layout, first, second, how, gentle)
		if done == CANT:
			best = found[pair]
			stuck = pair
			break
		if done != HOPPED:
			var up := first if done == FIRST_UP else second
			var other := second if done == FIRST_UP else first
			lifted = {"pair": pair, "up": up, "other": other, "gap": up.height - other.height}
		joined = false
	for seg: Dictionary in _all(best):
		seg.erase("_pair")
		seg.erase("_no_hop")
	return {"pieces": best, "solved": solved, "stuck": stuck}


## How high the road is now at a spot that was found before the lap was built
## again. The spot's piece is still the same one in its row.
static func _height_now(layout: TrackLayout, spot: Dictionary) -> float:
	var row := layout.road(spot.at.x, spot.at.y)
	var index: int = spot.at.z
	return row.frame_at(row.seg_start[index] + minf(spot.into, row.seg_length[index])).origin.y


## Works out how much each piece of a row climbs so that every piece is on its
## level, and writes that down. `closed` for a lap, whose end is its start: there
## the first and the last piece stay where they are, as the start line and the
## grid are on them. The ends of a path are level with the road they leave.
## False if the levels can't be had.
static func climb(list: Array, closed: bool, is_path: bool, gentle := STEEP) -> bool:
	var height := _heights(list, closed, is_path, gentle)
	if height.is_empty():
		return false
	for i in list.size():
		var seg: Dictionary = list[i]
		var up := height[(i + 1) % height.size()] - height[i]
		if absf(up) < 0.05:
			seg.erase("climb")
			# A piece that ends up level on a higher floor than it asked for is on that one.
			var level := height[i] / HEIGHT
			if not _held(list, i, closed) and absf(level - roundf(level)) < 0.01 and roundi(level) > int(seg.get("layer", 0)):
				seg["layer"] = roundi(level)
		else:
			seg["climb"] = snappedf(up, 0.01)
	return true


## Whether a piece's level is fixed: picked by hand, or the start or the end of a lap.
static func _held(list: Array, index: int, closed: bool) -> bool:
	return list[index].get("layer_set", false) or (closed and index in [0, list.size() - 1])


## How high each joint of a row is, where joint j is the start of piece j. Empty
## if the levels can't be had.
static func _heights(list: Array, closed: bool, is_path: bool, gentle: float) -> PackedFloat32Array:
	var n := list.size()
	var joints := n if closed else n + 1
	# How far each piece can climb, the level it wants, and whether that is fixed.
	var room := PackedFloat32Array()
	var want := PackedFloat32Array()
	var held: Array[bool] = []
	for i in n:
		var seg: Dictionary = list[i]
		var stiff := TrackLayout.keeps_shape(seg) or (is_path and i in [0, n - 1])
		room.append(0.0 if stiff else maxf(float(seg.length) / gentle - absf(seg.get("rise", 0.0)), 0.0))
		# The start line and the grid stay on the ground, whatever was picked for them.
		want.append(0.0 if closed and i in [0, n - 1] else HEIGHT * int(seg.get("layer", 0)))
		held.append(_held(list, i, closed))
	# Joint j is where piece j starts. A fixed piece has both its joints on its level.
	# The joints of a row's end pieces stay where they are: on the ground for a lap's
	# first and last piece, level with the split for a path's. A piece next to one
	# of them can't lie on a level of its own, so one picked for it can't be had.
	var grounded: Array[int] = []
	if is_path:
		grounded = [0, 1, n - 1, n]
	elif closed and n > 1:
		grounded = [0, 1, n - 1]
	var pin := PackedFloat32Array()
	pin.resize(joints)
	pin.fill(NAN)
	for i in n:
		if held[i]:
			for j: int in [i, (i + 1) % joints]:
				if j in grounded:
					if absf(want[i]) > 0.05:
						return PackedFloat32Array()
					pin[j] = 0.0
				else:
					pin[j] = want[i] if is_nan(pin[j]) else maxf(pin[j], want[i])
	if is_path:
		for j: int in [0, 1, n - 1, n]:
			pin[j] = 0.0
	elif not closed and is_nan(pin[0]):
		pin[0] = want[0]
	# Away from a raised piece the road comes down as fast as each piece lets it,
	# and no faster, up to the next fixed joint.
	var height := PackedFloat32Array()
	height.resize(joints)
	height.fill(0.0)
	for i in n:
		if held[i] or want[i] <= 0.0:
			continue
		for way: int in [1, -1]:
			var j := (i + 1) % joints if way == 1 else i
			var left := want[i]
			for step in n:
				if left <= 0.0:
					break
				height[j] = maxf(height[j], left)
				if not is_nan(pin[j]):
					break
				var next := j if way == 1 else j - 1
				if closed:
					next = posmod(next, n)
				elif next < 0 or next >= n:
					break
				left -= room[next]
				j = posmod(j + way, joints)
	# A fixed joint holds the road near it to what can be climbed from there.
	var low := PackedFloat32Array()
	var high := PackedFloat32Array()
	low.resize(joints)
	high.resize(joints)
	low.fill(-INF)
	high.fill(INF)
	for p in joints:
		if is_nan(pin[p]):
			continue
		low[p] = pin[p]
		high[p] = pin[p]
		for way: int in [1, -1]:
			var j := p
			var far := 0.0
			for step in n:
				var next := j if way == 1 else j - 1
				if closed:
					next = posmod(next, n)
				elif next < 0 or next >= n:
					break
				far += room[next]
				j = posmod(j + way, joints)
				if not is_nan(pin[j]):
					if absf(pin[j] - pin[p]) > far + 0.05:
						return PackedFloat32Array()
					break
				low[j] = maxf(low[j], pin[p] - far)
				high[j] = minf(high[j], pin[p] + far)
	for j in joints:
		height[j] = clampf(height[j], low[j], high[j])
	for i in n:
		if absf(height[(i + 1) % joints] - height[i]) > room[i] + 0.05:
			return PackedFloat32Array()
	return height


## Works out the climbs in every path of a split anew, and fits the paths that
## changed to the split's end again. False if one can't be.
static func _climb_paths(split: Dictionary, gentle: float) -> bool:
	var goal := TrackShaper.walk(split.paths[0])
	var paths := []
	for path: Array in split.paths:
		var before := path.duplicate(true)
		if not climb(path, false, true, gentle):
			return false
		if path != before:
			var shaper := TrackShaper.new(path, goal)
			if not shaper.join():
				return false
			path = shaper.segments
		paths.append(path)
	split["paths"] = paths
	split["length"] = TrackShaper.length_of(paths[0])
	return true


## One of two roads that meet: {road, s: how far along it, at: (split, path, place
## in that row), piece, into: how far into the piece, length: the piece's, height,
## lap: how far round the lap that is, ends: whether the piece is an end of its row
## that has to stay level}.
static func _spot(work: Array, layout: TrackLayout, road: TrackLayout, s: float) -> Dictionary:
	var row: TrackLayout = road
	var here := s
	var round_lap := road._on_lap(s)
	if not road.parent:
		here = fposmod(s, road.length)
		round_lap = here
		var path := layout.own_way(here)
		if path:
			row = path
			here -= path.from_s
	var index := row.segment_index(here)
	var at := Vector3i(row.split if row.parent else -1, row.way if row.parent else 0, index)
	var list: Array = work[at.x].paths[at.y] if at.x >= 0 else work
	return {"road": road, "s": s, "at": at, "piece": list[index], "into": here - row.seg_start[index], "length": row.seg_length[index],
			"height": road.frame_at(s).origin.y, "lap": round_lap, "ends": index in [0, list.size() - 1]}


## Keeps the two roads of a meeting apart: with a hop if the track asks for those
## and one fits, or else by lifting one of them a level. Says what it did: CANT
## if neither works, HOPPED, or which of the two went up.
static func _part(work: Array, layout: TrackLayout, first: Dictionary, second: Dictionary, how: String, gentle: float) -> int:
	# A hop that didn't keep them apart is taken back, and they get levels.
	var taken_back := false
	for spot: Dictionary in [first, second]:
		if _at_hop(spot):
			var pair: int = spot.piece.get("_pair", -1)
			for seg: Dictionary in _all(work):
				if seg.get("_pair", -2) == pair:
					for key: String in ["hop", "dip", "_pair"]:
						seg.erase(key)
					seg["_no_hop"] = true
			taken_back = true
	if taken_back:
		return HOPPED
	if how == "jump" and _hop(work, layout, first, second):
		return HOPPED
	# The one that is higher there goes up, or else the later one. A piece that can
	# lie flat on its new level is the better pick: one that can't only slopes.
	var order := [second, first] if second.height >= first.height - 0.5 else [first, second]
	for flat: bool in [true, false]:
		for k in 2:
			if _lift(work, order[k], order[1 - k], flat, gentle):
				return FIRST_UP if is_same(order[k], first) else SECOND_UP
	return CANT


## Whether a spot is where its piece jumps another road, or dips under one.
static func _at_hop(spot: Dictionary) -> bool:
	var seg: Dictionary = spot.piece
	if seg.has("hop"):
		return absf(spot.into - seg.hop - 150.0) < 220.0
	return seg.has("dip") and absf(spot.into - seg.dip[0]) < seg.dip[2]


## Puts one road as high as it takes to clear the other.
static func _lift(work: Array, mine: Dictionary, other: Dictionary, flat: bool, gentle: float) -> bool:
	# At least a little, for two that meet though one is well over the other.
	var more := maxf(other.height + CLEAR - mine.height, 1.0)
	var part := clampf(mine.into / maxf(mine.length, 1.0), 0.0, 1.0)
	var at: Vector3i = mine.at
	if at.x < 0:
		if mine.ends or not _up(work, at.z, more, part, [true, false, flat], gentle):
			return false
		_untie(work, [mine.piece])
		return true
	if not mine.ends and _up(work[at.x].paths[at.y], at.z, more, part, [false, true, flat], gentle):
		_untie(work, [mine.piece])
		return true
	# The ends of a path stay level, so the whole split goes up, unless it is the
	# split's own roads that meet.
	if at.x == other.at.x or at.x in [0, work.size() - 1] or not _up(work, at.x, more, 0.5, [true, false, flat], gentle):
		return false
	_untie(work, _all([work[at.x]]))
	return true


## A piece that has gone up a level no longer jumps the road it crossed down
## there, or dips under one: that jump and its hollow are taken out again.
static func _untie(work: Array, lifted: Array) -> void:
	var pairs := {}
	for seg: Dictionary in lifted:
		if seg.has("_pair"):
			pairs[seg._pair] = true
	if pairs.is_empty():
		return
	for seg: Dictionary in _all(work):
		if pairs.has(seg.get("_pair", -1)):
			for key: String in ["hop", "dip", "_pair"]:
				seg.erase(key)


## Lifts a piece of a row to the level that has it `more` metres higher, `part`
## of the way along it, if the road can climb to that. `row` says whether the row
## is a lap, whether it is a path, and whether the piece has to end up lying
## level up there, which takes road that can climb all the way.
static func _up(list: Array, index: int, more: float, part: float, row: Array, gentle: float) -> bool:
	var seg: Dictionary = list[index]
	if seg.get("layer_set", false):
		return false
	# The road next to it may have carried it well over its own level by now, and
	# a level under where it is would change nothing.
	var now := _heights(list, row[0], row[1], gentle)
	var here := 0.0 if now.is_empty() else lerpf(now[index], now[(index + 1) % now.size()], part)
	var to := maxi(int(seg.get("layer", 0)) + 1, ceili((here + more) / HEIGHT - 0.001))
	if to > HIGHEST:
		return false
	var trial := list.duplicate(true)
	trial[index]["layer"] = to
	var height := _heights(trial, row[0], row[1], gentle)
	if height.is_empty():
		return false
	var next := (index + 1) % height.size()
	if row[2] and (absf(height[index] - to * HEIGHT) > 0.05 or absf(height[next] - to * HEIGHT) > 0.05):
		return false
	# Held between joints that can't move, it would get a higher level and stay
	# where it is.
	if not now.is_empty() and height[index] + height[next] < now[index] + now[next] + 1.0:
		return false
	seg["layer"] = to
	return true


## Where the middles of two roads that meet cross on the map: {a, b: how far along
## each, sine: of the angle between them}. {} if they only run close.
static func _crossing(first: Dictionary, second: Dictionary) -> Dictionary:
	var a: TrackLayout = first.road
	var b: TrackLayout = second.road
	var best := Vector3(INF, 0.0, 0.0)
	for i in range(-5, 34):
		var s_a: float = first.s + i * 6.0
		if a.parent and (s_a < 0.0 or s_a > a.length):
			continue
		var at := a.frame_at(s_a).origin
		for j in range(-34, 35):
			var s_b: float = second.s + j * 6.0
			if b.parent and (s_b < 0.0 or s_b > b.length):
				continue
			var to := b.frame_at(s_b).origin
			var apart := Vector2(to.x - at.x, to.z - at.z).length_squared()
			if apart < best.x:
				best = Vector3(apart, s_a, s_b)
	if best.x > 100.0:
		return {}
	var here := a.frame_at(best.y)
	var there := b.frame_at(best.z)
	var along := Vector2(-here.basis.z.x, -here.basis.z.z).normalized()
	var other := Vector2(-there.basis.z.x, -there.basis.z.z).normalized()
	var sine := along.cross(other)
	if absf(sine) < 0.3:
		return {}
	var gap := Vector2(there.origin.x - here.origin.x, there.origin.z - here.origin.z)
	return {"a": best.y + gap.cross(other) / sine, "b": best.z + gap.cross(along) / sine, "sine": sine}


## Makes the earlier of two crossing roads jump the later one, which sinks a little
## to pass under it. If the earlier one can't, the later one may. False if neither
## can.
static func _hop(work: Array, layout: TrackLayout, first: Dictionary, second: Dictionary) -> bool:
	var cross := _crossing(first, second)
	if cross.is_empty() or absf(cross.sine) < SQUARE:
		return false
	var one := _spot(work, layout, first.road, cross.a)
	var two := _spot(work, layout, second.road, cross.b)
	if absf(one.height - two.height) > 1.0:
		return false
	var order := [one, two] if one.lap <= two.lap else [two, one]
	for k in 2:
		if _hop_over(work, order[k], order[1 - k]):
			return true
	return false


## The row of pieces that a spot is on: the lap, or a path of a split.
static func _row(work: Array, at: Vector3i) -> Array:
	return work[at.x].paths[at.y] if at.x >= 0 else work


## Whether a piece is plain enough to have a jump or a hollow put into it.
static func _is_free(seg: Dictionary) -> bool:
	return not TrackLayout.keeps_shape(seg) and not ["tunnel", "hop", "dip", "_no_hop"].any(func(key: String) -> bool: return seg.has(key))


## How much of a piece next to a jump or a hollow has to stay as it is: the grid
## stands on the end of the lap, and nothing jumps right off the start line.
static func _kept(row: Array, index: int, is_path: bool) -> float:
	if is_path:
		return 60.0 if index in [0, row.size() - 1] else TrackShaper.MIN_LENGTH
	return START if index == 0 else GRID if index == row.size() - 1 else TrackShaper.MIN_LENGTH


## Puts a jump into one road's straight, right over the other road, and a hollow
## into that one. The joints to plain straights before and after the jump may
## move to make room for it, and the hollow may run on into the pieces next to it.
static func _hop_over(work: Array, jumper: Dictionary, under: Dictionary) -> bool:
	var row := _row(work, jumper.at)
	var index: int = jumper.at.z
	var seg: Dictionary = jumper.piece
	if jumper.ends or seg.get("type", "") != "straight" or not TrackShaper.is_plain(seg) or seg.has("bank") or not _is_free(seg):
		return false
	var over := TrackLayout.hop_piece()
	var shape := TrackLayout.jump_shape(over)
	var middle: float = (shape.lip + shape.touch) / 2.0
	var from: float = jumper.into - middle
	var rest: float = jumper.length - from - over.length
	# Where the straight is too short, the one before or after it gives some up.
	var gives := func(side: int, short: float) -> bool:
		var next: Dictionary = row[index + side]
		var same := ["open", "recharge", "strip", "strip_of", "barrier", "crowd"].all(func(key: String) -> bool: return next.get(key) == seg.get(key))
		return next.get("type", "") == "straight" and TrackShaper.is_plain(next) and not next.has("bank") and _is_free(next) and same \
				and next.length - short >= _kept(row, index + side, jumper.at.x >= 0)
	var moves := {}
	for side: int in [-1, 1]:
		var short := -from if side < 0 else -rest
		if short <= 0.0:
			continue
		if gives.call(side, short):
			moves[side] = short
		elif short > HOP_SLACK:
			return false
	# A jump that was let slide along still has to fit: what the straight is short
	# of the jump's own length comes from whichever end can spare it.
	var lacking: float = over.length - seg.length
	for side: int in moves:
		lacking -= moves[side]
	if lacking > 0.0:
		var spared := false
		for side: int in [-1, 1]:
			if not spared and gives.call(side, moves.get(side, 0.0) + lacking):
				moves[side] = moves.get(side, 0.0) + lacking
				spared = true
		if not spared:
			return false
	var low: Dictionary = under.piece
	var low_row := _row(work, under.at)
	var low_index: int = under.at.z
	var low_path: bool = under.at.x >= 0
	if not _is_free(low) or (low_path and under.ends) or (not low_path and low_index == 0):
		return false
	# How far the hollow can reach each way from the middle of the road above.
	var reach := [under.into, under.length - under.into]
	for side: int in [-1, 1]:
		var k := low_index + side
		var at_end := not low_path and low_index == low_row.size() - 1
		if side > 0 and at_end:
			reach[1] -= GRID
		elif k >= 0 and k < low_row.size() and _is_free(low_row[k]) and not (low_path and k in [0, low_row.size() - 1]):
			reach[maxi(side, 0)] += maxf(low_row[k].length - _kept(low_row, k, low_path), 0.0)
	var hollow := minf(DIP_LENGTH, 2.0 * minf(reach[0], reach[1]))
	if hollow < DIP_LEAST or is_same(low, seg):
		return false
	for side: int in moves:
		row[index + side]["length"] -= moves[side]
		seg["length"] += moves[side]
		if side < 0:
			from += moves[side]
	var pair := randi()
	seg["hop"] = snappedf(clampf(from, 0.0, seg.length - over.length), 0.1)
	low["dip"] = [snappedf(under.into, 0.1), DIP, snappedf(hollow, 0.1)]
	seg["_pair"] = pair
	low["_pair"] = pair
	return true


## A hollow that is longer than its piece runs on into the pieces next to it. They
## get a copy of it, marked as one, that says where it is from their own start.
static func _spread(row: Array) -> void:
	for seg: Dictionary in row:
		if seg.get("dip", []).size() > 3:
			seg.erase("dip")
			seg.erase("_pair")
	for i in row.size():
		var seg: Dictionary = row[i]
		if not seg.has("dip") or seg.dip.size() > 3:
			continue
		var dip: Array = seg.dip
		for side: int in [-1, 1]:
			var k := i + side
			var spills: bool = dip[0] - dip[2] / 2.0 < 0.0 if side < 0 else dip[0] + dip[2] / 2.0 > seg.length
			if spills and k >= 0 and k < row.size() and not row[k].has("dip"):
				row[k]["dip"] = [dip[0] + (row[k].length if side < 0 else -seg.length), dip[1], dip[2], true]
				if seg.has("_pair"):
					row[k]["_pair"] = seg._pair
