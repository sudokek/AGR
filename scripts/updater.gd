class_name Updater
extends Node
## Looks for a newer version, now and then (see UpdateWatch) and when the player goes online,
## and gets it by itself while the player does something else (`quiet`). It goes in place of
## this one when the game closes, or at once if the player says so. Whoever doesn't want it
## keeps this one, but can't play online with it.
##
## Next to a version's .zip there is a list of every file in it, made by tools/list_files.py.
## The game compares its own files with that and only gets those that are different, out of
## the middle of the .zip. If that can't work, it gets the whole .zip.
##
## Whether it looks at all is up to data/build.json, which Export AGR.bat puts into
## each build. With "updates" set to false there it does nothing, for builds that
## something else keeps up to date, such as Steam. The game itself doesn't show it.

## Which version is newer than this one. Empty if there is none, or if nobody could say.
signal looked(newer: String)
## What it is doing, and how far along that is, 0 to 1.
signal moved(doing: String, share: float)
signal failed(why: String)
## All of it is here, and waits to go in.
signal made_ready

const BUILD := "res://data/build.json"
## Where it looks, unless the build says somewhere else under "from". That has to answer like
## GitHub does, with its downloads in the same folder or further in.
const RELEASES := "https://api.github.com/repos/sudokek/AGR/releases?per_page=10"
## GitHub sends the old address on to the new one if the project is renamed there, and then
## names its downloads by the new one.
const DOWNLOADS: Array[String] = ["https://github.com/sudokek/AGR/releases/download/", "https://github.com/sudokek/SCRAMJET/releases/download/"]
## Where players find the game.
const PAGE := "https://sudokek.itch.io/scramjet"
## What the game's own file may be called. It was AGR.exe up to the first 0.26. The updaters
## of 0.22 and later know both names.
const GAMES: Array[String] = ["SCRAMJET.exe", "AGR.exe"]
## Lists the files of a build, so that the next version can take away what it no longer has.
## It is inside data.pak, where nobody edits it by mistake.
const OWN_FILES := "res://data/files.txt"
## What a player may change or put in and still play online: looks and sounds. Of the
## models that is only the road and the arch over the start. The others say how big a ship
## is and where the scenery can be hit.
const FREE: Array[String] = ["ctex", "png", "jpg", "jpeg", "webp", "gdshader", "gdshaderinc", "sample", "oggvorbisstr", "mp3str", "wav", "ogg", "mp3"]
## Of the files that come with the game, the notes, the shortcut to the saves and the .bat
## files may be changed or thrown away. Windows changes a shortcut by itself.
const NOTES: Array[String] = ["txt", "lnk", "bat"]
const FREE_MODELS: Array[String] = ["track", "tunnel_trackpiece", "starting_line"]
## Everything is made ready in here, next to the game, and only then swapped in.
const WORKSHOP := ".update"
## In the workshop: what is ready to go in, as {version, came, gone}. It is still there at the
## next start if the game was ended before that could happen.
const READY := "ready.json"
## In the workshop too, and open as long as a game is at work in there, so that no other one
## clears it away. Windows doesn't let go of an open file.
const BUSY := "busy"
## The version the player doesn't want.
const REFUSED := "user://not_now.txt"
## Seconds to wait for the list of versions before going online without it.
const PATIENCE := 6.0
## Seconds without a byte before a download counts as stuck.
const STUCK := 20.0
## Changed files this close together in the .zip are got in one go, with what is between
## them (bytes). Asking for each by itself takes longer than that.
const GAP := 262144
const MOST_PIECES := 40
## With more than this much of the .zip to get, it gets all of it.
const TOO_MUCH := 0.6

## {version, url, size, sum, list} of the newest one there is, as far as is known. The list
## has {url, size, sum} too, or nothing if that version came without one.
static var newest := {}
## Said yes to it on the main menu, so the multiplayer screen gets it at once.
static var go_now := false
## The version the server wanted when it last sent the player away.
static var on_server := ""
## The one that gets a newer version by itself. It stays when the screen changes.
static var quiet: Updater
## Whether files are changing places. From here on the game has to start again.
var swapping := false
## Whether it leaves it at having everything ready, until the game closes.
var waits := false
var is_ready := false
var has_failed := false
## The version it gets by itself.
var gets := ""

