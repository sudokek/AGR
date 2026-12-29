extends SceneTree
## Works out the race that the game opens with, and writes down where everybody is in data/final_lap.json,
## which FinalLap reads. To be run again whenever the map of it, the times in FinalLap or anything in
## here has changed:
##   godot --headless --path . --script tools/make_final_lap.gd
##
## What the ten others do is directed, in PLAN: they are professionals, each on the line that suits them, see
## LINES, and leave it only to pass somebody, to close the door, or as somebody hits them. The champion comes
## last. He knows what they all will do, and finds the best way through that never touches anybody.

const TO := "res://data/final_lap.json"
const STEP := 1.0 / 60.0
## Everybody's race: when (seconds before the line), how far in front of the champion, how far to the right of
## the middle of the road, and how much of their own line comes on top of that (m).
const PLAN := {
	# Is passed as the song drops, with Pegasus.
	"apollo_01": [[72.0, 165.0, 0.0, 1.0], [68.0, 92.0, 0.0, 1.0], [67.38, 78.0, 0.0, 1.0], [66.38, 50.0, 0.0, 1.0], [65.38, 0.0, 0.0, 1.0], [64.68, -26.0, 0.0, 1.0], [63.38, -50.0, 0.0, 1.0], [57.0, -95.0, 0.0, 1.0], [-9.0, -420.0, 0.0, 1.0]],
	# Pulls out of Apollo's slipstream to pass him.
	"pegasus_01": [[72.0, 152.0, 0.0, 1.0], [69.0, 96.0, 0.0, 1.0], [67.38, 70.0, 3.0, 1.0], [66.38, 46.0, 5.0, 1.0], [65.38, 3.0, 5.0, 1.0], [64.68, -20.0, 4.0, 1.0], [63.38, -42.0, 2.0, 1.0], [57.0, -84.0, 0.0, 1.0], [-9.0, -405.0, 0.0, 1.0]],
	# Covers the inside of the long right corner, and is carried wide out of it.
	"athena_01": [[72.0, 215.0, 0.0, 1.0], [66.0, 128.0, 0.0, 1.0], [64.0, 96.0, 0.0, 1.0], [62.0, 66.0, 0.0, 1.0], [60.5, 40.0, 8.0, 0.5], [59.6, 24.0, 2.0, 0.2], [59.0, 12.0, -10.0, 0.0], [58.4, 0.0, -15.0, 0.0], [57.8, -12.0, -14.0, 0.0], [57.0, -22.0, -8.0, 0.4], [56.0, -34.0, 0.0, 1.0], [50.0, -80.0, 0.0, 1.0], [-9.0, -385.0, 0.0, 1.0]],
	# Closes the door on the inside of the left hairpin. So the champion goes round the outside, which is the inside
	# of the next one.
	"sleipnir_01": [[72.0, 262.0, 0.0, 1.0], [66.0, 176.0, 0.0, 1.0], [62.0, 122.0, 0.0, 1.0], [58.0, 80.0, 0.0, 1.0], [55.0, 54.0, 0.0, 1.0], [52.0, 36.0, 0.0, 1.0], [50.5, 26.0, -7.0, 0.5], [49.5, 20.0, -15.0, 0.0], [48.8, 11.0, -16.0, 0.0], [48.2, 0.0, -11.0, 0.0], [47.6, -11.0, -14.0, 0.0], [46.5, -26.0, -12.0, 0.2], [44.0, -52.0, 0.0, 1.0], [-9.0, -370.0, 0.0, 1.0]],
	# Is passed out of the slipstream on the start straight, gets him back on a boost, and loses the place again in the
	# long right corner, with Artemis.
	"ares_01": [[72.0, 290.0, 0.0, 1.0], [62.0, 165.0, 0.0, 1.0], [56.0, 104.0, 0.0, 1.0], [52.0, 66.0, 0.0, 1.0], [49.0, 38.0, 0.0, 1.0], [47.0, 24.0, 0.0, 1.0], [46.0, 15.0, 0.0, 1.0], [45.4, 8.0, 0.0, 1.0], [44.7, 0.0, 0.0, 1.0], [43.9, -7.0, 0.0, 1.0], [43.0, -8.0, 4.0, 1.0], [42.2, -2.0, 7.0, 0.8], [41.4, 7.0, 7.0, 0.8], [40.4, 13.0, 9.0, 0.7], [39.2, 14.0, 13.0, 0.4], [37.8, 10.0, 13.0, 0.4], [36.5, 1.0, 12.0, 0.4], [35.4, -9.0, 6.0, 0.9], [33.0, -29.0, 6.0, 0.9], [30.0, -49.0, 5.0, 0.9], [28.0, -63.0, 0.0, 1.0], [-9.0, -350.0, 0.0, 1.0]],
	# Stays on her line.
	"artemis_01": [[72.0, 306.0, 0.0, 1.0], [62.0, 184.0, 0.0, 1.0], [56.0, 124.0, 0.0, 1.0], [52.0, 90.0, 0.0, 1.0], [48.0, 62.0, 0.0, 1.0], [45.0, 46.0, 0.0, 1.0], [42.0, 37.0, 0.0, 1.0], [40.0, 28.0, 0.0, 1.0], [38.5, 18.0, 0.0, 1.0], [37.2, 8.0, 0.0, 1.0], [36.0, -1.0, 0.0, 1.0], [35.0, -11.0, 0.0, 1.0], [33.0, -24.0, 0.0, 1.0], [28.0, -50.0, 0.0, 1.0], [-9.0, -330.0, 0.0, 1.0]],
	# Follows Solomon down the inside of the last long right corner, too fast: out of it it carries him wide, into Grani,
	# and he has nothing left for the jump.
	"orion_01": [[72.0, 398.0, 0.0, 1.0], [62.0, 268.0, 0.0, 1.0], [52.0, 168.0, 0.0, 1.0], [44.0, 122.0, 0.0, 1.0], [36.0, 94.0, 0.0, 1.0], [30.0, 88.0, 0.0, 1.0], [26.0, 82.0, 0.0, 1.0], [22.0, 69.0, 0.0, 1.0], [20.0, 58.0, -4.0, 0.0], [19.0, 50.0, -5.0, 0.0], [18.0, 42.0, -5.0, 0.0], [17.0, 35.0, -1.0, 0.0], [16.2, 32.0, 6.0, 0.0], [15.5, 31.5, 11.0, 0.0], [15.0, 34.5, 6.0, 0.0], [14.7, 36.5, -2.0, 0.0], [14.5, 37.5, -8.5, 0.0], [14.3, 38.0, -13.4, 0.0], [14.0, 32.0, -13.0, 0.0], [13.6, 18.0, -12.0, 0.0], [13.1, 3.5, -12.5, 0.0], [12.9, -2.0, -13.0, 0.0], [12.5, -11.0, -13.0, 0.0], [11.5, -28.0, -4.0, 0.7], [7.0, -60.0, 0.0, 1.0], [0.0, -90.0, 0.0, 1.0], [-9.0, -130.0, 0.0, 1.0]],
	# On the outside line out of that corner, and there is Orion.
	"nike_01": [[72.0, 412.0, 0.0, 1.0], [62.0, 282.0, 0.0, 1.0], [52.0, 182.0, 0.0, 1.0], [44.0, 136.0, 0.0, 1.0], [36.0, 107.0, 0.0, 1.0], [30.0, 101.0, 0.0, 1.0], [26.0, 96.0, 0.0, 1.0], [22.0, 84.0, 0.0, 1.0], [20.0, 73.0, 0.0, 1.0], [19.0, 65.0, 0.0, 1.0], [18.0, 56.0, 0.0, 0.6], [17.0, 49.0, -1.0, 0.2], [16.0, 43.0, -4.0, 0.0], [15.0, 40.5, -8.0, 0.0], [14.6, 39.0, -12.0, 0.0], [14.3, 38.0, -17.5, 0.0], [14.1, 37.5, -22.0, 0.0], [13.9, 37.0, -27.2, 0.0]],
	# After Icarus the whole time. He tries it on the start straight and on the next one, and is shut out. On the third
	# he has enough of it and puts him into the wall. The rest of his race is about the champion.
	"zeus_01": [[72.0, 358.0, 0.0, 1.0], [62.0, 232.0, 0.0, 1.0], [52.0, 136.0, 0.0, 1.0], [48.0, 104.0, 0.0, 1.0], [46.0, 93.0, 0.0, 1.0], [44.9, 95.5, -4.0, 0.1], [44.4, 95.5, -2.0, 0.0], [43.8, 92.0, -6.0, 0.0], [42.0, 84.0, 0.0, 1.0], [38.0, 74.0, 0.0, 1.0], [34.0, 64.0, 0.0, 1.0], [32.0, 52.0, 0.0, 0.4], [31.2, 46.0, -1.0, 0.0], [30.7, 43.0, 1.0, 0.0], [30.2, 41.0, -4.0, 0.0], [29.0, 40.0, 0.0, 1.0], [26.0, 36.0, -2.0, 0.4], [25.0, 45.0, 3.0, 0.0], [24.0, 52.0, 3.0, 0.0], [22.9, 52.0, 3.0, 0.0], [22.1, 50.5, -1.0, 0.0], [21.55, 49.5, -8.1, 0.0], [21.23, 49.5, -14.0, 0.0], [20.88, 48.5, -16.0, 0.0], [20.4, 45.0, -11.0, 0.0], [19.6, 39.0, 6.0, 0.0], [18.2, 36.0, 12.0, 0.0], [17.0, 38.0, 14.0, 0.0], [16.0, 43.0, 14.0, 0.0], [15.0, 47.5, 10.0, 0.0], [14.3, 49.0, 5.0, 0.3], [13.5, 44.0, 0.0, 1.0], [12.5, 31.0, 0.0, 1.0], [11.0, 25.0, 0.0, 1.0], [10.0, 21.0, 0.0, 1.0], [8.9, 16.5, 0.0, 0.9], [8.1, 14.0, 0.0, 0.8], [7.7, 12.0, 0.0, 0.7], [7.3, 11.0, -0.5, 0.5], [6.8, 8.0, -1.5, 0.2], [6.4, 5.5, -1.5, 0.0], [6.0, 3.8, -1.5, 0.0], [5.75, 1.5, -1.2, 0.0], [5.55, -6.0, 0.2, 0.0], [5.35, -15.0, 4.0, 0.0], [5.15, -23.0, 7.0, 0.0], [4.7, -33.0, 3.0, 0.4], [4.0, -45.0, 0.0, 0.9], [0.0, -80.0, 0.0, 1.0], [-9.0, -140.0, 0.0, 1.0]],
	# Is in front of him, and won't give it up.
	"icarus_01": [[72.0, 372.0, 0.0, 1.0], [62.0, 246.0, 0.0, 1.0], [52.0, 148.0, 0.0, 1.0], [48.0, 123.0, 0.0, 1.0], [46.0, 107.0, 0.0, 1.0], [44.9, 96.5, 3.0, 0.1], [44.4, 96.0, 2.1, 0.0], [43.8, 96.5, 5.0, 0.0], [42.0, 94.0, 0.0, 1.0], [38.0, 84.0, 0.0, 1.0], [34.0, 72.0, 0.0, 1.0], [32.0, 56.0, 5.0, 0.4], [31.2, 47.0, 5.5, 0.0], [30.7, 43.5, 5.1, 0.0], [30.2, 44.0, 9.0, 0.0], [29.0, 46.0, 0.0, 1.0], [26.0, 51.0, 0.0, 0.5], [25.0, 58.0, -5.0, 0.0], [24.0, 60.0, -6.0, 0.0], [22.9, 54.5, -7.0, 0.0], [22.1, 51.5, -7.5, 0.0], [21.55, 49.5, -12.1, 0.0], [21.23, 50.0, -19.5, 0.0], [20.95, 50.0, -27.2, 0.0]],
}
## Nobody drives the same line as somebody else: how much of the road's width they use for a corner, how much
## later (or, below 0, earlier) than the champion they turn in (m), and to which side of him they stay (m).
const LINES := {
	"apollo_01": [0.5, 160.0, -8.0], "pegasus_01": [0.8, -80.0, 5.0], "athena_01": [0.6, -200.0, -7.0], "sleipnir_01": [0.3, 0.0, 9.0], "ares_01": [0.75, 140.0, 3.0],
	"artemis_01": [0.85, -140.0, -7.0], "orion_01": [0.4, 200.0, 9.0], "nike_01": [0.9, -120.0, -6.0], "zeus_01": [0.45, 0.0, -9.0], "icarus_01": [0.95, 80.0, 5.0],
}
## Whoever is further in front of him than so many metres is that much closer than PLAN says, so that there is
## something to see of them.
const NEAR := 8.0
const CLOSER := 0.6
## When they touch, and how hard.
const HITS := [[44.4, "zeus_01", "icarus_01", 0.7], [30.7, "zeus_01", "icarus_01", 0.6], [21.55, "zeus_01", "icarus_01", 1.8], [14.3, "orion_01", "nike_01", 1.6]]
## Who boosts, from when to when: always for a pass, or against one.
const BOOSTS := {
	"pegasus_01": [[68.0, 66.0]], "athena_01": [[58.6, 57.4]], "sleipnir_01": [[48.4, 47.2]], "ares_01": [[43.4, 41.2]], "artemis_01": [[38.4, 36.6]],
	"orion_01": [[17.4, 15.9]], "nike_01": [[45.6, 43.6]], "zeus_01": [[46.4, 44.2], [32.2, 30.5], [23.2, 21.3], [18.4, 16.4], [7.6, 6.6], [5.9, 4.9]], "icarus_01": [[45.8, 43.8], [32.0, 30.2], [23.0, 21.5]],
}
## The champion's way at the end, as the heavy one is beside him: when, how far to the right, how much of the line.
const HIS_END := [[7.9, 0.0, 0.9], [7.5, 0.5, 0.7], [7.2, 2.5, 0.4], [6.8, 5.0, 0.15], [6.4, 5.8, 0.0], [5.8, 5.5, 0.0], [5.4, 6.5, 0.0], [5.1, 5.0, 0.5], [4.6, 0.0, 1.0]]
## How far along each other two are who could touch (m), how far apart he is from everybody at least, how close to
## the wall somebody gets on their own, and how close the best line goes.
const LONG := 6.6
const CLEAR := 5.2
const EDGE := 25.0
const LINE_EDGE := 18.0
## How the road is cut up to find the best line: from where to where (m), and how finely at last.
const KNOWN := [-58880.0, 7680.0]
const FINE := 20.0
## The champion looks for his way in steps of so many seconds and metres.
const HIS_STEP := 0.1
const HIS_GRID := 1.0
const HIS_FASTEST := 4

