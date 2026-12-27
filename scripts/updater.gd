class_name Updater
extends Node
## Looks on GitHub for a newer version, on the main menu and when the player goes online,
## and puts it in place of this one if the player says so.
##
## Whether it looks at all is up to data/build.json, which Export AGR.bat puts into
## each build. With "updates" set to false there it does nothing, for builds that
## something else keeps up to date, such as Steam. The game itself doesn't show it.

## Which version is newer than this one. Empty if there is none, or if nobody could say.
signal looked(newer: String)
## What it is doing, and how far along that is, 0 to 1.
signal moved(doing: String, share: float)
signal failed(why: String)

const BUILD := "res://data/build.json"
const RELEASES := "https://api.github.com/repos/sudokek/AGR/releases?per_page=10"
## GitHub sends the old address on to the new one if the project is renamed there, and then
## names its downloads by the new one.
const DOWNLOADS: Array[String] = ["https://github.com/sudokek/AGR/releases/download/", "https://github.com/sudokek/SCRAMJET/releases/download/"]
const PAGE := "https://github.com/sudokek/AGR/releases"
## What the game's own file may be called. Up to 0.21 the updater only knows AGR.exe, so it
## keeps that name for as long as somebody could come from there.
const GAMES: Array[String] = ["SCRAMJET.exe", "AGR.exe"]
## Lists the files of a build, so that the next version can take away what it no longer has.
## It is inside data.pak, where nobody edits it by mistake.
const OWN_FILES := "res://data/files.txt"
## What a player may change or put in and still play online: looks and sounds. Of the
## models that is only the road and the arch over the start. The others say how big a ship
## is and where the scenery can be hit.
const FREE: Array[String] = ["ctex", "png", "jpg", "jpeg", "webp", "gdshader", "gdshaderinc", "sample", "oggvorbisstr", "mp3str", "wav", "ogg", "mp3"]
## Of the files that come with the game, the notes and the shortcut to the saves may be
## changed or thrown away. Windows changes a shortcut by itself.
const NOTES: Array[String] = ["txt", "lnk"]
const FREE_MODELS: Array[String] = ["track", "tunnel_trackpiece", "starting_line"]
## Everything is made ready in here, next to the game, and only then swapped in.
const WORKSHOP := ".update"
## Seconds to wait for the list of versions before going online without it.
const PATIENCE := 6.0
## Seconds without a byte before a download counts as stuck.
const STUCK := 20.0

## {version, url, size, sum} of the newest one there is, as far as is known.
static var newest := {}
static var has_looked := false
## Said yes to it on the main menu, so the multiplayer screen gets it at once.
static var go_now := false
## The version the server wanted when it last sent the player away.
static var on_server := ""
## Whether files are changing places. From here on the game has to start again.
var swapping := false

var _home := home()
var _shop := _home.path_join(WORKSHOP)
var _download: HTTPRequest
var _got := 0
var _waited := 0.0
var _thread: Thread
var _stop := false
## What went where, as [from, to], to put it all back if something fails.
var _swapped: Array[PackedStringArray] = []


static func _build() -> Dictionary:
	var build: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD)) if FileAccess.file_exists(BUILD) else null
	return build if build is Dictionary else {}


## Whether this build looks for newer ones. The project itself never does.
static func is_wanted() -> bool:
	return _build().get("updates", false) == true and version() != ""


static func version() -> String:
	return str(_build().get("version", ""))


static func is_newer(one: String, other: String) -> bool:
	var a := one.split(".")
	var b := other.split(".")
	for i in maxi(a.size(), b.size()):
		var by := (int(a[i]) if i < a.size() else 0) - (int(b[i]) if i < b.size() else 0)
		if by != 0:
			return by > 0
	return false


func _exit_tree() -> void:
	_stop = true
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	if not swapping:
		_clean_up(_shop)


## Clears away what the last update left behind, as the game it replaced was still
## running then.
static func tidy() -> void:
	if is_wanted():
		_clean_up(home().path_join(WORKSHOP))


# --- Looking ---

func look() -> void:
	tidy()
	var web := HTTPRequest.new()
	web.timeout = PATIENCE
	add_child(web)
	web.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		web.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			has_looked = true
			newest = {}
			_read(JSON.parse_string(body.get_string_from_utf8()))
		looked.emit(newer()))
	if web.request(RELEASES) != OK:
		looked.emit.call_deferred("")


## The version to get, or nothing if this is the newest one.
static func newer() -> String:
	return newest.version if newest and is_newer(newest.version, version()) else ""


