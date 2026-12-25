extends SceneTree
## Takes the loading screen's pictures: one from each of the game's own maps, without
## anything of the race screen on it. They go to assets/loading. Run it again when a
## map looks different, from the project's folder. It needs a window:
##     godot --path . --script tools/loading_pictures.gd --resolution 1920x1080
## A name with a share of the lap takes that map only: -- scorch:0.4

const SPOTS := {"track_01": 0.12, "downpour": 0.3, "ghost_line": 0.35, "scorch": 0.4, "thunderhead": 0.55, "whiteout": 0.2}
const FOLDER := "res://assets/loading"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var settings := root.get_node("Settings")
	settings._values["pause_away"] = false
	settings._values["vibration"] = 0
	settings._values["auto_throttle"] = true
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var spots := SPOTS.duplicate()
	if OS.get_cmdline_user_args():
		spots.clear()
		for wanted in OS.get_cmdline_user_args():
			spots[wanted.get_slice(":", 0)] = float(wanted.get_slice(":", 1))
	for id: String in spots:
		load("res://scripts/track_layout.gd").current_path = "res://tracks/game/%s.json" % id
		change_scene_to_file("res://scenes/race.tscn")
		await process_frame
		await process_frame
		var race := current_scene
		race.hud.hide()
		race.ship.s = race.ship.layout.length * spots[id]
		race.ship.velocity = Vector2(150, 0)
		await create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_webp(FOLDER.path_join(id + ".webp"), true, 0.86)
	quit()
