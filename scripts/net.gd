extends Node
## Playing with others: the room the player is in, who else is there and what they are
## going to race. Autoloaded as Net. How the computers reach each other is up to a
## NetLink, and what happens in the race itself is in OnlineRacers.

## Somebody came, left or changed something.
signal changed
## The room is gone. `why` is a sentence for the player.
signal closed(why: String)
signal race_over
signal player_left(id: int)
signal heard(from: int, what: Dictionary)
signal packet(from: int, waited: float, data: PackedByteArray)

## Where the server is. That file stays out of the public code.
const SERVER := "res://data/server.json"
const KEPT := "user://online.cfg"
const TRACKS := "res://tracks/game"
const RACE := "res://scenes/race.tscn"
const SCREEN := "res://scenes/online.tscn"
## Goes up whenever games before and after a change can't race each other any more.
const VERSION := 1
const HOST := 1
const MOST_PLAYERS := Racers.PLACES
const NAME_LENGTH := 16
const REASONS := {
	"no server": "The server can't be reached.",
	"lost": "The connection was lost.",
	"blocked": "Your network blocks the game (UDP).",
	"host left": "The host left, so the room is closed.",
	"no room": "There is no room with that code.",
	"version": "That room uses another version of the game.",
	"full": "That room is full.",
	"busy": "The server is full. Try again later.",
}

## Why the player isn't in the room any more, until they have read it.
var news := ""

var link: NetLink
var me := 0
var code := ""
## By number: {name, look, ready, has}. `has` is the fingerprint of the track picked, as that
## player has it, so that nobody races on another version of it.
var players := {}
## {track, bots, difficulty, print}. `bots` is whether they fill the grid, and the
## difficulty is theirs.
var settings := {}
## The race under way: {track, difficulty, grid}. The grid has {p: a player} or {ai: a
## bot} for each place, first to last. Its order also numbers the ships.
var race := {}
var racing := false
## Whether the player came in the middle of it, and only watches.
var watching := false
## Whether the player says they are ready. The host can start without it.
var is_ready := false
## What the others said while this computer was still loading the track, as [from, what,
## when it came].
var early := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if link:
		link.poll(delta)


func is_host() -> bool:
	return me == HOST


## Whether the player is in a room.
func in_room() -> bool:
	return code != ""


# --- Coming and going ---

func host_room() -> void:
	if _connect():
		settings = _with_print({"track": tracks()[0][0], "bots": true, "difficulty": Settings.of("difficulty")})
		link.host(fingerprint(), about_me(), settings)


func join_room(wanted: String) -> void:
	if _connect():
		link.join(wanted.strip_edges().to_upper(), fingerprint(), about_me())


func leave() -> void:
	if link:
		link.close()
	_forget()


func _connect() -> bool:
	leave()
	var server: Variant = JSON.parse_string(FileAccess.get_file_as_string(SERVER)) if FileAccess.file_exists(SERVER) else null
	if not server is Dictionary:
		_say_why.call_deferred("This copy of the game has no server set up.")
		return false
	# For trying things out against a server somewhere else, on this computer for one.
	var other := OS.get_environment("AGR_SERVER").rsplit(":", true, 1)
	if other.size() == 2:
		server = {"host": other[0], "port": other[1]}
	link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	link.opened.connect(_on_opened)
	link.closed.connect(_on_closed)
	link.joined.connect(_on_told)
	link.told.connect(_on_told)
	link.left.connect(_on_left)
	link.settings_changed.connect(_on_settings)
	link.started.connect(_on_started)
	link.ended.connect(_on_ended)
	link.said.connect(_on_said)
	link.packet.connect(func(from: int, waited: float, data: PackedByteArray) -> void:
		if from != me:
			packet.emit(from, waited, data))
	return true


func _forget() -> void:
	link = null
	me = 0
	code = ""
	players.clear()
	settings = {}
	race = {}
	racing = false
	watching = false
	is_ready = false


func _on_opened(number: int, room: String, picked: Dictionary, others: Dictionary, under_way: Dictionary) -> void:
	me = number
	code = room
	for id: int in others:
		_meet(id, others[id])
	if is_host():
		changed.emit()
		return
	if not under_way.is_empty():
		race = read_race(under_way)
	_on_settings(picked)
	if race and race.track == settings.track and players[me].has == settings.print and settings.print:
		_go_to_race(true)


func _on_closed(why: String) -> void:
	_forget()
	_say_why(REASONS.get(why, "That didn't work."))


func _say_why(why: String) -> void:
	news = why
	closed.emit(why)


func _on_left(id: int) -> void:
	players.erase(id)
	player_left.emit(id)
	changed.emit()


## Takes in what a player says about themselves, as far as it makes sense.
func _meet(id: int, about: Dictionary) -> void:
	players[id] = {"name": clean_name(str(about.get("name", ""))), "look": ShipBuild.clean(about.get("look")), "ready": bool(about.get("ready", false)), "has": str(about.get("has", ""))}


func _on_told(id: int, about: Dictionary) -> void:
	_meet(id, about)
	changed.emit()


# --- The player ---

func my_name() -> String:
	var config := ConfigFile.new()
	config.load(KEPT)
	return clean_name(str(config.get_value("online", "name", "")))


func set_my_name(text: String) -> void:
	var config := ConfigFile.new()
	config.load(KEPT)
	config.set_value("online", "name", clean_name(text))
	config.save(KEPT)


static func clean_name(text: String) -> String:
	var kept := ""
	for letter in text.strip_edges():
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			kept += letter
	kept = kept.left(NAME_LENGTH)
	return kept if kept else "Player"


func about_me() -> Dictionary:
	return {"name": my_name(), "look": ShipBuild.load_choice(), "ready": is_ready, "has": print_of(str(settings.get("track", "")))}


