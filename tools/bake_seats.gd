extends SceneTree
## Works out how every cockpit sits on every body, so that its rim ends in the hull all round and
## as little of it as possible sinks in, and writes it to data/seats.json for ShipFit. The pairs in
## ShipFit.SEATS were set by hand and stay out of it.
##
## Run it after a body or a cockpit is added or changed, once tools/bake_shapes.gd has been run:
##     godot --headless --path . --script tools/bake_seats.gd
## Add  -- all  to work out every pair again and not only those that are missing.

## The nose that lies ahead of the body while this is worked out. All of them begin alike.
const NOSE := "dart"
## How finely a rim is looked at, in meters.
const FINE := 0.08

## Loaded once the game's own scripts are ready, see tools/bake_shapes.gd.
var _build: GDScript
var _fit: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_build = load("res://scripts/ship_build.gd")
	_fit = load("res://scripts/ship_fit.gd")
	var file: String = _fit.SEATS_FILE
	var seats := {}
	if FileAccess.file_exists(file) and not "all" in OS.get_cmdline_user_args():
		seats = JSON.parse_string(FileAccess.get_file_as_string(file))
	var jobs := []
	var kept := {}
	for body: String in _build.BODIES:
		kept[body] = {}
		for kind: String in _build.COCKPITS:
			if _fit.SEATS.has(body) and _fit.SEATS[body].has(kind):
				continue
			if seats.has(body) and seats[body].has(kind):
				kept[body][kind] = seats[body][kind]
			else:
				jobs.append([body, kind])
	# The triangles are read here, as only one thread may load them.
	var hulls := {}
	var rims := {}
	for job: Array in jobs:
		if not hulls.has(job[0]):
			hulls[job[0]] = Hull.new(_build._tris("body_" + job[0]) + _build._tris("nose_" + NOSE))
		if not rims.has(job[1]):
			rims[job[1]] = _rim_of(_build._tris("cockpit_" + job[1]))
	var found := []
	found.resize(jobs.size())
	if jobs:
		var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
			found[i] = _seat(hulls[jobs[i][0]], rims[jobs[i][1]], _build.BODIES[jobs[i][0]].seat), jobs.size(), 4)
		WorkerThreadPool.wait_for_group_task_completion(task)
	for i in jobs.size():
		kept[jobs[i][0]][jobs[i][1]] = found[i]
	var written := FileAccess.open(file, FileAccess.WRITE)
	written.store_string(JSON.stringify(kept, "\t", false).replace("[\n\t\t\t", "[").replace(",\n\t\t\t", ", ").replace("\n\t\t]", "]") + "\n")
	written.close()
	print("%d seats worked out, %d kept" % [jobs.size(), kept.values().reduce(func(sum: int, of: Dictionary) -> int: return sum + of.size(), 0) - jobs.size()])
	quit()


## The lowest points of a cockpit, where it begins and ends, and how low and high its front tip is.
func _rim_of(tris: Array) -> Dictionary:
	var low := {}
	var front := INF
	var back := -INF
	var points: Array = _fit.points_on(tris, 0.12)
	points.append_array(points.map(func(at: Vector3) -> Vector3: return at * Vector3(-1, 1, 1)))
	for at: Vector3 in points:
		front = minf(front, at.z)
		back = maxf(back, at.z)
		var spot := Vector2(at.x, at.z).snapped(Vector2.ONE * FINE)
		if not low.has(spot) or at.y < low[spot].y:
			low[spot] = at
	var tip := Vector2(INF, -INF)
	for at: Vector3 in points:
		if at.z < front + 0.04:
			tip = Vector2(minf(tip.x, at.y), maxf(tip.y, at.y))
	return {"low": low.values(), "front": front, "back": back, "tip": lerpf(tip.x, tip.y, 0.7)}


## [how wide, how far down in front, how far down at the back] for one cockpit on one body.
static func _seat(hull: Hull, rim: Dictionary, seat: Vector3) -> Array:
	var best := [1.0, 0.0, 0.0]
	var least := INF
	for narrower in 7:
		var wide := 1.0 - narrower * 0.04
		var tops := PackedFloat32Array()
		for at: Vector3 in rim.low:
			tops.append(hull.top(at.x * wide, at.z + seat.z))
		for a in 7:
			for b in 6:
				var ahead := a * 0.04
				var behind := b * 0.04
				var cost := narrower * 0.036 + ahead * 0.5 + behind * 0.6 + absf(ahead - behind) * 0.25
				if cost >= least:
					continue
				var over := 0.0
				var count := 0
				for i in tops.size():
					if tops[i] == -INF:
						continue
					var at: Vector3 = rim.low[i]
					over += maxf(at.y + seat.y - lerpf(ahead, behind, (at.z - rim.front) / (rim.back - rim.front)) - tops[i] - 0.02, 0.0)
					count += 1
					if at.z < rim.front + 0.04:
						over += maxf(rim.tip + seat.y - ahead - tops[i], 0.0) * 2.0
				cost += over / maxi(count, 1) * 60.0
				if cost < least:
					least = cost
					best = [snappedf(wide, 0.01), snappedf(ahead, 0.01), snappedf(behind, 0.01)]
	return best


## Triangles by where they lie seen from above, to ask how high the topmost is.
class Hull:
	var _cells := {}

	func _init(tris: Array) -> void:
		for tri: Array in tris:
			var a: Vector3 = tri[0][0]
			var b: Vector3 = tri[1][0]
			var c: Vector3 = tri[2][0]
			for i in range(floori(minf(a.x, minf(b.x, c.x)) * 4.0), floori(maxf(a.x, maxf(b.x, c.x)) * 4.0) + 1):
				for j in range(floori(minf(a.z, minf(b.z, c.z)) * 4.0), floori(maxf(a.z, maxf(b.z, c.z)) * 4.0) + 1):
					var cell := Vector2i(i, j)
					if not _cells.has(cell):
						_cells[cell] = []
					_cells[cell].append([a, b, c])

	func top(x: float, z: float) -> float:
		# A little off, so that it never falls right between two triangles.
		x += 0.00137
		z += 0.00091
		var high := -INF
		for tri: Array in _cells.get(Vector2i(floori(x * 4.0), floori(z * 4.0)), []):
			var a: Vector3 = tri[0]
			var b: Vector3 = tri[1]
			var c: Vector3 = tri[2]
			var whole := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
			if absf(whole) < 1e-9:
				continue
			var u := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / whole
			var v := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / whole
			if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
				high = maxf(high, a.y * u + b.y * v + c.y * (1.0 - u - v))
		return high