var _lap: GDScript
var _best := PackedFloat32Array()
var _ways := {}


func _initialize() -> void:
	_make()


func _make() -> void:
	await process_frame
	_lap = load("res://scripts/final_lap.gd")
	_find_line(load("res://scripts/track_layout.gd").load_file("res://tracks/game/%s.json" % _lap.TRACK))
	_fly()
	_find_way()
	_make_room()
	_write()
	quit()


# --- The best line ---

## The way round with the softest bends that the road leaves room for: from outside into a corner, close
## by its inside, and out again.
func _find_line(layout: RefCounted) -> void:
	var step := FINE * 8.0
	var line := PackedFloat32Array()
	for sweeps: int in [4000, 2000, 700, 250]:
		var count := int((KNOWN[1] - KNOWN[0]) / step) + 1
		var bends := PackedFloat32Array()
		for i in count:
			var sum := 0.0
			for k in 8:
				var there := fposmod(KNOWN[0] + (i + (k - 3.5) / 8.0) * step, layout.length)
				# Only for corners: nobody goes from wall to wall because the road twists.
				if layout.piece_at(there).get("type", "") == "turn":
					sum += layout.turn_curve(there)
			bends.append(sum / 8.0 * step * step)
		var finer := PackedFloat32Array()
		for i in count:
			finer.append(0.0 if line.is_empty() else (line[mini(i / 2, line.size() - 1)] + line[mini((i + 1) / 2, line.size() - 1)]) * 0.5)
		line = finer
		for sweep in sweeps:
			for i in range(2, count - 2):
				var here := line[i]
				var bend := bends[i] + line[i - 1] - 2.0 * here + line[i + 1]
				var before := bends[i - 1] + line[i - 2] - 2.0 * line[i - 1] + here
				var after := bends[i + 1] + here - 2.0 * line[i + 1] + line[i + 2]
				line[i] = clampf(here - (before - 2.0 * bend + after) / 6.0, -LINE_EDGE, LINE_EDGE)
		step *= 0.5
	_best = line


