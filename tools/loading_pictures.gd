extends SceneTree
## Takes the loading screen's pictures: one from each of the game's own maps, without
## anything of the race screen on it. They go to assets/loading. Run it again when a
## map looks different, from the project's folder. It needs a window:
##     godot --path . --script tools/loading_pictures.gd --resolution 1920x1080
## A name with a share of the lap takes that map only: -- scorch:0.4

const SPOTS := {
	"track_01": 0.5, "downpour": 0.32, "ghost_line": 0.235, "scorch": 0.235, "thunderhead": 0.257, "whiteout": 0.537,
	"undertow": 0.3, "caldera": 0.765, "cloudbreak": 0.085, "caustic": 0.275, "night_bloom": 0.975, "dead_quiet": 0.195,
	"full_circle": 0.938, "joyride": 0.005,
	"high_orbit": 0.335, "fire_and_ice": 0.955, "cliffside": 0.207, "dust_devil": 0.23, "backwater": 0.155,
	"redline": 0.545, "meltdown": 0.93, "prism": 0.336, "breakwater": 0.145, "overgrowth": 0.57, "avalanche": 0.592, "deep_freeze": 0.362,
	"dead_fleet": 0.2, "low_tide": 0.32, "highbough": 0.5, "rootbound": 0.487, "force_twelve": 0.525, "icebound": 0.34,
	"motherlode": 0.473, "open_cut": 0.36, "viridian_speedway": 0.13, "liner": 0.042,
}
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