## Whether nobody can go online without the newer one. A third number, as in 0.25.1, is only
## for small things that no race depends on, so 0.25 and 0.25.1 can race each other.
static func is_needed() -> bool:
	return newer() != "" and newest.version.split(".").slice(0, 2) != version().split(".").slice(0, 2)


## Whether the server wants this very version, so that it sent the player away for files
## that aren't like they came. Getting the version again puts them right.
static func is_changed() -> bool:
	return on_server != "" and on_server == version() and newest.get("version", "") == version()


## One sum of all the files of a build, to show the server that they are the ones it knows
## and that nothing was put in with them. It takes a moment, so it belongs on a thread. The
## project itself isn't a build and has none.
static func sum_of_files(build := "") -> String:
	if build == "":
		if version() == "":
			return ""
		build = home()
	var lines := PackedStringArray()
	var files := Array(_own_files()).filter(func(file: String) -> bool: return not file.get_extension().to_lower() in NOTES)
	for file: String in files + Array(strangers(build)):
		if _is_free(file):
			continue
		lines.append(file + " " + FileAccess.get_sha256(build.path_join(file)))
	lines.sort()
	return "\n".join(lines).sha256_text()


## The one of these files that starts the game.
static func _game_in(files: Array) -> String:
	for game in GAMES:
		if game in files:
			return game
	return ""


static func home() -> String:
	return OS.get_executable_path().get_base_dir()


static func _own_files() -> PackedStringArray:
	var files := PackedStringArray()
	for file in FileAccess.get_file_as_string(OWN_FILES).split("\n", false):
		files.append(file.strip_edges().replace("\\", "/"))
	return files


static func _is_free(file: String) -> bool:
	var kind := file.get_extension().to_lower()
	return kind in FREE or kind == "scn" and FREE_MODELS.any(func(model: String) -> bool: return file.begins_with(".godot/imported/%s.glb-" % model))


## Files in a build's folder that didn't come with it, as the engine loads some of those on
## top of the game. Tracks that the player put in are fine, and so are looks, sounds and
## what Windows leaves.
static func strangers(build: String) -> PackedStringArray:
	var own := {}
	for file in _own_files():
		own[file.to_lower()] = true
	var found := PackedStringArray()
	var folders := [""]
	while folders:
		var folder: String = folders.pop_back()
		var there := DirAccess.open(build.path_join(folder))
		if there == null:
			continue
		there.include_hidden = true
		for inner in there.get_directories():
			if folder.path_join(inner) != WORKSHOP:
				folders.append(folder.path_join(inner))
		for file in there.get_files():
			var is_track := folder == "tracks/game" and file.get_extension() == "json"
			if not own.has(folder.path_join(file).to_lower()) and not is_track and not _is_free(folder.path_join(file)) and not file.to_lower() in ["desktop.ini", "thumbs.db", "files.txt"]:
				found.append(folder.path_join(file))
	return found


func _read(releases: Variant) -> void:
	if not releases is Array:
		return
	var number := RegEx.create_from_string("^v?(\\d+(?:\\.\\d+)*)$")
	for release: Variant in releases:
		if not release is Dictionary or release.get("draft", false) or not release.get("assets") is Array:
			continue
		var tag := number.search(str(release.get("tag_name", "")))
		if not tag or newest and not is_newer(tag.get_string(1), newest.version):
			continue
		for asset: Variant in release.assets:
			if asset is Dictionary and str(asset.get("name", "")).ends_with(".zip"):
				newest = {"version": tag.get_string(1), "url": str(asset.get("browser_download_url", "")), "size": int(asset.get("size", 0)), "sum": str(asset.get("digest", "")).trim_prefix("sha256:")}
				break


# --- Getting it ---

## Whether it can put the newest version in place by itself. Otherwise the player has to
## download it: when the game is somewhere it may not write, or there is no room.
func can_fetch() -> bool:
	if not OS.has_feature("windows") or _game_in(DirAccess.get_files_at(_home)) == "" or not FileAccess.file_exists(_home.path_join("project.binary")):
		return false
	if not DOWNLOADS.any(func(from: String) -> bool: return newest.url.begins_with(from)) or newest.sum.length() != 64 or newest.size <= 0:
		return false
	if DirAccess.make_dir_recursive_absolute(_shop) != OK:
		return false
	var there := DirAccess.open(_shop)
	return there != null and there.get_space_left() > newest.size * 4