func _line(s: float) -> float:
	var at := clampf((s - float(KNOWN[0])) / FINE, 0.0, _best.size() - 1.001)
	return lerpf(_best[int(at)], _best[int(at) + 1], fposmod(at, 1.0))


# --- The others ---

func _fly() -> void:
	for id: String in PLAN:
		var plan: Array = PLAN[id]
		var own: Array = LINES[id]
		var way := PackedVector2Array()
		var out: float = _lap.OUTS.get(id, -99.0)
		for i in int((_lap.FROM - _lap.TILL) / STEP) + 1:
			var left: float = _lap.FROM - i * STEP
			if left <= out:
				# What is left of them falls back along the wall.
				var since := out - left
				way.append(Vector2(NEAR + (plan[-1][1] - NEAR) * CLOSER - 55.0 * since - 30.0 * since * since, plan[-1][2]))
				continue
			var ahead := _read(plan, left, 1)
			if ahead > NEAR:
				ahead = NEAR + (ahead - NEAR) * CLOSER
			way.append(Vector2(ahead, clampf(_read(plan, left, 2) + _read(plan, left, 3) * (own[0] * _line(-left * _lap.PACE + ahead - own[1]) + own[2]), -EDGE - 2.2, EDGE + 2.2)))
		_ways[id] = way


