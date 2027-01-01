class_name PlacedHazards
## Hazards that somebody put on a track by hand in the editor. A track file has them as
## `hazards`, one text for each: what it is, which piece of the lap it is on, how far along that
## piece (0 to 1), how far across the road (m, right of the middle is more than 0), and its size.
## One that doesn't come in every race has the word MAYBE after that.
## So each keeps its place on its piece, however long the road is made. Hazards takes them from
## here for a race, and HazardHand puts them down.

## By kind: its name, what it does, its smallest and its largest size (the same for both if it has
## only one), and half of the road it takes up along and across it (m).
const KINDS := {
	"slide": {"name": "Falling rocks", "says": "Rocks come down where you put it, from the nearer side, and lie there.", "size": Vector2(0.6, 1.5), "takes": Vector2(38.0, 14.0)},
	"crane": {"name": "Crane", "says": "Its load hangs too low and swings over the road.", "size": Vector2.ONE, "takes": Vector2(8.0, 24.0)},
	"door": {"name": "Tunnel door", "says": "One half slides shut and sticks. Only in a tunnel.", "size": Vector2.ONE, "takes": Vector2(8.0, 15.0)},
	"throw": {"name": "Eruption", "says": "A vent beside the road throws lumps onto it.", "size": Vector2(0.6, 1.5), "takes": Vector2(80.0, 28.0)},
	"lightning": {"name": "Lightning", "says": "A few bolts strike along this stretch, in any weather.", "size": Vector2(0.4, 2.0), "takes": Vector2(160.0, 28.0)},
	"drift": {"name": "Loose cargo", "says": "Drifts over the road from one side to the other.", "size": Vector2(0.6, 1.5), "takes": Vector2(8.0, 24.0)},
	"wind": {"name": "Gusts", "says": "Push ships sideways along this stretch. Wind socks show where.", "size": Vector2(0.4, 2.0), "takes": Vector2(260.0, 30.0)},
	"hole": {"name": "Breaking road", "says": "Cracks, then drops out for good. With several on a track, one of them goes in each race.", "size": Vector2(0.6, 1.5), "takes": Vector2(26.0, 11.5)},
}
const MAYBE := "maybe"
## How often such a one comes.
const CHANCE := 0.5
## How far from the middle of the road one can be put (m).
const WIDEST := 24.0
## Kinds that only have a side: where across the road they are shown there (m).
const SIDED := {"crane": 0.0, "door": 15.0, "throw": 0.0, "lightning": 0.0, "drift": 0.0, "wind": 0.0, "hole": 18.5}


static func as_text(one: Dictionary) -> String:
	return "%s %d %.4f %d %.2f" % [one.kind, one.piece, one.share, roundi(one.x), one.size] + ("" if one.sure else " " + MAYBE)


## The other way round, or {} for a text that isn't one.
static func from_text(text: String) -> Dictionary:
	var parts := text.split(" ", false)
	var sure := not (parts.size() == 6 and parts[5] == MAYBE)
	if not sure:
		parts.remove_at(5)
	if parts.size() != 5 or not KINDS.has(parts[0]) or not parts[1].is_valid_int():
		return {}
	for part in parts.slice(2):
		if not part.is_valid_float() or not is_finite(part.to_float()):
			return {}
	var sizes: Vector2 = KINDS[parts[0]].size
	return {"kind": parts[0], "piece": clampi(parts[1].to_int(), 0, TrackLayout.MOST_PIECES), "share": clampf(parts[2].to_float(), 0.0, 1.0),
		"x": clampf(parts[3].to_float(), -WIDEST, WIDEST), "size": clampf(parts[4].to_float(), sizes.x, sizes.y), "sure": sure}


## How far along the lap one is, or -1 if the lap hasn't got its piece.
static func where(layout: TrackLayout, one: Dictionary) -> float:
	if one.piece >= layout.seg_start.size():
		return -1.0
	return layout.seg_start[one.piece] + layout.seg_length[one.piece] * one.share