var _home := home()
var _shop := _home.path_join(WORKSHOP)
var _download: HTTPRequest
var _got := 0
var _waited := 0.0
## Bytes to get, and how many of them came with the pieces before this one.
var _size := 0
var _before := 0
## What the newest version's list says about each of its files, and which of them this game
## needs. Empty when it gets the whole .zip.
var _list := {}
var _wanted := PackedStringArray()
## The pieces of the .zip those are in, each from its first to its last byte.
var _pieces: Array[Vector2i] = []
## Whether the last look got an answer.
var reached := false
var _thread: Thread
var _stop := false
var _held: FileAccess
## The files that go in, and those of this version that the new one doesn't have.
var _came := PackedStringArray()
var _gone := PackedStringArray()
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
	if is_ready and not swapping:
		_put_in_place()
	if _held:
		_held = null
		if not swapping:
			_clean_up(_shop)
	if quiet == self:
		quiet = null


## Clears away what the last update left behind, as the game it replaced was still
## running then.
static func tidy() -> void:
	if is_wanted() and not _is_taken():
		_clean_up(home().path_join(WORKSHOP))


## Whether a game is at work in the workshop, this one or another.
static func _is_taken() -> bool:
	var path := home().path_join(WORKSHOP).path_join(BUSY)
	return FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK


# --- By itself ---

## Gets the newest version while the game goes on. False if it can't be put in place here.
static func begin(tree: SceneTree) -> bool:
	if quiet:
		return true
	var made := Updater.new()
	if not made.can_fetch():
		made.free()
		return false
	made.waits = true
	made.gets = newer()
	made.process_mode = Node.PROCESS_MODE_ALWAYS
	made.ready.connect(made.fetch)
	quiet = made
	tree.root.add_child.call_deferred(made)
	return true


## The player keeps this version. Nothing more is got until there is a newer one than that.
static func refuse() -> void:
	var file := FileAccess.open(REFUSED, FileAccess.WRITE)
	if file:
		file.store_string(newer())
	drop()


## Stops getting it, and leaves out what is ready. The next one can begin a moment later.
static func drop() -> void:
	if quiet:
		quiet.is_ready = false
		quiet.queue_free()
		quiet = null


static func is_refused() -> bool:
	return newer() != "" and FileAccess.file_exists(REFUSED) and FileAccess.get_file_as_string(REFUSED) == newer()


static func allow() -> void:
	DirAccess.remove_absolute(REFUSED)


## At the start: puts in what was ready when the last game was ended before it could, and
## starts again. True if this one has to close for that.
static func finish() -> bool:
	if not is_wanted() or not FileAccess.file_exists(home().path_join(WORKSHOP).path_join(READY)) or _is_taken():
		return false
	var left := Updater.new()
	var went := left._read_ready() and left._put_in_place() == "" and left._start_new()
	left.free()
	return went


# --- Looking ---

func look() -> void:
	tidy()
	reached = false
	var web := HTTPRequest.new()
	web.timeout = PATIENCE
	add_child(web)
	web.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		web.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			reached = true
			newest = {}
			_read(JSON.parse_string(body.get_string_from_utf8()))
		looked.emit(newer()))
	if web.request(_source()) != OK:
		looked.emit.call_deferred("")


static func _source() -> String:
	return str(_build().get("from", RELEASES))


## The version to get, or nothing if this is the newest one.
static func newer() -> String:
	return newest.version if newest and is_newer(newest.version, version()) else ""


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
		var whole := {}
		var list := {}
		for asset: Variant in release.assets:
			if not asset is Dictionary:
				continue
			var file := {"url": str(asset.get("browser_download_url", "")), "size": int(asset.get("size", 0)), "sum": str(asset.get("digest", "")).trim_prefix("sha256:")}
			var named := str(asset.get("name", ""))
			if named.ends_with(".zip") and not whole:
				whole = file
			elif named == tag.get_string(1) + ".json":
				list = file
		if whole:
			newest = whole.merged({"version": tag.get_string(1), "list": list})


# --- Getting it ---

## Whether it can put the newest version in place by itself. Otherwise the player has to
## download it: when the game is somewhere it may not write, or there is no room.
func can_fetch() -> bool:
	if not OS.has_feature("windows") or _game_in(DirAccess.get_files_at(_home)) == "" or not FileAccess.file_exists(_home.path_join("project.binary")):
		return false
	if not _is_good(newest) or not _held and _is_taken():
		return false
	if DirAccess.make_dir_recursive_absolute(_shop) != OK:
		return false
	var there := DirAccess.open(_shop)
	return there != null and there.get_space_left() > newest.size * 4


## Whether something may be downloaded: from where the versions are, and with a sum to check
## it by.
static func _is_good(file: Dictionary) -> bool:
	var url := str(file.get("url", ""))
	var is_ours := DOWNLOADS.any(func(start: String) -> bool: return url.begins_with(start)) if _source() == RELEASES else url.begins_with(_source().get_base_dir() + "/")
	return is_ours and str(file.get("sum", "")).length() == 64 and int(file.get("size", 0)) > 0


