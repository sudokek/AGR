extends SceneTree
## Writes down which version a build is and one sum of all its files, for the server to
## know the newest version by. Set version on the server.bat runs it:
##     godot --headless --path . --script tools/build_sum.gd -- <the build> <where to>


func _init() -> void:
	var said := OS.get_cmdline_user_args()
	ProjectSettings.load_resource_pack(said[0].path_join("data.pak"))
	var file := FileAccess.open(said[1], FileAccess.WRITE)
	if Updater.version() == "" or file == null:
		printerr("That isn't a build, or it can't be written down: %s, %s" % [said[0], said[1]])
		quit(1)
		return
	file.store_string(JSON.stringify({"version": Updater.version(), "sum": Updater.sum_of_files(said[0])}))
	quit()