# --- The champion ---

## The cheapest way through everything that will be in front of him: close to the best line, soft, and
## never near enough to touch.
func _find_way() -> void:
	var count := int((_lap.FROM - _lap.TILL) / HIS_STEP) + 1
	var lanes := int(LINE_EDGE * 2.0 / HIS_GRID) + 1
	var speeds := HIS_FASTEST * 2 + 1
	var costs := PackedFloat32Array()
	costs.resize(lanes * speeds)
	costs.fill(0.0)
	var came: Array[PackedInt32Array] = []
	for i in count:
		var left: float = _lap.FROM - i * HIS_STEP
		var there := PackedFloat32Array()
		there.resize(lanes)
		var line := _line(-left * _lap.PACE)
		var end := _read(HIS_END, left, 1) + _read(HIS_END, left, 2) * line
		var at_end: bool = left <= HIS_END[0][0] and left >= HIS_END[-1][0]
		for lane in lanes:
			var side := lane * HIS_GRID - LINE_EDGE
			var cost := 0.012 * (side - line) * (side - line) if not at_end else 3.0 * (side - end) * (side - end)
			if not at_end:
				for id: String in _ways:
					var other := _at(id, left)
					var along := absf(other.x)
					if left <= _lap.OUTS.get(id, -99.0) or along > 14.0:
						continue
					var wide := absf(other.y - side)
					var room := 6.2 if along < 8.0 else lerpf(6.2, 2.0, (along - 8.0) / 6.0)
					if wide < room:
						cost += 40.0 + 60.0 * (room - wide)
			there[lane] = cost
		var next := PackedFloat32Array()
		next.resize(costs.size())
		next.fill(1e12)
		var from := PackedInt32Array()
		from.resize(costs.size())
		for lane in lanes:
			for v in speeds:
				var was := lane - (v - HIS_FASTEST)
				if was < 0 or was >= lanes:
					continue
				for u in range(maxi(v - 1, 0), mini(v + 1, speeds - 1) + 1):
					var cost := costs[was * speeds + u] + (0.9 if u != v else 0.0)
					if cost < next[lane * speeds + v]:
						next[lane * speeds + v] = cost
						from[lane * speeds + v] = was * speeds + u
				next[lane * speeds + v] += there[lane] + 0.05 * absf(v - HIS_FASTEST)
		costs = next
		came.append(from)
	var at := 0
	for i in costs.size():
		if costs[i] < costs[at]:
			at = i
	var way := PackedFloat32Array()
	way.resize(count)
	for i in range(count - 1, -1, -1):
		way[i] = (at / speeds) * HIS_GRID - LINE_EDGE
		at = came[i][at]
	# As softly as his hand is.
	for turn in 9:
		var soft := way.duplicate()
		for i in range(1, count - 1):
			soft[i] = (way[maxi(i - 2, 0)] + 2.0 * way[i - 1] + 2.0 * way[i] + 2.0 * way[i + 1] + way[mini(i + 2, count - 1)]) / 8.0
		way = soft
	var both := PackedVector2Array()
	for side in way:
		both.append(Vector2(0.0, side))
	_ways[_lap.CHAMPION] = both


