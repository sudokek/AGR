class_name SteamName
## What the player is called on Steam, read from what Steam keeps on this computer. The
## game doesn't have to be on Steam for it. Nothing checks it: it is just a name to
## begin with.

static var _found := ""
static var _looked := false


## Whoever signed in last, or empty without Steam.
static func find() -> String:
	if not _looked:
		_looked = true
		_found = _read(_folder().path_join("config/loginusers.vdf"))
	return _found


static func _folder() -> String:
	if OS.get_name() != "Windows":
		return OS.get_environment("HOME").path_join(".steam/steam")
	var said := []
	OS.execute("reg", ["query", "HKCU\\Software\\Valve\\Steam", "/v", "SteamPath"], said)
	var words := "".join(said).split("REG_SZ")
	return words[1].strip_edges() if words.size() > 1 else "C:/Program Files (x86)/Steam"


## The file has a block for everybody who ever signed in here, and when they last did.
static func _read(path: String) -> String:
	var latest := ""
	var latest_at := -1
	var who := ""
	var pair := RegEx.create_from_string("\"(\\w+)\"\\s+\"((?:[^\"\\\\]|\\\\.)*)\"")
	for found in pair.search_all(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""):
		match found.get_string(1).to_lower():
			"personaname":
				who = found.get_string(2).c_unescape()
			"timestamp":
				if int(found.get_string(2)) > latest_at:
					latest_at = int(found.get_string(2))
					latest = who
	return latest
