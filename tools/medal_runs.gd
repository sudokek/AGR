extends SceneTree
## Has the racers drive for the medals of Time Trial and writes the runs to data/medals. See
## Medals in scripts/medals.gd.
##
## Run it after teach_racers.gd when a map in tracks/game has changed, or when the ships
## drive differently, from the project's folder:
##     godot --headless --audio-driver Dummy --path . --script tools/medal_runs.gd
## That does every map whose road has changed since. With names it does those, and with "all"
## it does all of them. Each map is a program of its own without a window, many at a time.

## Processor cores that are left alone.
const SPARE_CORES := 6
## How daring they are, as in Racers.LEVELS, for one lap and for three. The quick ones set the
## gold time, and from the slower ones come more of the runs for the other two.
const QUICK := {false: [{skill = 0.5, corners = 1.15, slips = 0.1}], true: [{skill = 0.5, corners = 1.08, slips = 0.1}, {skill = 0.5, corners = 1.2, slips = 0.1}]}
const SLOWER := {skill = 0.0, corners = 0.97, slips = 0.5}
## One in so many racers drives with the slower ones.
const SLOWER_EACH := 4
## With fewer quick runs than this that got to the end they all go again, up to so many times.
const ENOUGH := 16
const ROUNDS := 4
## The gold time is that of the quick run that this share of them were quicker than. Over one
## lap that is the second best, and over three the best.
const GOLD := 0.015
## How much longer each medal takes than gold, and how far off its run may be.
const TIMES: Array[float] = [1.13, 1.05, 1.0]
const NEAR := 0.004


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded once the game's own scripts are ready, as in teach_racers.gd.
	await process_frame
	var names := OS.get_cmdline_user_args()
	if names.size() == 2 and names[0] == "drive":
		await _drive(names[1])
	else:
		await _drive_all(names)
	quit()


## One program for each map, as many at once as there are cores to spare.
func _drive_all(names: PackedStringArray) -> void:
	var medals: GDScript = load("res://scripts/medals.gd")
	var layouts: GDScript = load("res://scripts/track_layout.gd")
	var shapes := {}
	var lengths := {}
	for file in DirAccess.get_files_at("res://tracks/game"):
		var id := file.get_basename()
		if not file.ends_with(".json") or names and not "all" in names and not id in names:
			continue
		var road: RefCounted = layouts.load_file("res://tracks/game/" + file)
		if names or medals.of(id, road.shape(), true).is_empty():
			shapes[id] = road.shape()
			lengths[id] = road.length
	print("%d maps to drive" % shapes.size())
	var began := Time.get_ticks_msec()
	# The long ones first, so that none of them is left over at the end.
	var to_do := shapes.keys()
	to_do.sort_custom(func(a: String, b: String) -> bool: return lengths[a] > lengths[b])
	var busy := {}
	while to_do or busy:
		while to_do and busy.size() < maxi(OS.get_processor_count() - SPARE_CORES, 1):
			var id: String = to_do.pop_front()
			busy[id] = OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--fixed-fps", str(Engine.physics_ticks_per_second), "--path", ProjectSettings.globalize_path("res://"), "--script", "tools/medal_runs.gd", "--", "drive", id])
		await create_timer(0.5).timeout
		for id: String in busy.keys():
			if not OS.is_process_running(busy[id]):
				busy.erase(id)
				medals._heads.erase(id)
				print("%s: %s" % [id, _said(medals, id, shapes[id])])
	print("Done in %d s" % ((Time.get_ticks_msec() - began) / 1000))


func _said(medals: GDScript, id: String, shape: String) -> String:
	var parts := PackedStringArray()
	for three: bool in [false, true]:
		var runs: Array = medals.of(id, shape, three)
		if runs.is_empty():
			return "that didn't work"
		parts.append(("3 laps " if three else "1 lap ") + ", ".join(runs.map(func(run: Dictionary) -> String: return "%.3f %s" % [run.time, run.racer])))
	return " | ".join(parts)


## Drives one map, over one lap and over three, and writes down the best.
func _drive(id: String) -> void:
	seed(hash(id))
	var medals: GDScript = load("res://scripts/medals.gd")
	var crews: GDScript = load("res://tools/medal_crew.gd")
	var road: RefCounted = load("res://scripts/track_layout.gd").load_file("res://tracks/game/%s.json" % id)
	var line: RefCounted = load("res://scripts/race_line.gd").new(road)
	var everybody: Array = load("res://scripts/fleet.gd").all().keys()
	var some := everybody.filter(func(_racer: String) -> bool: return randi() % SLOWER_EACH == 0)
	var quick := {false: [], true: []}
	var slower := {false: [], true: []}
	for round_of_them in ROUNDS:
		var out: Array[Node] = []
		for three: bool in quick:
			if quick[three].size() >= ENOUGH:
				continue
			for how: Dictionary in QUICK[three] + [SLOWER]:
				var crew: Node = crews.new()
				root.add_child(crew)
				crew.start(road, line, some if how == SLOWER else everybody, three, how)
				crew.set_meta("into", slower[three] if how == SLOWER else quick[three])
				out.append(crew)
		while out.any(func(crew: Node) -> bool: return crew.left > 0):
			await physics_frame
		for crew in out:
			crew.get_meta("into").append_array(crew.runs)
			crew.queue_free()
		print("%s, round %d: %d and %d quick runs" % [id, round_of_them + 1, quick[false].size(), quick[true].size()])
	var found := {}
	for three: bool in quick:
		if quick[three].is_empty():
			printerr("Nobody got to the end of " + id)
			return
		found[three] = _pick(quick[three], slower[three])
	medals.write(id, road.shape(), found)


## The three runs, bronze first. Of those that are close enough to a medal's time it is
## anybody's, but somebody else for each medal.
func _pick(quick: Array, slower: Array) -> Array:
	quick.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	var gold: float = quick[int(quick.size() * GOLD)].time
	var all := quick + slower
	var picked := []
	for share in [TIMES[2], TIMES[1], TIMES[0]]:
		var free := all.filter(func(run: Dictionary) -> bool: return picked.all(func(other: Dictionary) -> bool: return other.racer != run.racer))
		var off := func(run: Dictionary) -> float: return absf(run.time / (gold * share) - 1.0)
		free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return off.call(a) < off.call(b))
		var close := free.filter(func(run: Dictionary) -> bool: return off.call(run) < NEAR)
		picked.push_front(close.pick_random() if close else free[0])
	return picked