func fetch() -> void:
	_stop = false
	is_ready = false
	has_failed = false
	_clean_up(_shop)
	DirAccess.make_dir_recursive_absolute(_shop)
	if not _held:
		_held = FileAccess.open(_shop.path_join(BUSY), FileAccess.WRITE)
	if _is_good(newest.get("list", {})):
		moved.emit("Looking at what is new", 0.0)
		_start_getting(newest.list.size)
		_get_file(newest.list.url, _shop.path_join("list.json"), PackedStringArray(), func(code: int) -> void:
			if code == 200:
				_on_thread(_compare, _on_compared)
			else:
				_fetch_whole())
	else:
		_fetch_whole()


func _fetch_whole() -> void:
	_wanted.clear()
	_start_getting(newest.size)
	moved.emit("Getting it", 0.0)
	_get_file(newest.url, _shop.path_join("new.zip"), PackedStringArray(), func(code: int) -> void:
		if code == 200:
			_on_thread(_unpack, _done)
		else:
			_fail("The download didn't work."))


func _on_compared(why: String) -> void:
	if why:
		_fail(why)
	elif _pieces.is_empty():
		_fetch_whole()
	else:
		_start_getting(_pieces.reduce(func(sum: int, piece: Vector2i) -> int: return sum + piece.y - piece.x + 1, 0))
		_get_piece(0)


func _get_piece(which: int) -> void:
	if which == _pieces.size():
		_on_thread(_unpack_pieces, _done)
		return
	var piece := _pieces[which]
	_get_file(newest.url, _piece(which), PackedStringArray(["Range: bytes=%d-%d" % [piece.x, piece.y]]), func(code: int) -> void:
		# Whoever answers with another code doesn't hand out pieces.
		if code != 206:
			_fetch_whole()
			return
		_before += piece.y - piece.x + 1
		_get_piece(which + 1), piece.y - piece.x + 1)


func _fail(why: String) -> void:
	has_failed = true
	failed.emit(why)


func _start_getting(size: int) -> void:
	_size = size
	_before = 0


## Downloads something into a file and says what the answer's code was. Without a connection
## it is over instead.
func _get_file(url: String, to: String, headers: PackedStringArray, then: Callable, most := -1) -> void:
	_got = 0
	_waited = 0.0
	_download = HTTPRequest.new()
	_download.use_threads = true
	_download.accept_gzip = false
	_download.download_chunk_size = 262144
	_download.body_size_limit = most
	_download.download_file = to
	add_child(_download)
	_download.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		_end_download()
		if result == HTTPRequest.RESULT_SUCCESS or result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
			then.call(code)
		else:
			_fail("The download didn't work."))
	if _download.request(url, headers) != OK:
		_end_download()
		_fail.call_deferred("The download didn't work.")


func _process(delta: float) -> void:
	if not _download:
		return
	var got := _download.get_downloaded_bytes()
	_waited = 0.0 if got > _got else _waited + delta
	_got = got
	if _download.download_file.get_extension() != "json":
		var form := "Getting it: %.1f of %.1f MB" if _size < 10000000 else "Getting it: %.0f of %.0f MB"
		moved.emit(form % [(_before + got) / 1000000.0, _size / 1000000.0], minf(float(_before + got) / _size, 1.0))
	if _waited > STUCK:
		_download.cancel_request()
		_end_download()
		_fail("The download got stuck.")


func _end_download() -> void:
	_download.queue_free()
	_download = null


func _piece(which: int) -> String:
	return _shop.path_join("piece_%d" % which)


## Does something on a thread of its own, which says what went wrong, and hands that on.
func _on_thread(what: Callable, then: Callable) -> void:
	_thread = Thread.new()
	_thread.start(func() -> void:
		var why: String = what.call()
		_end_thread.call_deferred(why, then))


func _end_thread(why: String, then: Callable) -> void:
	if not _thread:
		return
	_thread.wait_to_finish()
	_thread = null
	then.call(why)


# --- Which maps are different in the newest version ---

