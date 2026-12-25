extends SceneTree
## Puts the data folder of a build into one file, data.pak. Export AGR.bat runs it:
##     godot --headless --path . --script tools/pack_data.gd -- <the build>


func _init() -> void:
	var build := OS.get_cmdline_user_args()[0].replace("\\", "/")
	var pack := PCKPacker.new()
	var problem := pack.pck_start(build.path_join("data.pak"))
	var files := _files_in(build.path_join("data"))
	for file in files:
		problem = problem if problem else pack.add_file("res://" + file.trim_prefix(build + "/"), file)
	problem = problem if problem else pack.flush()
	if problem or files.is_empty():
		printerr("The data folder couldn't be packed.")
		quit(1)
		return
	Updater._clean_up(build.path_join("data"))
	quit()


func _files_in(folder: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		files.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		files.append_array(_files_in(folder.path_join(inner)))
	return files
