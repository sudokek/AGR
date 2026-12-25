class_name DataPack
extends Node
## A build has its data folder in one file, data.pak, so that nobody changes a number in
## there by mistake. This opens it before anything else is loaded, which is why it comes
## first under autoload. The project itself has the folder as it is.

const FILE := "res://data.pak"


func _init() -> void:
	if FileAccess.file_exists(FILE):
		ProjectSettings.load_resource_pack(FILE)


## Where something in res:// is on the disk. With data.pak open, the engine only knows the
## folders as they were when the game started, so whatever looks for tracks that were put
## in or taken out since has to look there.
static func on_disk(path: String) -> String:
	return OS.get_executable_path().get_base_dir().path_join(path.trim_prefix("res://")) if OS.has_feature("template") else path