## Says which of these maps have another road there, for one that isn't getting the version
## itself. What can't be found out counts as the same.
func compare_maps(tracks: Array, then: Callable) -> void:
	if not newest.get("list"):
		then.call([])
		return
	failed.connect(func(_why: String) -> void: then.call([]), CONNECT_ONE_SHOT)
	var path := OS.get_user_data_dir().path_join("newer_list.json")
	_get_file(newest.list.url, path, PackedStringArray(), func(code: int) -> void:
		var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if code == 200 and FileAccess.get_sha256(path) == newest.list.sum else null
		DirAccess.remove_absolute(path)
		if not list is Dictionary or not list.get("files") is Dictionary:
			then.call([])
			return
		# The player's own maps are in that folder too, and no version has those.
		var left := tracks.filter(func(track: String) -> bool:
			var about: Variant = list.files.get(track.trim_prefix("res://"))
			return about is Array and about.size() == 6 and FileAccess.get_sha256(track) != about[0])
		_compare_map(left, list.files, [], then))


## Gets one of them after the other out of the .zip and looks at its road, as something else
## in its file may be what changed.
func _compare_map(left: Array, files: Dictionary, others: Array, then: Callable) -> void:
	if left.is_empty():
		then.call(others)
		return
	var track: String = left.pop_back()
	var about: Array = files[track.trim_prefix("res://")]
	var path := OS.get_user_data_dir().path_join("newer_map.json")
	var from := int(about[2])
	var most := maxi(int(about[3]), 1)
	_get_file(newest.url, path, PackedStringArray(["Range: bytes=%d-%d" % [from, from + most - 1]]), func(code: int) -> void:
		var data := FileAccess.get_file_as_bytes(path) if code == 206 else PackedByteArray()
		if data and int(about[4]) == 1:
			data = _inflated(data, int(about[1]), int(about[5]))
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_buffer(data)
			file.close()
		# Not by its name: that would need the whole game, and builds are packed with this script alone.
		var layouts: GDScript = load("res://scripts/track_layout.gd")
		if FileAccess.get_sha256(path) == about[0] and layouts.call("load_file", path).call("shape") != layouts.call("load_file", track).call("shape"):
			others.append(track)
		DirAccess.remove_absolute(path)
		_compare_map(left, files, others, then), most)


# --- Finding out what is new, on a thread of its own ---

## Works out which files to get, and in which pieces of the .zip they are. Without any
## pieces it takes the whole .zip.
func _compare() -> String:
	_list = {}
	_wanted.clear()
	_pieces.clear()
	var path := _shop.path_join("list.json")
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.get_sha256(path) == newest.list.sum else null
	if not list is Dictionary or int(list.get("size", 0)) != newest.size or not list.get("files") is Dictionary:
		return ""
	var files: Dictionary = list.files
	if _game_in(files.keys()) == "" or not files.has("project.binary"):
		return ""
	for file: String in files:
		if _stop:
			return "Stopped."
		if not _is_plain(file) or not files[file] is Array or files[file].size() != 6:
			return ""
		if FileAccess.get_sha256(_home.path_join(file)) != files[file][0]:
			_wanted.append(file)
		if _wanted.size() % 50 == 0:
			_say("Looking at what is new", 0.0)
	if _wanted.is_empty():
		return "Every file is as it should be. Try again in a minute."
	var parts: Array[Vector2i] = []
	for file in _wanted:
		parts.append(Vector2i(int(files[file][2]), int(files[file][2]) + maxi(int(files[file][3]), 1) - 1))
	parts.sort()
	var gap := GAP
	while _pieces.is_empty() or _pieces.size() > MOST_PIECES:
		_pieces.clear()
		for part in parts:
			if _pieces and part.x - _pieces[-1].y <= gap:
				_pieces[-1].y = maxi(_pieces[-1].y, part.y)
			else:
				_pieces.append(part)
		gap *= 2
	if _pieces.reduce(func(sum: int, piece: Vector2i) -> int: return sum + piece.y - piece.x + 1, 0) > newest.size * TOO_MUCH:
		_pieces.clear()
	_list = files
	return ""


# --- Making it ready and putting it in place, on a thread of its own ---

## The changed files, out of the pieces.
func _unpack_pieces() -> String:
	var open: Array[FileAccess] = []
	for i in _pieces.size():
		open.append(FileAccess.open(_piece(i), FileAccess.READ))
	for i in _wanted.size():
		if _stop:
			return "Stopped."
		var file := _wanted[i]
		var about: Array = _list[file]
		var at := int(about[2])
		var which := _pieces.find_custom(func(piece: Vector2i) -> bool: return piece.x <= at and at <= piece.y)
		if not open[which]:
			return "The download was damaged."
		open[which].seek(at - _pieces[which].x)
		var data := open[which].get_buffer(int(about[3]))
		if int(about[4]) == 1:
			data = _inflated(data, int(about[1]), int(about[5]))
		var why := _write(file, data)
		if why:
			return why
		if FileAccess.get_sha256(_shop.path_join("new").path_join(file)) != about[0]:
			return "The download was damaged."
		_say("Unpacking it", float(i) / _wanted.size())
	open.clear()
	var all := {}
	for file: String in _list:
		all[file] = true
	return _make_ready(_wanted, all)


