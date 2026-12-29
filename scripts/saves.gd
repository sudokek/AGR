extends Node
## The folder with the player's ships, times, ghosts, career and settings. It was called AGR
## until 0.25, and the first start of a newer version moves what is in there over to this one,
## once. It also keeps a copy of all of that from each of the last days the game was started.
## It comes before everything that reads a save, see autoload.

const OLD := "AGR"
const NEW := "SCRAMJET"
## Says that the old folder has been emptied, so that a game from back then can be used
## again without its saves getting mixed up with these.
const MOVED := "user://moved.txt"
## What the engine makes by itself, which isn't worth keeping or moving.
const MADE := ["shader_cache", "vulkan", "logs"]

## Says that the project has played on copies of those saves, see bring().
const BROUGHT := "user://brought.txt"

const COPIES := "user://backups"
const DAYS := 7
## The file with the career. A good copy of it is always kept, see _drop_old().
const CAREER := "career.json"
## What isn't copied: what the engine made, what the game makes again, the copies, and the
## key, which should be in one place only.
const NOT_COPIED := ["shader_cache", "vulkan", "logs", "backups", "crashes", "weekly", "tracks_from_others", "tapes", "replay_maps", "objectdb_snapshots", "host.key", "moved.txt", "brought.txt"]
## More ghosts than this are left out of the copies (bytes).
const MOST := 200000000

var _task := -1


func _init() -> void:
	var here := OS.get_user_data_dir()
	if here.get_file() != NEW:
		return
	var old := here.get_base_dir().path_join(OLD)
	if FileAccess.file_exists(MOVED) or not DirAccess.dir_exists_absolute(old):
		return
	# Only the game itself moves anything. The project and its tools are used beside the last
	# version, which still needs its folder.
	if OS.has_feature("template") or "--move-saves" in OS.get_cmdline_user_args():
		move(old, here)
	else:
		bring(old, here)


func _ready() -> void:
	if OS.has_feature("template") or "--move-saves" in OS.get_cmdline_user_args():
		_copy_today()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


## Copies what is newer there. Until the saves are moved, whatever was played last counts.
static func bring(old: String, new: String) -> void:
	_bring_into(old, new)
	var note := FileAccess.open(BROUGHT, FileAccess.WRITE)
	if note:
		note.store_line("Until moved.txt is here too, these are copies of the saves in the folder %s." % OLD)


static func _bring_into(old: String, new: String) -> void:
	DirAccess.make_dir_recursive_absolute(new)
	for file in DirAccess.get_files_at(old):
		if _is_newer(old.path_join(file), new.path_join(file)):
			DirAccess.copy_absolute(old.path_join(file), new.path_join(file))
	for folder in DirAccess.get_directories_at(old):
		if folder not in MADE:
			_bring_into(old.path_join(folder), new.path_join(folder))


static func _is_newer(one: String, other: String) -> bool:
	return not FileAccess.file_exists(other) or FileAccess.get_modified_time(one) > FileAccess.get_modified_time(other)


## Moves all saves from one folder to the other. Each file or folder goes in one piece, so
## it is always in one of the two, whatever happens on the way, and what is there already
## stays as it is.
static func move(old: String, new: String) -> void:
	var all_there := _move_into(old, new, MADE)
	# The logs are only of use together with a crash, but they are the player's too.
	if DirAccess.dir_exists_absolute(old.path_join("logs")):
		all_there = _move_into(old.path_join("logs"), new.path_join("logs"), []) and all_there
	if all_there:
		# What the engine made is made again. The old folder only goes once it is empty.
		for folder: String in MADE:
			_drop(old.path_join(folder))
		DirAccess.remove_absolute(old)
		var note := FileAccess.open(MOVED, FileAccess.WRITE)
		if note:
			note.store_line("The saves from the folder %s are in here since %s." % [OLD, Time.get_date_string_from_system()])


