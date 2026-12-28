class_name Underground
## The earth over a stretch of road that runs under the ground: a big tunnel with `under` in
## the track's file. The land is always kept below the road, so a road that goes down has a
## cutting around it. Here is the lid that closes it, with grass, sand or snow on it like the
## land around, and the wall with the way in at each end. Where the road doesn't go down, the
## same lid is a hill that it goes through.

## The lid from the middle outwards, seen from the road (m), and how far apart its rows are.
const LID := [Vector2(0, 45), Vector2(35, 44), Vector2(70, 41), Vector2(115, 24), Vector2(170, -24), Vector2(235, -92)]
const ROW := 24.0
## The walls at the ends stand out over the lid by this much, and are this thick.
const RIM := 4.0
const THICK := 5.0
## How wide the frame round the way in is, and how far it stands out.
const FRAME := Vector2(5.0, 3.0)


static func is_under(layout: TrackLayout, s: float) -> bool:
	var piece := layout.piece_at(s)
	return piece.get("under", false) and layout.big_at(s)


## Where there is any, as (from, to).
static func parts(layout: TrackLayout) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if not layout.pieces.any(func(piece: Dictionary) -> bool: return piece.get("under", false)):
		return found
	for big in layout.bigs():
		var from := -1.0
		for i in ceili((big.y - big.x) / BigTunnel.ROWS) + 1:
			var s := big.x + i * BigTunnel.ROWS
			var here: bool = s < big.y - 0.1 and layout.piece_at(s).get("under", false)
			if here and from < 0.0:
				from = s
			elif not here and from >= 0.0:
				found.append(Vector2(from, minf(s, big.y)))
				from = -1.0
	return found


## Every row of a lid: {at, out, reach: {-1, 1}}, `out` pointing to the right and level.
static func rows(layout: TrackLayout, part: Vector2) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var count := maxi(roundi((part.y - part.x) / ROW), 2)
	for i in count + 1:
		var s := lerpf(part.x, part.y, float(i) / count)
		var side := layout.frame_at(clampf(s, 0.0, layout.length - 0.1)).basis.x
		var bend := layout.turn_curve(s)
		var row := {"at": layout.point(s, 0.0, 0.0), "out": Vector3(side.x, 0.0, side.z).normalized()}
		for way: int in [-1, 1]:
			# Not past the middle of a corner.
			row[way] = 0.85 / (bend * way) if bend * way > 0.0001 else INF
		all.append(row)
	return all


static func high_at(x: float) -> float:
	x = absf(x)
	for k in LID.size() - 1:
		if x <= LID[k + 1].x:
			return lerpf(LID[k].y, LID[k + 1].y, (x - LID[k].x) / (LID[k + 1].x - LID[k].x))
	return -INF


## How high the lid is over a spot, or -INF.
static func over(lid: Array[Dictionary], x: float, z: float) -> float:
	for i in lid.size() - 1:
		var a: Dictionary = lid[i]
		var way: Vector3 = lid[i + 1].at - a.at
		var ahead := Vector2(way.x, way.z)
		var rel := Vector2(x - a.at.x, z - a.at.z)
		var share := rel.dot(ahead) / ahead.length_squared()
		if share < 0.0 or share > 1.0:
			continue
		var out := rel.dot(Vector2(a.out.x, a.out.z))
		if absf(out) < LID[-1].x and absf(out) < float(a[1 if out > 0.0 else -1]):
			return high_at(out) + a.at.y + way.y * share
	return -INF


## The lid and its two walls. `color` gives the land's color for (height, up, patch).
static func mesh(layout: TrackLayout, part: Vector2, lid: Array[Dictionary], color: Callable, light: Color) -> ArrayMesh:
	var maker := BigTunnel.new()
	var spots: Array[PackedVector3Array] = []
	for i in lid.size():
		var line := PackedVector3Array()
		for k in range(1 - LID.size(), LID.size()):
			var p: Vector2 = LID[absi(k)]
			var x := minf(p.x, lid[i][1 if k > 0 else -1]) * signf(k)
			# Uneven like the land, but not at the walls, nor so low that the roof shows.
			var rough := 0.0 if i in [0, lid.size() - 1] or absi(k) < 2 else BigTunnel._hash(i * 3.1, k) * 5.0
			line.append(lid[i].at + lid[i].out * x + Vector3.UP * (p.y + rough))
		spots.append(line)
	for i in lid.size() - 1:
		for k in spots[i].size() - 1:
			var below: Vector3 = (spots[i][k] + spots[i + 1][k + 1]) * 0.5 - Vector3.UP * 200.0
			var up: float = (spots[i][k + 1] - spots[i][k]).cross(spots[i + 1][k] - spots[i][k]).normalized().abs().y
			maker._quad(spots[i][k], spots[i][k + 1], spots[i + 1][k], spots[i + 1][k + 1], color.call(spots[i][k].y, maxf(up, 0.78), BigTunnel._hash(i, k)), below, false)
	for last: bool in [false, true]:
		_add_wall(maker, layout, part.y if last else part.x, lid[-1 if last else 0], 1.0 if last else -1.0, light)
	return maker._finish()


