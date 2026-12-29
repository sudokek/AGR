class_name CoasterWay
extends RefCounted
## The way a roller coaster's rail takes along a lap: beside the road, over it and under it, and
## never on it. A track has one if any of its pieces says where the rail goes there, with
## `rail`: "left", "right", "over", "under", or "weave": beside the road, on the outer side of its
## big bends, where everybody sees it, and across the road now and then on the way from one to
## the next. It always goes round the whole lap, and it goes by the road alone, so it is the same
## for everybody.
##
## The rail turns round the road as if it was wound on it: `angle` is 0 on the right, 90 over the
## road, 180 on the left and 270 under it. So it can only change sides over the road or under it.

const PLACES := {"right": 0, "over": 90, "left": 180, "under": 270}
## Every so many meters there is a point of it.
const STEP := 6.0
## How far out it is beside the road, how far up and down from MIDDLE it goes (m).
const OUT := 51.0
const UP := 22.0
const MIDDLE := 8.0
## In a tunnel it hangs lower over the road.
const UP_INSIDE := 15.5
## Meters it takes for a quarter of the way round at the least.
const QUARTER := 330.0
## A bend this big (degrees) has the rail on its outer side. Where it could stay on one side for
## longer than this, it goes once all the way round the road (m).
const BIG_BEND := 60.0
const LONGEST := 2200.0
## Over the road from so far before the start line to so far behind it, as the stands are there.
const START := Vector2(230.0, 260.0)
## It keeps to its side from so far before a jump's edge until so far behind the landing, and is
## over the road so far before a tunnel (m).
const JUMP := 160.0
const ROOF := 140.0
const LEANS := 260.0
## How much higher it runs over the start, above the sign (m).
const OVER_START := 16.0

var layout: TrackLayout
var count := 0
var step := STEP
var points := PackedVector3Array()
var ups := PackedVector3Array()
## Its place in the road's own frame, (right, up), by point.
var beside := PackedVector2Array()


## The one of a lap, or null if it has none.
static func of(lap: TrackLayout) -> CoasterWay:
	# Nor where the road splits, as it would have to be beside every path at once.
	if lap.pieces.any(func(piece: Dictionary) -> bool: return piece.get("type", "") == "split"):
		return null
	if lap.parent or lap.drum or not lap.errors.is_empty() or not lap.pieces.any(func(piece: Dictionary) -> bool: return PLACES.has(piece.get("rail", "")) or piece.get("rail", "") == "weave"):
		return null
	var way := CoasterWay.new()
	way.layout = lap
	way._build()
	return way


## Where the rail has to be at a spot: one of PLACES' numbers, -1 beside the road, or -2 for
## wherever it likes.
func _asked(s: float) -> int:
	if s < START.y or s > layout.length - START.x:
		return 90
	for off: float in [-ROOF, 0.0, ROOF]:
		if layout.piece_at(fposmod(s + off, layout.length)).get("tunnel", false):
			return 90
	for off: float in [-JUMP, 0.0, JUMP]:
		if layout.gap_at(fposmod(s + off, layout.length)) != Vector2.ZERO:
			return -1
	return PLACES.get(layout.piece_at(s).get("rail", ""), -2)