## Puts one at this place of the lap.
static func put(layout: TrackLayout, one: Dictionary, s: float) -> void:
	s = fposmod(s, layout.length)
	one.piece = maxi(layout.seg_start.bsearch(s, false) - 1, 0)
	one.share = clampf((s - layout.seg_start[one.piece]) / maxf(layout.seg_length[one.piece], 0.01), 0.0, 1.0)


## Why one can't be at this place of the road, or nothing. What it needs beside the road only
## the scenery knows, see Hazards.
static func trouble(layout: TrackLayout, kind: String, s: float) -> String:
	if s < 0.0:
		return "Its piece is gone."
	var piece := layout.piece_at(s)
	if layout.segments[layout._index_in(layout.seg_start, s)].has("paths"):
		return "Hazards don't work on a split."
	if piece.get("type", "") in ["jump", "loop", "corkscrew", "flip"] or layout.gap_at(s) != Vector2.ZERO:
		return "Hazards don't work on jumps, loops and corkscrews."
	if layout.in_pipe(s):
		return "Hazards don't work in a pipe."
	if not layout.flat_at(s).is_empty():
		return "Hazards don't work where two roads cross."
	var roofed: bool = piece.get("tunnel", false)
	if kind == "door" and not (roofed and layout.piece_at(s - 25.0 * layout.big / TrackLayout.LONGER).get("tunnel", false) and layout.piece_at(s + 25.0 * layout.big / TrackLayout.LONGER).get("tunnel", false)):
		return "A door needs a tunnel all round it."
	if kind != "door" and roofed:
		return "Only doors work in a tunnel."
	if kind == "hole" and (layout.ground_at(s - 40.0) > 0.01 or layout.ground_at(s + 40.0) > 0.01):
		return "There is ground right under this road, so it can't break."
	return ""


## The same hazards on a lap whose pieces were changed: each stays with its piece, and goes if
## that is taken out. `was` and `now` are the lap's pieces before and after.
static func keep_up(list: Array, was: Array, now: Array) -> Array:
	if was.size() == now.size():
		return list
	# Whatever is the same from the front, and from the back.
	var front := 0
	var back := 0
	for exact: bool in [true, false]:
		var a := was.map(_likeness.bind(exact))
		var b := now.map(_likeness.bind(exact))
		var most := mini(a.size(), b.size())
		front = 0
		while front < most and a[front] == b[front]:
			front += 1
		back = 0
		while back < most - front and a[-1 - back] == b[-1 - back]:
			back += 1
		if front + back >= most - 1:
			break
	var kept := []
	for text: String in list:
		var one := from_text(text)
		if one.is_empty():
			continue
		if one.piece >= was.size() - back:
			one.piece += now.size() - was.size()
		elif one.piece >= front:
			var old := was.slice(front, was.size() - back)
			var new := now.slice(front, now.size() - back)
			if new.is_empty():
				continue
			# As far through what is there now as it was through what was there.
			var far := 0.0
			for i in one.piece - front:
				far += _long(old[i])
			far = (far + _long(old[one.piece - front]) * one.share) / old.reduce(func(sum: float, seg: Dictionary) -> float: return sum + _long(seg), 0.0)
			far *= new.reduce(func(sum: float, seg: Dictionary) -> float: return sum + _long(seg), 0.0)
			one.piece = front
			for seg: Dictionary in new.slice(0, -1):
				if far <= _long(seg):
					break
				far -= _long(seg)
				one.piece += 1
			one.share = clampf(far / _long(new[one.piece - front]), 0.0, 1.0)
		kept.append(as_text(one))
	return kept


static func _long(seg: Dictionary) -> float:
	return maxf(seg.get("length", 100.0), 10.0)


## What tells a piece from others: everything, or all but its numbers, as those change all along
## the lap when it is closed again.
static func _likeness(seg: Dictionary, exact: bool) -> String:
	if exact:
		return JSON.stringify(seg)
	var words := {}
	for key: String in seg:
		if not (seg[key] is float or seg[key] is int):
			words[key] = seg[key]
	return JSON.stringify(words)
