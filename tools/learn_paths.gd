extends SceneTree
## Shows the racers the paths that players took: reads their ghosts and writes where on
## the road they drove to data/paths, a file for each of the game's own tracks. Nothing
## else is taken from a ghost, neither its speeds nor whose it is. RaceLine and Pilot
## say what the racers do with it.
##
## "Learn from ghosts.bat" next to this gets the ghosts from the server first, and lets
## the racers practise again afterwards. By itself, from the project's folder:
##     godot --headless --path . --script tools/learn_paths.gd

## Where ghosts are looked for: the ones from the server, and those of this computer.
const FOLDERS := ["res://ghosts", "user://ghosts"]
## The most paths a track gets. Everybody's fastest lap comes first, then everybody's
## second one, and so on.
const MOST := 8
## How much of a lap has to be there, 0 to 1, for it to count as one.
const WHOLE := 0.9
## How many steps ahead and back a path is evened out over, and how often.
const SMOOTH := 4
const ROUNDS := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded once the game's own scripts are ready, like in bake_shapes.gd.
	var ghost: GDScript = load("res://scripts/ghost.gd")
	var line: GDScript = load("res://scripts/race_line.gd")
	var practice: GDScript = load("res://scripts/practice.gd")
	var files: Array[String] = []
	for folder: String in FOLDERS:
		_find(ProjectSettings.globalize_path(folder), files)
	DirAccess.make_dir_recursive_absolute(line.PATHS)
	for file in DirAccess.get_files_at("res://tracks/game"):
		if not file.ends_with(".json"):
			continue
		var road: TrackLayout = load("res://scripts/track_layout.gd").load_file("res://tracks/game/" + file)
		# By player: their laps on this version of the track, as {time, roads}.
		var laps := {}
		var seen := {}
		var runs := 0
		for path in files:
			var head: Dictionary = ghost.head_of(path)
			var which := "%s %s %s" % [head.get("by"), head.get("time"), head.get("on")]
			if head.get("shape") != road.shape() or seen.has(which):
				continue
			seen[which] = true
			var found := _laps_of(ghost.read(path), road, line.STEP)
			if found:
				runs += 1
				laps[head.by] = laps.get(head.by, []) + found
		var to: String = line.PATHS.path_join(practice.file_of(road))
		if FileAccess.file_exists(to):
			DirAccess.remove_absolute(to)
		var paths := []
		for who: String in laps:
			laps[who].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
		for rank in MOST:
			var next := []
			for who: String in laps:
				if rank < laps[who].size():
					next.append(laps[who][rank])
			next.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
			paths.append_array(next)
		paths = paths.slice(0, MOST)
		if paths.is_empty():
			print("%s: no ghosts, the racers keep to their own lines" % file.get_basename())
			continue
		# Without the old paths, so that this is the line that was worked out.
		var own: RefCounted = line.new(road)
		var off := 0.0
		for path: Dictionary in paths:
			off += _even_out(path, road, own, line.STEP)
		var out := FileAccess.open(to, FileAccess.WRITE)
		out.store_string(JSON.stringify({"step": line.STEP, "paths": paths}))
		out.close()
		print("%s: %d paths from %d runs by %d players, %.1f m from the racers' own line on average" % [file.get_basename(), paths.size(), runs, laps.size(), off / paths.size()])
	quit()


func _find(folder: String, files: Array[String]) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".ghost"):
			files.append(folder.path_join(file))
	for inside in DirAccess.get_directories_at(folder):
		# Those are copies of others that are there too.
		if inside != Ghost.SHARED:
			_find(folder.path_join(inside), files)


## The laps in a run: for each of the track's roads, how far to the side the ship was
## every `step` metres, or null where it wasn't.
func _laps_of(run: Dictionary, road: TrackLayout, step: float) -> Array:
	var names: Array = run.get("drives", [])
	var drive: PackedFloat32Array = run.get("drive", PackedFloat32Array())
	if "road" not in names or "s" not in names or "x" not in names or drive.size() % names.size() != 0:
		return []
	var roads := road.roads()
	var laps := []
	var lap := _blank(roads, step)
	var began := 0
	var count := drive.size() / names.size()
	for i in count:
		var on := int(drive[i * names.size() + names.find("road")])
		var s := drive[i * names.size() + names.find("s")]
		var x := drive[i * names.size() + names.find("x")]
		if on < 0 or on >= roads.size() or not is_finite(s) or not is_finite(x):
			return []
		if i > 0:
			var before := (i - 1) * names.size()
			var from := drive[before + names.find("s")]
			if int(drive[before + names.find("road")]) == on:
				if on == 0 and from - s > road.length * 0.5:
					_finish(lap, laps, (i - began) * int(run.every) / 120.0, road, step)
					lap = _blank(roads, step)
					began = i
				elif s > from and s - from < 60.0:
					for k in range(ceili(from / step), mini(floori(s / step) + 1, lap[on].size())):
						if k >= 0:
							lap[on][k] = lerpf(drive[before + names.find("x")], x, (k * step - from) / (s - from))
	_finish(lap, laps, (count - began) * int(run.every) / 120.0, road, step)
	return laps


func _blank(roads: Array[TrackLayout], step: float) -> Array:
	return roads.map(func(road: TrackLayout) -> Array:
		var row := []
		row.resize(maxi(ceili(road.length / step), 2))
		return row)


## Keeps a lap if enough of it is there. Through a split it is on one of the paths.
func _finish(lap: Array, laps: Array, time: float, road: TrackLayout, step: float) -> void:
	var there := 0.0
	for row: Array in lap:
		there += row.reduce(func(sum: float, x: Variant) -> float: return sum + float(x != null), 0.0) * step
	if there > road.length * WHOLE:
		laps.append({"time": snappedf(time, 0.01), "roads": lap})


## Takes the wobbles out of a path, and lets it run into the racers' own line where the
## player wasn't. Returns how far it is from that line on average.
func _even_out(path: Dictionary, road: TrackLayout, own: RefCounted, step: float) -> float:
	var sum := 0.0
	var count := 0
	var roads := road.roads()
	for r in roads.size():
		var row: Array = path.roads[r]
		if row.all(func(x: Variant) -> bool: return x == null):
			path.roads[r] = null
			continue
		var n := row.size()
		var mine := range(n).map(func(i: int) -> float: return own.best_x(roads[r], i * step, 1.0))
		var off := range(n).map(func(i: int) -> float: return 0.0 if row[i] == null else row[i] - mine[i])
		for i in n:
			if row[i] != null:
				sum += absf(off[i])
				count += 1
		for round in ROUNDS:
			var even := []
			for i in n:
				var near := 0.0
				for k in range(-SMOOTH, SMOOTH + 1):
					near += off[clampi(i + k, 0, n - 1) if r > 0 else posmod(i + k, n)]
				even.append(near / (SMOOTH * 2 + 1))
			off = even
		path.roads[r] = range(n).map(func(i: int) -> int: return roundi((mine[i] + off[i]) * 10.0))
	return sum / maxf(count, 1.0)