func fetch() -> void:
	_stop = false
	_got = 0
	_waited = 0.0
	DirAccess.make_dir_recursive_absolute(_shop)
	_download = HTTPRequest.new()
	_download.use_threads = true
	_download.accept_gzip = false
	_download.download_chunk_size = 262144
	_download.download_file = _zip()
	add_child(_download)
	_download.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		_end_download()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			failed.emit("The download didn't work.")
			return
		_thread = Thread.new()
		_thread.start(_put_in_place))
	moved.emit("Getting it", 0.0)
	if _download.request(newest.url) != OK:
		_end_download()
		failed.emit.call_deferred("The download didn't work.")


func _process(delta: float) -> void:
	if not _download:
		return
	var got := _download.get_downloaded_bytes()
	_waited = 0.0 if got > _got else _waited + delta
	_got = got
	moved.emit("Getting it: %d of %d MB" % [got / 1000000, newest.size / 1000000], minf(float(got) / newest.size, 1.0))
	if _waited > STUCK:
		_download.cancel_request()
		_end_download()
		failed.emit("The download got stuck.")


func _end_download() -> void:
	_download.queue_free()
	_download = null


func _zip() -> String:
	return _shop.path_join("new.zip")


# --- Putting it in place, on a thread of its own ---

func _put_in_place() -> void:
	var why := _unpack()
	_done.call_deferred(why)


func _unpack() -> String:
	_say("Checking it", 0.0)
	if FileAccess.get_sha256(_zip()) != newest.sum:
		return "The download was damaged."
	var zip := ZIPReader.new()
	if zip.open(_zip()) != OK:
		return "The download was damaged."
	var fresh := _shop.path_join("new")
	var names := {}
	var all := zip.get_files()
	for i in all.size():
		if _stop:
			return "Stopped."
		var named := all[i].replace("\\", "/")
		if named.ends_with("/"):
			continue
		# Everything is in one folder, which carries the version's name.
		var file := named.get_slice("/", 0)
		file = named.substr(file.length() + 1)
		if not _is_plain(file):
			return "The download isn't right."
		var data := zip.read_file(all[i])
		var to := fresh.path_join(file)
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var out := FileAccess.open(to, FileAccess.WRITE)
		if not out or not data.is_empty() and not out.store_buffer(data):
			return "There is no room for it."
		out.close()
		names[file] = true
		_say("Unpacking it", float(i) / all.size())
	zip.close()
	if _game_in(names.keys()) == "" or not names.has("project.binary"):
		return "The download isn't right."
	if _stop:
		return "Stopped."
	swapping = true
	_say("Putting it in place", 1.0)
	var old := _shop.path_join("old")
	var gone := []
	for file in _own_files():
		if _is_plain(file) and not names.has(file):
			gone.append(file)
	for file: String in names.keys() + gone:
		var here := _home.path_join(file)
		if FileAccess.file_exists(here) and not _swap(here, old.path_join(file)) or names.has(file) and not _swap(fresh.path_join(file), here):
			_put_back()
			return "Some files of the game are in use."
	return ""


## Whether it is a path that stays inside the game's folder.
static func _is_plain(file: String) -> bool:
	return file != "" and file.is_relative_path() and not file.contains(":") and not ".." in file.split("/")


## A virus scanner may hold on to a new file for a moment, so it tries for a while.
func _swap(from: String, to: String) -> bool:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	for i in 20:
		if DirAccess.rename_absolute(from, to) == OK:
			_swapped.append(PackedStringArray([from, to]))
			return true
		OS.delay_msec(100)
	return false


func _put_back() -> void:
	_swapped.reverse()
	for pair in _swapped:
		DirAccess.rename_absolute(pair[1], pair[0])
	_swapped.clear()
	swapping = false


func _say(doing: String, share: float) -> void:
	moved.emit.call_deferred(doing, share)


# --- Back on the main thread ---

func _done(why: String) -> void:
	if not _thread:
		return
	_thread.wait_to_finish()
	_thread = null
	if why == "":
		# Started with Start with Direct3D 12.bat, it has to stay on that.
		var on := RenderingServer.get_current_rendering_driver_name()
		if OS.create_process(_home.path_join(_game_in(DirAccess.get_files_at(_home))), ["--rendering-driver", on] if on == "d3d12" else []) > 0:
			get_tree().quit()
			return
		_put_back()
		why = "The new version didn't start."
	failed.emit(why)


static func _clean_up(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		_clean_up(folder.path_join(inner))
	DirAccess.remove_absolute(folder)