## The wall at one end. `way` is 1 where ships come out and -1 where they go in.
static func _add_wall(maker: BigTunnel, layout: TrackLayout, s: float, row: Dictionary, way: float, light: Color) -> void:
	var frame := layout.frame_at(clampf(s, 0.0, layout.length - 0.1))
	var ahead := -frame.basis.z * way
	# From the left foot over the top to the right one, along the tunnel and along the lid.
	var hole := PackedVector3Array()
	var frame_in := PackedVector3Array()
	var line: Array = BigTunnel.INSIDE.steel
	for k in line.size():
		var p: Vector2 = line[k]
		if k in [0, line.size() - 1]:
			p.y = -8.0
		hole.append(frame * Vector3(p.x, p.y, 0.0))
		var out := (p - Vector2(0.0, 8.0)).normalized() * FRAME.x
		frame_in.append(frame * Vector3(p.x + out.x, p.y + (out.y if p.y > 0.0 else 0.0), 0.0))
	var outline := PackedVector3Array()
	for p: Vector2 in [Vector2(-235, -92), Vector2(-170, -24), Vector2(-115, 24), Vector2(-70, 41), Vector2(-35, 44), Vector2(-12, 44.7), Vector2(12, 44.7), Vector2(35, 44), Vector2(70, 41), Vector2(115, 24), Vector2(170, -24), Vector2(235, -92)]:
		var x := minf(absf(p.x), row[1 if p.x > 0.0 else -1]) * signf(p.x)
		outline.append(row.at + row.out * x + Vector3.UP * (p.y + RIM))
	var pale := Color("a9b0ba")
	var dark := Color("39414f")
	var out_front := frame.origin + ahead * 500.0 + Vector3.UP * 10.0
	var front := ahead * 1.5
	for k in hole.size() - 1:
		# The wall in two bands, so that it isn't one bare face.
		var a := frame_in[k].lerp(outline[k], 0.72)
		var b := frame_in[k + 1].lerp(outline[k + 1], 0.72)
		maker._quad(frame_in[k] + front, frame_in[k + 1] + front, a + front, b + front, pale if k % 2 else pale.darkened(0.06), out_front, true)
		maker._quad(a + front, b + front, outline[k] + front, outline[k + 1] + front, dark, out_front, true)
		# Its top and its back.
		maker._quad(outline[k] + front, outline[k + 1] + front, outline[k] - ahead * THICK, outline[k + 1] - ahead * THICK, pale, frame.origin, false)
		maker._quad(outline[k] - ahead * THICK, outline[k + 1] - ahead * THICK, outline[k] - ahead * THICK - Vector3.UP * RIM * 1.5, outline[k + 1] - ahead * THICK - Vector3.UP * RIM * 1.5, dark, out_front, false)
		# The frame round the way in, with a light all along its inner edge.
		var stands := ahead * FRAME.y + front
		maker._quad(hole[k] + stands, hole[k + 1] + stands, frame_in[k] + stands, frame_in[k + 1] + stands, dark, out_front, true)
		maker._quad(frame_in[k] + stands, frame_in[k + 1] + stands, frame_in[k] + front, frame_in[k + 1] + front, dark.darkened(0.2), frame.origin + frame.basis.y * 12.0, false)
		maker._quad(hole[k] + stands, hole[k + 1] + stands, hole[k], hole[k + 1], dark.darkened(0.2), frame.origin + frame.basis.y * 12.0, true)
		if k > 0 and k < hole.size() - 2:
			var lit := ahead * 0.12
			maker._quad(hole[k].lerp(frame_in[k], 0.12) + stands + lit, hole[k + 1].lerp(frame_in[k + 1], 0.12) + stands + lit, hole[k].lerp(frame_in[k], 0.34) + stands + lit, hole[k + 1].lerp(frame_in[k + 1], 0.34) + stands + lit, light, out_front, true, 0.0)
		if k > 1 and k < hole.size() - 3:
			var lit := front + ahead * 0.12
			maker._quad(a.lerp(outline[k], 0.0) + lit, b.lerp(outline[k + 1], 0.0) + lit, a.lerp(outline[k], 0.12) + lit, b.lerp(outline[k + 1], 0.12) + lit, light, out_front, true, 0.0)
	# Under the road.
	maker._quad(hole[0] + front, hole[-1] + front, outline[0] + front, outline[-1] + front, dark, out_front, true)
