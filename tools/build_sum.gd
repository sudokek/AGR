extends SceneTree
## Writes down which version a build is and one sum of all its files, for the server to
## know the newest version by. Set version on the server.bat runs it:
##     godot --headless --path . --script tools/build_sum.gd -- <the build> <where to>
## If the file there has a version already that only the third number sets apart, that one is
## kept in it under "also", as the two can race each other.


func _init() -> void:
	var said := OS.get_cmdline_user_args()
	ProjectSettings.load_resource_pack(said[0].path_join("data.pak"))
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(said[1])) if FileAccess.file_exists(said[1]) else null
	var file := FileAccess.open(said[1], FileAccess.WRITE)
	if Updater.version() == "" or file == null:
		printerr("That isn't a build, or it can't be written down: %s, %s" % [said[0], said[1]])
		quit(1)
		return
	file.store_string(JSON.stringify({"version": Updater.version(), "sum": Updater.sum_of_files(said[0]), "also": also(before, Updater.version())}))
	quit()


## The sums of the other versions that may stay on, by version.
static func also(before: Variant, version: String) -> Dictionary:
	if not before is Dictionary or not before.get("version") is String or before.version.split(".").slice(0, 2) != version.split(".").slice(0, 2):
		return {}
	var others: Dictionary = before.get("also", {})
	others[before.version] = before.get("sum", "")
	others.erase(version)
	return others