## Marks for a stretch where the rail may choose, see BIG_BEND and LONGEST.
func _weave(marks: Array[Vector2], from: float, to: float) -> void:
	# The big bends in it: [from, to, 0 or 180 for the side]. What it has to be at from the start.
	var bends: Array[Array] = []
	for i in layout.pieces.size():
		var turn: float = layout.pieces[i].get("turn", 0.0) if layout.pieces[i].get("type", "") == "turn" else 0.0
		var starts: float = layout.piece_start[i]
		if absf(turn) >= BIG_BEND and starts >= from - 1.0 and starts < to:
			bends.append([starts, minf(starts + layout.piece_length[i], to), 180.0 if turn > 0.0 else 0.0])
	var last := marks[-1]
	if absf(cos(deg_to_rad(last.y))) < 0.5:
		# From over the road, or from under it, to the side it is wanted on first.
		var side: float = bends[0][2] if bends else 180.0
		marks.append(Vector2(last.x + QUARTER, last.y + wrapf(side - last.y, -180.0, 180.0)))
	bends.append([to - QUARTER, to, fposmod(bends[-1][2] if bends else marks[-1].y, 360.0)])
	for bend: Array in bends:
		last = marks[-1]
		var room: float = bend[0] - last.x
		var quarters := 0.0 if absf(wrapf(bend[2] - last.y, -180.0, 180.0)) < 1.0 else 2.0
		if quarters == 0.0 and room > LONGEST:
			quarters = 4.0
		if quarters:
			# Over the road and not under it, wherever there is a choice.
			var way := 1.0 if cos(deg_to_rad(last.y)) > 0.0 else -1.0
			var starts := last.x + maxf((room - quarters * QUARTER) * 0.5, 1.0)
			marks.append(Vector2(starts, last.y))
			marks.append(Vector2(starts + quarters * QUARTER, last.y + way * 90.0 * quarters))
		if bend[1] - (QUARTER if bend[1] >= to else 0.0) > marks[-1].x + 1.0:
			marks.append(Vector2(bend[1] - (QUARTER if bend[1] >= to else 0.0), marks[-1].y))


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.shape(), "rail"])
	# Stretches with one wish each: [from, to, what].
	var wishes: Array[Array] = []
	var many := maxi(int(layout.length / 20.0), 1)
	for i in many:
		var s := (i + 0.5) * layout.length / many
		var what := _asked(s)
		if wishes.is_empty() or wishes[-1][2] != what:
			wishes.append([s, s, what])
		wishes[-1][1] = s
	# Marks along the lap: (where, how far round), counted on past 360.
	var marks: Array[Vector2] = [Vector2(0.0, 90.0)]
	for i in wishes.size():
		var from: float = wishes[i][0]
		var to: float = wishes[i][1]
		var what: int = wishes[i][2]
		var last := marks[-1]
		if what >= 0:
			var angle := last.y + wrapf(what - last.y, -180.0, 180.0)
			from = maxf(from, last.x + maxf(QUARTER * absf(angle - last.y) / 90.0, 1.0))
			marks.append(Vector2(from, angle))
			marks.append(Vector2(maxf(to, from + 1.0), angle))
		elif what == -1:
			var angle := roundf(last.y / 180.0) * 180.0
			if absf(angle - last.y) > 89.0:
				angle = last.y + (90.0 if rng.randf() < 0.5 else -90.0)
			from = maxf(from, last.x + maxf(QUARTER * absf(angle - last.y) / 90.0, 1.0))
			marks.append(Vector2(from, angle))
			marks.append(Vector2(maxf(to, from + 1.0), angle))
		else:
			_weave(marks, from, to)
	marks.append(Vector2(layout.length, marks[-1].y))
	count = maxi(roundi(layout.length / STEP), 8)
	step = layout.length / count
	points.resize(count)
	ups.resize(count)
	beside.resize(count)
	var rolls := PackedFloat32Array()
	rolls.resize(count)
	var at := 0
	for i in count:
		var s := i * step
		while at < marks.size() - 2 and marks[at + 1].x <= s:
			at += 1
		var share := smoothstep(0.0, 1.0, clampf((s - marks[at].x) / maxf(marks[at + 1].x - marks[at].x, 0.1), 0.0, 1.0))
		var round := deg_to_rad(lerpf(marks[at].y, marks[at + 1].y, share))
		var inside := 0.0
		for off in range(-120, 121, 20):
			inside += 1.0 / 13.0 if layout.piece_at(fposmod(s + off, layout.length)).get("tunnel", false) else 0.0
		var off := minf(s, layout.length - s)
		var higher := OVER_START * (1.0 - smoothstep(START.x, START.x + 400.0, off)) * maxf(sin(round), 0.0)
		beside[i] = Vector2(cos(round) * OUT, MIDDLE + sin(round) * lerpf(UP, UP_INSIDE, smoothstep(0.0, 0.5, inside)) + higher)
		rolls[i] = PI * smoothstep(0.5, 0.96, sin(round)) * signf(cos(round))
		points[i] = layout.frame_at(s) * Vector3(beside[i].x, beside[i].y, 0.0)
	# It leans into its own bends, as far as a rail for people may. Over the road it has rolled
	# over, so that everybody on it hangs upside down above the race.
	for i in count:
		var bend := (points[(i + 8) % count] + points[posmod(i - 8, count)] - points[i] * 2.0) / ((8.0 * step) ** 2.0)
		var road := layout.frame_at(i * step).basis
		ups[i] = road.y * cos(rolls[i]) - road.x * sin(rolls[i]) + bend * LEANS * absf(cos(rolls[i]))
	for round in 2:
		var smooth := ups.duplicate()
		for i in count:
			smooth[i] = (ups[posmod(i - 6, count)] + ups[i] + ups[(i + 6) % count]) / 3.0
		ups = smooth


## The rail at so many meters along the lap: forward is -Z, up is where the riders' heads are.
func at(s: float) -> Transform3D:
	var f := fposmod(s, layout.length) / step
	var i := int(f) % count
	var j := (i + 1) % count
	var w := f - floorf(f)
	var ahead := (points[j] - points[posmod(i - 1, count)]).lerp(points[(j + 1) % count] - points[i], w)
	var forward := ahead.normalized()
	var right := forward.cross(ups[i].lerp(ups[j], w)).normalized()
	return Transform3D(Basis(right, right.cross(forward), -forward), points[i].lerp(points[j], w))


## Where it is in the road's own frame there: meters to the right, and up.
func place(s: float) -> Vector2:
	return beside[int(fposmod(s, layout.length) / step) % count]


## Whether it leaves room for something `deep` meters each way along the road, on one side of it
## (-1 or 1), or with its feet on both sides (0).
func leaves_room(s: float, side: int, deep: float) -> bool:
	for off: float in [-deep - 20.0, 0.0, deep + 20.0]:
		var where := place(s + off)
		if absf(where.x) > 28.0 and (side == 0 or signf(where.x) == side):
			return false
	return true


## How far from the middle of the road its frames have their feet (m): between the wall and the
## stands at the start, further out everywhere else.
static func beside_start(s: float, length: float) -> float:
	return 42.5 if minf(s, length - s) < 700.0 else 52.0