# --- The room ---

## The tracks there are, as [file name without ending, name].
static func tracks() -> Array:
	var found := []
	for file in DirAccess.get_files_at(TRACKS):
		if file.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRACKS.path_join(file)))
			if data is Dictionary:
				found.append([file.get_basename(), str(data.get("name", file.get_basename()))])
	return found


static func name_of_track(track: String) -> String:
	for known: Array in tracks():
		if known[0] == track:
			return known[1]
	return track


static func path_of(track: String) -> String:
	return TRACKS.path_join(track.get_file().validate_filename() + ".json")


static func print_of(track: String) -> String:
	return FileAccess.get_md5(path_of(track)) if track and FileAccess.file_exists(path_of(track)) else ""


## Everything that decides how ships drive. It has to be the same for everybody.
static func fingerprint() -> String:
	var rules := "%d %s %s %s" % [VERSION, ShipTune.POINT, ShipTune.FLEET, ShipTune.PARTS]
	for number in ShipTune.BASE.get_property_list():
		if number.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			rules += " %s=%s" % [number.name, ShipTune.BASE.get(number.name)]
	return rules.md5_text()


static func _with_print(picked: Dictionary) -> Dictionary:
	return picked.merged({"print": print_of(picked.track)}, true)


## For the host.
func change(what: String, value: Variant) -> void:
	settings = _with_print(settings.merged({what: value}, true))
	players[me].has = settings.print
	link.set_settings(settings)
	changed.emit()


func _on_settings(picked: Dictionary) -> void:
	settings = {"track": str(picked.get("track", "")), "bots": bool(picked.get("bots", true)), "difficulty": str(picked.get("difficulty", "medium")), "print": str(picked.get("print", ""))}
	players[me].has = print_of(settings.track)
	if players.has(HOST):
		players[HOST].has = settings.print
	link.tell(about_me())
	changed.emit()


func set_ready(now: bool) -> void:
	is_ready = now
	players[me].ready = now
	link.tell(about_me())
	changed.emit()


## Who can't race the track that is picked, as they don't have it like the host does.
func without_track() -> Array:
	return players.values().filter(func(player: Dictionary) -> bool: return player.has != settings.get("print")).map(func(player: Dictionary) -> String: return player.name)


# --- The race ---

## For the host: puts everybody on the grid and starts. With bots, the players are in
## the middle of it, as in a race alone, and the bots take all the places that are
## left, in ships nobody else is using. Whoever doesn't have the track stays in the room.
func start_race() -> void:
	var people := players.keys().filter(func(id: int) -> bool: return players[id].has == settings.print)
	people.shuffle()
	var grid := []
	var ids: Array = Fleet.all().keys()
	for player: Dictionary in players.values():
		ids.erase(player.look.ship)
	ids.shuffle()
	var chance := {}
	for id: String in ids.slice(0, Racers.PLACES - people.size() if settings.bots else 0):
		chance[id] = Pilot.traits_of(Pilot.file().ships.get(id, {})).skill + randfn(0.0, 0.2)
	var bots := chance.keys()
	bots.sort_custom(func(a: String, b: String) -> bool: return chance[a] > chance[b])
	for id: String in bots:
		grid.append({"ai": id})
	var from := mini(Racers.PLAYER_PLACE - 1 - people.size() / 2, grid.size())
	for id: int in people:
		grid.insert(maxi(from, 0), {"p": id})
	link.start({"track": settings.track, "difficulty": settings.difficulty, "grid": grid})


func _on_started(what: Dictionary) -> void:
	race = read_race(what)
	is_ready = false
	for player: Dictionary in players.values():
		player.ready = false
	if not race.grid.any(func(entry: Dictionary) -> bool: return entry.get("p") == me):
		# Without the track. The others race, and this player waits in the room.
		changed.emit()
		return
	if print_of(race.track) == "":
		leave()
		_say_why("That race couldn't be joined.")
		return
	_go_to_race(false)


func _go_to_race(only_watch: bool) -> void:
	racing = true
	watching = only_watch
	early.clear()
	TrackLayout.from_editor = false
	TrackLayout.current_path = path_of(race.track)
	Racers.wanted = true
	get_tree().paused = false
	get_tree().change_scene_to_file(RACE)


## A race as the host sent it, with nothing in it that can't be. Those who have left
## since keep their places, as those number the ships.
func read_race(what: Dictionary) -> Dictionary:
	var grid := []
	for entry: Variant in what.get("grid", []):
		if entry is Dictionary and int(entry.get("p", 0)) > 0:
			grid.append({"p": int(entry.p)})
		elif entry is Dictionary and Fleet.has(str(entry.get("ai", ""))):
			grid.append({"ai": str(entry.ai)})
	var level := str(what.get("difficulty", ""))
	return {"track": str(what.get("track", "")), "difficulty": level if Racers.LEVELS.has(level) else "medium", "grid": grid.slice(0, Racers.PLACES)}


func _on_said(from: int, what: Dictionary) -> void:
	if racing and heard.get_connections().is_empty():
		early.append([from, what, Time.get_ticks_msec()])
	else:
		heard.emit(from, what)


func _on_ended() -> void:
	race = {}
	watching = false
	if racing:
		racing = false
		race_over.emit()
	changed.emit()


## Out of the race and back to the room. When the host does that, everybody does.
func back_to_room() -> void:
	if is_host():
		link.end()
		race = {}
	racing = false


func say(what: Dictionary, to := 0) -> void:
	if link:
		link.say(what, to)


func send(data: PackedByteArray) -> void:
	if link:
		link.send(data)


## Seconds to the server.
func delay() -> float:
	return link.delay if link else 0.0