## Whoever is still too close as he comes by moves over a little, as anybody would.
func _make_room() -> void:
	var champion: PackedVector2Array = _ways[_lap.CHAMPION]
	for id: String in _ways:
		if id == _lap.CHAMPION or id == _lap.HEAVY:
			continue
		var way: PackedVector2Array = _ways[id]
		var needs := {}
		var to := 0.0
		for i in way.size():
			var left: float = _lap.FROM - i * STEP
			if absf(way[i].x) > LONG + 1.2 or left <= _lap.OUTS.get(id, -99.0):
				to = 0.0
				continue
			var at := (i * STEP) / HIS_STEP
			var his := lerpf(champion[mini(int(at), champion.size() - 1)].y, champion[mini(int(at) + 1, champion.size() - 1)].y, fposmod(at, 1.0))
			if to == 0.0:
				to = 1.0 if way[i].y >= his else -1.0
			var need := CLEAR + 0.5 - to * (way[i].y - his)
			if need > 0.0:
				needs[i] = need * to
		if needs.is_empty():
			continue
		var reach := int(0.75 / STEP)
		var moves := PackedFloat32Array()
		moves.resize(way.size())
		for i: int in needs:
			for k in range(maxi(i - reach, 0), mini(i + reach, way.size() - 1) + 1):
				var share: float = needs[i] * (0.5 + 0.5 * cos(PI * (k - i) / float(reach)))
				if absf(share) > absf(moves[k]):
					moves[k] = share
		for i in way.size():
			if moves[i]:
				way[i].y = clampf(way[i].y + moves[i], -EDGE - 1.0, EDGE + 1.0)
		_ways[id] = way


