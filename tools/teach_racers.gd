extends SceneTree
## Teaches the racers the game's own tracks: 31 of them take every corner at all kinds
## of speeds, and what each corner allows is written to data/lessons. See Practice.
##
## Run it after a track in tracks/game changes, or after the ships drive differently,
## from the project's folder. Without names it does all of them, one after the other:
##     godot --headless --fixed-fps 120 --path . --script tools/teach_racers.gd -- track_01
## Racers on a track without lessons go by the speeds that are worked out for it.

const CREW := 31
## Seconds of driving on each track.
const SECONDS := 300.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded once the game's own scripts are ready, like in bake_shapes.gd. Naming one of
	# them as a type in this file would load it too early.
	await process_frame
	var practice: GDScript = load("res://scripts/practice.gd")
	var names := OS.get_cmdline_user_args()
	if names.is_empty():
		for file in DirAccess.get_files_at("res://tracks/game"):
			if file.ends_with(".json"):
				names.append(file.get_basename())
	for id in names:
		var road: RefCounted = load("res://scripts/track_layout.gd").load_file("res://tracks/game/%s.json" % id)
		var given: String = practice.GIVEN.path_join(practice.file_of(road))
		if FileAccess.file_exists(given):
			DirAccess.remove_absolute(given)
		var crew: Node = practice.new()
		crew.keep = false
		root.add_child(crew)
		crew.start(road, Callable(), CREW)
		while crew.clock < SECONDS:
			await physics_frame
		crew.save(practice.GIVEN)
		var said := PackedStringArray()
		for corners: Array in crew._tallies:
			said.append(" ".join(corners.map(func(tally: Array) -> String:
				var tries: float = tally.reduce(func(sum: float, speed: Array) -> float: return sum + speed[0] + speed[1], 0.0)
				return "%.2f(%d)" % [practice.lesson_from(tally), tries])))
		print("%s: %s" % [id, " | ".join(said)])
		crew.queue_free()
		await process_frame
	quit()