## The engine doesn't take what is in a .zip as it is, but does with the start and end that
## a .gz has around the same thing.
static func _inflated(packed: PackedByteArray, size: int, crc: int) -> PackedByteArray:
	var whole := PackedByteArray([0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 0xff])
	whole.append_array(packed)
	var end := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	end.encode_u32(0, crc)
	end.encode_u32(4, size)
	whole.append_array(end)
	return whole.decompress(size, FileAccess.COMPRESSION_GZIP) if size else PackedByteArray()


## Into the workshop.
func _write(file: String, data: PackedByteArray) -> String:
	var to := _shop.path_join("new").path_join(file)
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var out := FileAccess.open(to, FileAccess.WRITE)
	if not out or not data.is_empty() and not out.store_buffer(data):
		return "There is no room for it."
	out.close()
	return ""


## Everything, out of the whole .zip.
func _unpack() -> String:
	_say("Checking it", 0.0)
	var path := _shop.path_join("new.zip")
	if FileAccess.get_sha256(path) != newest.sum:
		return "The download was damaged."
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return "The download was damaged."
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
		var why := _write(file, zip.read_file(all[i]))
		if why:
			return why
		names[file] = true
		_say("Unpacking it", float(i) / all.size())
	zip.close()
	if _game_in(names.keys()) == "" or not names.has("project.binary"):
		return "The download isn't right."
	return _make_ready(PackedStringArray(names.keys()), names)


## Notes down what goes in, and what this version has and the new one doesn't. `all` has every
## file of the new version.
func _make_ready(came: PackedStringArray, all: Dictionary) -> String:
	_came = came.duplicate()
	_gone.clear()
	for file in _own_files():
		if _is_plain(file) and not all.has(file):
			_gone.append(file)
	var note := FileAccess.open(_shop.path_join(READY), FileAccess.WRITE)
	if not note or not note.store_string(JSON.stringify({"version": newest.version, "came": _came, "gone": _gone})):
		return "There is no room for it."
	return ""


## What another start of the game made ready. False if that isn't newer than this one.
func _read_ready() -> bool:
	var note: Variant = JSON.parse_string(FileAccess.get_file_as_string(_shop.path_join(READY)))
	if not note is Dictionary or not note.get("came") is Array or not note.get("gone") is Array or not is_newer(str(note.get("version", "")), version()):
		return false
	_came = PackedStringArray(note.came)
	_gone = PackedStringArray(note.gone)
	return Array(_came + _gone).all(_is_plain)


## Swaps in what came, and takes away what is no longer needed. If the game was ended in the
## middle of it, this goes on from there.
func _put_in_place() -> String:
	swapping = true
	var old := _shop.path_join("old")
	for file in _came:
		var here := _home.path_join(file)
		var fresh := _shop.path_join("new").path_join(file)
		var is_here := FileAccess.file_exists(here)
		if is_here and not FileAccess.file_exists(fresh):
			continue
		if is_here and not _swap(here, old.path_join(file)) or not _swap(fresh, here):
			_put_back()
			return "Some files of the game are in use."
	for file in _gone:
		if FileAccess.file_exists(_home.path_join(file)) and not _swap(_home.path_join(file), old.path_join(file)):
			_put_back()
			return "Some files of the game are in use."
	DirAccess.remove_absolute(_shop.path_join(READY))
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
	if why:
		_fail(why)
		return
	is_ready = true
	if waits:
		made_ready.emit()
	else:
		put_in()


## Puts it in place now, and starts the game again.
func put_in() -> void:
	waits = false
	if _thread:
		return
	moved.emit("Putting it in place", 1.0)
	_on_thread(_put_in_place, func(why: String) -> void:
		if why == "" and _start_new():
			get_tree().quit()
			return
		is_ready = false
		_fail(why if why else "The new version didn't start."))


## Starts the game that is in place now. Without one everything goes back to how it was.
func _start_new() -> bool:
	# Started with Start with Direct3D 12.bat, it has to stay on that.
	var on := RenderingServer.get_current_rendering_driver_name()
	if OS.create_process(_home.path_join(_game_in(DirAccess.get_files_at(_home))), ["--rendering-driver", on] if on == "d3d12" else []) > 0:
		return true
	_put_back()
	return false


static func _clean_up(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		_clean_up(folder.path_join(inner))
	DirAccess.remove_absolute(folder)