## Where one of the others is, by what has been flown.
func _at(id: String, left: float) -> Vector2:
	return _ways[id][clampi(roundi((_lap.FROM - left) / STEP), 0, _ways[id].size() - 1)]


## What one of the lists up there says at a moment, smoothly from one line of it to the next.
func _read(keys: Array, left: float, which: int) -> float:
	var i := 0
	while i < keys.size() - 2 and keys[i + 1][0] > left:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var before: Array = keys[maxi(i - 1, 0)]
	var after: Array = keys[mini(i + 2, keys.size() - 1)]
	var long: float = a[0] - b[0]
	var share := clampf((a[0] - left) / long, 0.0, 1.0)
	return cubic_interpolate_in_time(a[which], b[which], before[which], after[which], share, long, minf(a[0] - before[0], -0.001), maxf(a[0] - after[0], long + 0.001))


# --- Writing it down ---

func _write() -> void:
	var champion: PackedVector2Array = _ways[_lap.CHAMPION]
	var ways := {}
	var passes := []
	for id: String in _ways:
		var way := []
		var before := 0.0
		var nearest := Vector2(99.0, 0.0)
		for i in champion.size():
			var left: float = _lap.FROM - i * HIS_STEP
			var one: Vector2 = champion[i] if id == _lap.CHAMPION else _at(id, left)
			way.append(roundi(one.x * 10.0))
			way.append(roundi(one.y * 10.0))
			if id == _lap.CHAMPION or left <= _lap.OUTS.get(id, -99.0):
				continue
			var wide := absf(one.y - champion[i].y)
			if absf(one.x) < LONG + 0.5 and wide < nearest.x:
				nearest = Vector2(wide, left)
			if one.x * before < 0.0 and left < _lap.SURGE + 1.0:
				passes.append({"when": snappedf(left, 0.01), "id": id, "wide": snappedf(wide, 0.1)})
			before = one.x if one.x else before
		ways[id] = way
		if id != _lap.CHAMPION:
			print("T %s nearest %.1f m at %.1f" % [id, nearest.x, nearest.y])
	var hits := HITS.map(func(hit: Array) -> Dictionary: return {"when": hit[0], "one": hit[1], "other": hit[2], "size": hit[3]})
	# Nobody may be inside anybody else, but as they hit each other.
	for one: String in PLAN:
		for other: String in PLAN:
			for i in champion.size():
				var left: float = _lap.FROM - i * HIS_STEP
				var off := _at(one, left) - _at(other, left)
				if one < other and left < 70.0 and absf(off.x) < LONG and absf(off.y) < 3.5 and left > maxf(_lap.OUTS.get(one, -99.0), _lap.OUTS.get(other, -99.0)):
					print("T %s and %s are in each other at %.1f" % [one, other, left])
	passes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.when > b.when)
	var file := FileAccess.open(TO, FileAccess.WRITE)
	file.store_string(JSON.stringify({"track": _lap.TRACK, "ways": ways, "hits": hits, "passes": passes, "boosts": BOOSTS}))
	print("T passes ", passes.map(func(one: Dictionary) -> String: return "%.1f %s %.0f" % [one.when, one.id.left(5), one.wide]))
	print("T his way ", range(0, champion.size(), 5).map(func(i: int) -> int: return roundi(champion[i].y)))
	print("T the line ", range(0, champion.size(), 5).map(func(i: int) -> int: return roundi(_line(-(_lap.FROM - i * HIS_STEP) * _lap.PACE))))