## Whether nothing is left behind that should have come along.
static func _move_into(old: String, new: String, but: Array) -> bool:
	var fine := true
	DirAccess.make_dir_recursive_absolute(new)
	for file in DirAccess.get_files_at(old):
		if FileAccess.file_exists(new.path_join(file)):
			if not FileAccess.file_exists(BROUGHT) or not _is_newer(old.path_join(file), new.path_join(file)):
				continue
			# Only a copy, from before the last time the old version was played.
			DirAccess.remove_absolute(new.path_join(file))
		if DirAccess.rename_absolute(old.path_join(file), new.path_join(file)) != OK:
			fine = false
	for folder in DirAccess.get_directories_at(old):
		if folder in but:
			continue
		if not DirAccess.dir_exists_absolute(new.path_join(folder)):
			if DirAccess.rename_absolute(old.path_join(folder), new.path_join(folder)) != OK:
				fine = false
		else:
			fine = _move_into(old.path_join(folder), new.path_join(folder), []) and fine
	return fine


## The copy of a day is made when the game is first started on it, before anything is changed.
## What is small is copied at once, and the folders with tracks and ghosts beside everything else.
func _copy_today() -> void:
	var to := COPIES.path_join(Time.get_date_string_from_system())
	if DirAccess.dir_exists_absolute(to):
		return
	var files := Array(DirAccess.get_files_at("user://")).filter(func(file: String) -> bool: return file not in NOT_COPIED and not file.ends_with(".new"))
	# Nobody can go on from a broken career, and an earlier start of today that was cut off may
	# have left a good one in here.
	if career_in("user://".path_join(CAREER)).is_empty():
		files.erase(CAREER)
	var folders := Array(DirAccess.get_directories_at("user://")).filter(func(folder: String) -> bool: return folder not in NOT_COPIED)
	if files.is_empty():
		return
	var part := to + ".part"
	DirAccess.make_dir_recursive_absolute(part)
	for file: String in files:
		DirAccess.copy_absolute("user://".path_join(file), part.path_join(file))
	_task = WorkerThreadPool.add_task(func() -> void:
		var room := [MOST]
		for folder: String in folders:
			_copy_folder("user://".path_join(folder), part.path_join(folder), room)
		DirAccess.rename_absolute(part, to)
		_drop_old())


static func _copy_folder(from: String, to: String, room: Array) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		room[0] -= FileAccess.get_size(from.path_join(file))
		if room[0] < 0:
			return
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		_copy_folder(from.path_join(folder), to.path_join(folder), room)


## Only the last few days stay. Nothing goes that isn't called like a day.
static func _drop_old() -> void:
	var days := _days()
	# The newest good career stays however old it is, as the file itself may be broken since then.
	var good := careers().filter(func(path: String) -> bool: return not career_in(path).is_empty())
	for day: String in days.slice(0, maxi(days.size() - DAYS, 0)):
		if good.is_empty() or good[0] != COPIES.path_join(day).path_join(CAREER):
			_drop(COPIES.path_join(day))


## The folders of the days, oldest first. One that was cut off still has .part at its end.
static func _days() -> Array:
	if not DirAccess.dir_exists_absolute(COPIES):
		return []
	var days := Array(DirAccess.get_directories_at(COPIES)).filter(func(day: String) -> bool: return RegEx.create_from_string("^\\d{4}-\\d\\d-\\d\\d(\\.part)?$").search(day) != null)
	days.sort()
	return days


static func _drop(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	for inside in DirAccess.get_directories_at(folder):
		_drop(folder.path_join(inside))
	DirAccess.remove_absolute(folder)


## Where the copies of the career are, newest first, for when the file itself can't be read any
## more. A day may have none, or a broken one.
static func careers() -> Array:
	var days := _days()
	days.reverse()
	return days.map(func(day: String) -> String: return COPIES.path_join(day).path_join(CAREER))


## What is in a career's file, or nothing if it isn't there, is empty, was cut off or is broken.
static func career_in(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary and data.has("money") and data.has("ship") else {}
