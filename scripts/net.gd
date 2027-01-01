extends Node
## Playing with others: the server the player is on, who else is there and what they are
## going to race. Autoloaded as Net. How the computers reach each other is up to a
## NetLink, and what happens in the race itself is in OnlineRacers.

## Somebody came, left or changed something.
signal changed
## The player isn't on the server any more. `why` is a sentence for them.
signal closed(why: String)
## The host left, and somebody else is it now.
signal host_changed
signal race_over
## The connection was lost in a race, and this tries to get it back. `is_back` is when it has:
## the player has the same number as before, and the others may be further on.
signal lost
signal is_back
## Somebody with the host's rights wants the race to start with those who are there.
signal hurried
signal player_left(id: int)
## Somebody whose connection was lost has their place again, maybe with a game started anew.
signal player_back(id: int)
signal heard(from: int, what: Dictionary)
signal packet(from: int, waited: float, data: PackedByteArray)
## Everything that waited has gone to the server, or it stopped halfway.
signal uploaded(worked: bool)

## Where the server is. That file stays out of the public code.
const SERVER := "res://data/server.json"
const KEPT := "user://online.cfg"
## Whoever has this file can do what a host can, on every server. It is only on the
## computer of whoever runs them. See Multiplayer in docs/STATS.md.
const KEY := "user://host.key"
const TRACKS := "res://tracks/game"
const SCREEN := "res://scenes/online.tscn"
## Tracks that hosts sent, each named by its fingerprint. The player's own stay as they are.
const SENT := "user://tracks_from_others"
## Bytes of a track, and letters of it that go in one message.
const LONGEST_TRACK := 400000
const LONGEST_SENT := 15000
## How many messages a track may take.
const MOST_PARTS := 10
## Seconds before a track goes out, so that those who want it all get it at once.
const GATHER := 0.5
## Seconds between two parts of logos that are sent to the others, so that nothing else has to wait.
const LOGO_EVERY := 0.25
## Goes up whenever games before and after a change can't race each other any more.
const VERSION := 1
const MOST_PLAYERS := Racers.PLACES
const NAME_LENGTH := 16
## Seconds between two words from the host about where its music is.
const MUSIC_EVERY := 2.0
## Seconds this tries to get back into a race, and between two tries.
const BACK_WITHIN := 45.0
const AGAIN_EVERY := 1.5
## Seconds after which nobody can be in the same race any more, once the game was closed.
const TICKET_LASTS := 900.0
const REASONS := {
	"no server": "The server can't be reached.",
	"lost": "The connection was lost.",
	"blocked": "Your network blocks the game (UDP).",
	"version": "The server needs the newest version of the game, with none of its files changed.",
	"busy": "The server is full. Try again later.",
	"kicked": "You were kicked. You can come back.",
	"banned": "The host banned you from that server. You can still play on another one.",
	"barred": "You are banned from multiplayer.",
}

## Why the player isn't on the server any more, until they have read it.
var news := ""

var link: NetLink
var chat_box: ChatBox
## Whether the server knows this computer's key, so that the player can do what a host can.
var trusted := false
var me := 0
## Whoever has been there longest: picks what is raced, and flies the bots.
var host := 0
## Which of the servers it is, or 0 while the player is on none. Everybody goes to 1
## until that is full.
var number := 0
## By number: {name, look, number, ready, has, takes}. `number` is their racing number. `has` is the fingerprint of the track picked,
## as that player has it, so that nobody races on another version of it. `takes` is whether
## they let hosts send them tracks, and `sync` whether the others are to hear their music.
var players := {}
## {track, name, print, from, bots, difficulty, wild, hazards}. `from` is who picked the track and can
## send it. `bots` is whether they fill the grid, and the difficulty is theirs. `wild` is
## whether ships may have more than ShipTune.MOST points in a stat.
var settings := {}
## The race under way: {track, print, difficulty, grid, wild, hazards}. The grid has {p: a player} or {ai: a
## bot} for each place, first to last. Its order also numbers the ships.
var race := {}
## How the last race here ended, first to last, as key_of names them. For the host's next grid.
var last_order: Array = []
var racing := false
## Whether the player came in the middle of it, and only watches.
var watching := false
## Whether they were in it before their game went down, so that their ship is in it already.
var is_returning := false
## Whether the server sent the player away as it needs the newest version, until the
## multiplayer screen has seen it.
var needs_newest := false
## The track asked for last, and the one to send, with the seconds until then.
var _asked := ""
var _to_send := ""
var _send_in := 0.0
## The names of the player's own logos that the others still need, and seconds until the next part.
var _logos_to_send: Array[String] = []
var _logo_parts: Array[Dictionary] = []
var _logo_in := 0.0
## Logos that others were asked for, and what came of them so far, by name.
var _logos_asked := {}
var _logos_coming := {}
## What has come so far of a track that somebody sends.
var _parts := ""
## Whether the player says they are ready.
var is_ready := false
## Whether the race is loaded and in front of the player.
var in_front := false
## What the others said while this computer was still loading the track, as [from, what,
## when it came].
var early := []
## What the players who lost their connection during this race had said about themselves.
var away := {}
## Seconds left to get back into a race after the connection was lost, or 0, the connection
## that is being tried for that, and the seconds until the next one.
var _back_left := 0.0
var _new_link: NetLink
var _again_in := 0.0
var _ticket := ""
## What Updater.sum_of_files said.
var _sum := ""
var _music_in := 0.0
## Takes lap times and ghosts to the server, one after another.
var _post: NetLink
var uploading := false
## Bytes of ghosts to send, and those up to and with the one under way.
var _upload_size := 0
var _upload_gone := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.changed.connect(_on_setting)
	Music.started.connect(func(_title: String, _artist: String) -> void: _music_in = 0.0)
	get_tree().create_timer(5.0).timeout.connect(Updater.tidy)


func _exit_tree() -> void:
	if link:
		link.close()


func _process(delta: float) -> void:
	if link:
		link.poll(delta)
	if _back_left > 0.0:
		_get_back(delta)
	if _post:
		_post.poll(delta)
	if _to_send and link:
		_send_in -= delta
		if _send_in <= 0.0:
			_send_track()
	if (_logos_to_send or _logo_parts) and link:
		_logo_in -= delta
		if _logo_in <= 0.0:
			_logo_in = LOGO_EVERY
			_send_logo()
	_music_in -= delta
	if _music_in <= 0.0 and me and music_from() == me and players.size() > 1:
		_music_in = MUSIC_EVERY
		var playing := Music.now()
		if playing:
			# Where it is by the time the server has this.
			playing.at += delay()
			say({"music": playing})


func is_host() -> bool:
	return me != 0 and me == host


## Whether the player picks what is raced, and when.
func can_host() -> bool:
	return is_host() or trusted


## Whether the player can become the host in place of whoever it is now. Not during a race,
## as the host's computer flies the bots.
func can_claim() -> bool:
	return trusted and not is_host() and race.is_empty()


func claim_host() -> void:
	link.claim()


## Whether the player is on a server.
func is_on() -> bool:
	return number != 0


# --- Coming and going ---

func play() -> void:
	if _connect():
		# For whoever is there first.
		settings = _with_print({"track": tracks()[0][0], "bots": true, "difficulty": Settings.of("difficulty"), "song": "", "wild": false, "hazards": true})
		var mine := link
		var sum := [""]
		var task := WorkerThreadPool.add_task(func() -> void: sum[0] = Updater.sum_of_files())
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		_sum = sum[0]
		if link == mine:
			# They may have been in a race when their game or their computer went down.
			var kept: Variant = _kept("in_race", {})
			var is_fresh: bool = kept is Dictionary and Time.get_unix_time_from_system() - float(kept.get("at", 0.0)) < TICKET_LASTS
			link.play(fingerprint(), about_me(), settings, _sum, str(kept.get("ticket", "")) if is_fresh else "")


func leave() -> void:
	if _ticket:
		_keep_ticket(false)
	if link:
		link.close()
	_forget()
	last_order = []


func _connect() -> bool:
	leave()
	var server := address()
	if server.is_empty():
		_say_why.call_deferred("This copy of the game has no server set up.")
		return false
	link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	_listen()
	return true


func _listen() -> void:
	link.opened.connect(_on_opened)
	link.closed.connect(_on_closed)
	link.joined.connect(_on_told)
	link.told.connect(_on_told)
	link.left.connect(_on_left)
	link.host_changed.connect(_on_host_changed)
	link.settings_changed.connect(_on_settings)
	link.started.connect(_on_started)
	link.ended.connect(_on_ended)
	link.said.connect(_on_said)
	link.chatted.connect(func(from: int, text: String) -> void: chat_box.hear(from, text))
	link.noted.connect(func(text: String) -> void: chat_box.note(text))
	link.trusted.connect(func() -> void:
		trusted = true
		_tell_sync()
		changed.emit())
	link.hurried.connect(hurried.emit)
	link.packet.connect(func(from: int, waited: float, data: PackedByteArray) -> void:
		if from != me:
			packet.emit(from, waited, data))


# --- Back into a race after the connection was lost ---

## Keeps what gets the player back in, for as long as they are in a race.
func _keep_ticket(has_one: bool) -> void:
	_ticket = link.ticket() if has_one and link else ""
	_keep("in_race", {"ticket": _ticket, "at": Time.get_unix_time_from_system()} if _ticket else null)


## The race stays as it is, and the player flies on, while this tries to get through again.
func _start_getting_back() -> void:
	# One that does nothing, so that nobody has to ask whether there is one.
	link = NetLink.new()
	trusted = false
	_back_left = BACK_WITHIN
	_again_in = 0.0
	lost.emit()


func _get_back(delta: float) -> void:
	_back_left -= minf(delta, 0.1)
	if not racing or _back_left <= 0.0:
		var was_racing := racing
		_stop_getting_back()
		if was_racing:
			# Or it would only begin again. The ticket stays written down, as the race may still be
			# on when the player goes online again.
			racing = false
			_ticket = ""
			_on_closed("lost")
		return
	if _new_link:
		_new_link.poll(delta)
		return
	_again_in -= delta
	if _again_in > 0.0:
		return
	_again_in = AGAIN_EVERY
	var server := address()
	_new_link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	_new_link.closed.connect(func(why: String) -> void:
		_new_link = null
		if why not in ["no server", "lost", "blocked"]:
			# The server doesn't want them.
			_stop_getting_back()
			_on_closed(why))
	_new_link.opened.connect(_on_back_opened)
	_new_link.play(fingerprint(), about_me(), settings, _sum, _ticket)


## Whether the connection was lost in a race and may still come back.
func is_getting_back() -> bool:
	return _back_left > 0.0


func _stop_getting_back() -> void:
	_back_left = 0.0
	if _new_link:
		_new_link.close()
	_new_link = null


func _on_back_opened(mine: int, server: int, first: int, picked: Dictionary, others: Dictionary, under_way: Dictionary) -> void:
	var found := _new_link
	_new_link = null
	_back_left = 0.0
	if not found.is_back or mine != me:
		# That race is over. They are in the lobby of whichever server this is.
		_forget()
		link = found
		_listen()
		_on_opened(mine, server, first, picked, others, under_way)
		news = "The race went on without you."
		race_over.emit()
		return
	link = found
	link.is_strict = true
	_listen()
	host = first
	players.clear()
	for id: int in others:
		_meet(id, others[id])
	_learn_away()
	if FileAccess.file_exists(KEY):
		link.prove(FileAccess.get_file_as_string(KEY).strip_edges().to_utf8_buffer())
	link.tell(about_me())
	_keep_ticket(true)
	is_back.emit()


func _learn_away() -> void:
	var here := players
	players = {}
	for id: int in link.away:
		_meet(id, link.away[id])
	away = players
	players = here


## Where the server is, or empty if this copy of the game doesn't know.
static func address() -> Dictionary:
	# For trying things out against a server somewhere else, on this computer for one.
	var other := OS.get_environment("AGR_SERVER").rsplit(":", true, 1)
	if other.size() == 2:
		return {"host": other[0], "port": other[1]}
	var server: Variant = JSON.parse_string(FileAccess.get_file_as_string(SERVER)) if FileAccess.file_exists(SERVER) else null
	return server if server is Dictionary else {}


func _forget() -> void:
	link = null
	if chat_box:
		chat_box.queue_free()
		chat_box = null
	trusted = false
	me = 0
	host = 0
	number = 0
	players.clear()
	settings = {}
	race = {}
	racing = false
	watching = false
	is_returning = false
	is_ready = false
	in_front = false
	_asked = ""
	_to_send = ""
	_logos_to_send.clear()
	_logo_parts.clear()
	_logos_asked.clear()
	_logos_coming.clear()
	away = {}
	_stop_getting_back()


func _on_opened(mine: int, server: int, first: int, picked: Dictionary, others: Dictionary, under_way: Dictionary) -> void:
	me = mine
	number = server
	host = first
	chat_box = ChatBox.new()
	add_child(chat_box)
	if FileAccess.file_exists(KEY):
		link.prove(FileAccess.get_file_as_string(KEY).strip_edges().to_utf8_buffer())
	for id: int in others:
		_meet(id, others[id])
	if is_host():
		if not under_way.is_empty():
			# Back as the only one there, so nobody flies the bots of that race any more.
			link.end()
		_on_settings(picked)
		_keep_picked()
		changed.emit()
		return
	if not under_way.is_empty():
		race = read_race(under_way)
	_on_settings(picked)
	_learn_away()
	if race and file_of(race.track, race.print):
		is_returning = link.is_back
		_go_to_race(not is_returning)


func _on_closed(why: String) -> void:
	if why == "lost" and racing and not watching and _ticket:
		_start_getting_back()
		return
	_forget()
	needs_newest = why == "version"
	_say_why(REASONS.get(why, "That didn't work."))


func _say_why(why: String) -> void:
	news = why
	closed.emit(why)


func _on_left(id: int, dropped: bool) -> void:
	if dropped and players.has(id):
		# Their ship goes on, see OnlineRacers.
		away[id] = players[id]
	players.erase(id)
	if not dropped:
		player_left.emit(id)
	changed.emit()


## The host left, or somebody took their place. Whoever is next keeps what was picked, as far as they have it, and if
## the others were racing without them, that is over: nobody there could fly the bots.
func _on_host_changed(id: int) -> void:
	var was := is_host()
	host = id
	if is_host():
		if not race.is_empty() and not racing:
			link.end()
			race = {}
		_keep_picked()
	elif was:
		_tell_sync()
	host_changed.emit()
	changed.emit()


## For a new host: what was picked stays, if they have that track, and they can send it.
func _keep_picked() -> void:
	if file_of(settings.track, settings.print) == "":
		settings.track = tracks()[0][0]
		settings = _with_print(settings)
	settings.from = me
	players[me].has = settings.print
	link.set_settings(settings)
	_tell_sync()


## Takes in what a player says about themselves, as far as it makes sense.
func _meet(id: int, about: Dictionary) -> void:
	players[id] = {"name": clean_name(str(about.get("name", ""))), "look": ShipBuild.clean(about.get("look")), "number": ShipBuild._as_number(about.get("number")), "ready": bool(about.get("ready", false)), "has": str(about.get("has", "")), "takes": bool(about.get("takes", true)), "sync": bool(about.get("sync", false))}
	if id != me and players[id].look.logos:
		players[id].look.owner = id
		_ask_for_logos(id)


func _on_told(id: int, about: Dictionary) -> void:
	_meet(id, about)
	if away.erase(id):
		player_back.emit(id)
	changed.emit()


# --- The player ---

## What the player typed, or else what Steam calls them.
func my_name() -> String:
	var typed := str(_kept("name", ""))
	return clean_name(typed if typed else SteamName.find() if Settings.of("steam_name") else "")


## What the player is called in a race: the name they race under in the career, and else the one
## they typed or have on Steam.
func racing_name() -> String:
	if Career.racing() and Career.now.racer:
		return Career.now.racer
	var known := my_name()
	return "YOU" if known == clean_name("") else known


## With nothing typed it is up to Steam again.
func set_my_name(text: String) -> void:
	_keep("name", clean_name(text) if text.strip_edges() else "")


static func _kept(what: String, otherwise: Variant) -> Variant:
	var config := ConfigFile.new()
	config.load(KEPT)
	return config.get_value("online", what, otherwise)


static func _keep(what: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(KEPT)
	config.set_value("online", what, value)
	config.save(KEPT)


static func clean_name(text: String) -> String:
	var kept := ""
	for letter in text.strip_edges():
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			kept += letter
	kept = kept.left(NAME_LENGTH)
	return kept if kept else "Player"


func about_me() -> Dictionary:
	return {"name": my_name(), "look": ShipBuild.load_choice(), "number": ShipBuild.number(), "ready": is_ready, "racing": in_front, "has": _what_i_have(), "takes": takes_tracks(), "sync": can_host() and syncs_music()}


# --- What is going to be raced ---

## The tracks there are, as [file name without ending, name], planet by planet.
static func tracks() -> Array:
	var found := []
	for world in MapList.worlds():
		found += world.maps.map(func(map: Dictionary) -> Array: return [map.id, map.name])
	return found


static func name_of_track(track: String) -> String:
	return MapList.one(track).get("name", track)


static func path_of(track: String) -> String:
	if Weekly.owns(track):
		return Weekly.path_of(track)
	return TRACKS.path_join(track.get_file().validate_filename() + ".json")


static func print_of(track: String) -> String:
	var path := DataPack.on_disk(path_of(track))
	return FileAccess.get_md5(path) if track and FileAccess.file_exists(path) else ""


## Where this computer has a track exactly like the host does: in the game, or as somebody
## sent it. Empty without it.
static func file_of(track: String, printed: String) -> String:
	if printed == "":
		return ""
	if print_of(track) == printed:
		return path_of(track)
	var sent := SENT.path_join(printed + ".json")
	return sent if FileAccess.file_exists(sent) and FileAccess.get_md5(sent) == printed else ""


func _what_i_have() -> String:
	var printed: String = settings.get("print", "")
	return printed if file_of(settings.get("track", ""), printed) else ""


## A fingerprint that came from somebody else, or nothing if it can't be one.
static func _clean_print(text: Variant) -> String:
	return text if text is String and text.length() == 32 and text.is_valid_hex_number() else ""


## Everything that decides how ships drive. It has to be the same for everybody.
static func fingerprint() -> String:
	var rules := "%d %s %s %s %s %s %s %s" % [VERSION, ShipTune.POINT, ShipTune.LESS, ShipTune.FLEET, ShipTune.PARTS, ShipTune.WEIGHT, ShipTune.ARMOR, ShipTune.LOOKS_WEIGH]
	for number in ShipTune.BASE.get_property_list():
		if number.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			rules += " %s=%s" % [number.name, ShipTune.BASE.get(number.name)]
	return rules.md5_text()


static func _with_print(picked: Dictionary) -> Dictionary:
	return picked.merged({"print": print_of(picked.track), "name": name_of_track(picked.track)}, true)


## For the host.
func change(what: String, value: Variant) -> void:
	settings = settings.merged({what: value}, true)
	if what == "track":
		settings = _with_print(settings).merged({"from": me}, true)
	players[me].has = _what_i_have()
	link.set_settings(settings)
	link.tell(about_me())
	if what == "no_logos":
		ShipLogos.look_again()
	Loader.hurry(file_of(settings.track, settings.print))
	changed.emit()


func _on_settings(picked: Dictionary) -> void:
	settings = {"track": str(picked.get("track", "")), "bots": bool(picked.get("bots", true)), "difficulty": str(picked.get("difficulty", "medium")), "print": _clean_print(picked.get("print")), "name": str(picked.get("name", "")).left(60), "from": int(picked.get("from", 0)), "song": str(picked.get("song", "")).left(60), "wild": bool(picked.get("wild", false)), "hazards": bool(picked.get("hazards", true)), "no_logos": _numbers_in(picked.get("no_logos"))}
	ShipLogos.look_again()
	players[me].has = _what_i_have()
	link.tell(about_me())
	Loader.hurry(file_of(settings.track, settings.print))
	_ask_for_track()
	changed.emit()


# --- Music ---

static func syncs_music() -> bool:
	return _kept("sync_music", true) == true


## For the host, and whoever else can do what a host can.
func set_syncs_music(now: bool) -> void:
	_keep("sync_music", now)
	_tell_sync()
	changed.emit()


func _tell_sync() -> void:
	players[me].sync = can_host() and syncs_music()
	link.tell(about_me())
	Music.look_again()


## Whose music everybody hears: the host's, or if the host has Sync music off, that of
## somebody else with a host's rights who has it on. The host never hears another's. 0 is
## nobody, and then everybody has their own.
func music_from() -> int:
	if players.has(host) and players[host].sync:
		return host
	var others := players.keys().filter(func(id: int) -> bool: return players[id].sync)
	return others.min() if others else 0


func hears_others() -> bool:
	return is_on() and not is_host() and not music_from() in [0, me]


## The one that was picked in the lobby, or any. With Sync music off everybody has their own.
func _song_for_race() -> String:
	if not music_from():
		return ""
	Music.suit(MapList.one(settings.track).get("hard", 0.0))
	return settings.song if Music.name_of("race", settings.song) else Music.next_in("race")


## The song a race starts with, if somebody else says so.
func race_song() -> String:
	return race.get("song", "") if racing and (hears_others() or music_from() == me) else ""


# --- Logos on ships ---

## The players whose logos the host has hidden.
func hidden_logos() -> Array:
	return settings.get("no_logos", []) if is_on() else []


## For the host: nobody sees this player's logos any more, or everybody does again.
func hide_logos(id: int, hide: bool) -> void:
	var others := hidden_logos().filter(func(one: int) -> bool: return one != id)
	change("no_logos", others + [id] if hide else others)


static func _numbers_in(from: Variant) -> Array:
	var found := []
	for one: Variant in from if from is Array else []:
		if (one is float or one is int) and found.size() < MOST_PLAYERS:
			found.append(int(one))
	return found


## The player wants to see them again, or doesn't.
func _on_setting(id: String) -> void:
	if id == "others_logos":
		ShipLogos.look_again()
		for one: int in players:
			_ask_for_logos(one)


## Asks a player for the logos on their ship that this computer doesn't know. Only the list of
## shapes is sent, and the server only hands it on.
func _ask_for_logos(id: int) -> void:
	if id == me or not Settings.of("others_logos"):
		return
	for name: String in ShipLogos.missing(players[id].look):
		if not _logos_asked.has(name):
			_logos_asked[name] = true
			say({"want_logo": name}, id)


## The next part of a logo somebody asked for, to everybody at once.
func _send_logo() -> void:
	if _logo_parts.is_empty():
		var name: String = _logos_to_send.pop_front()
		var packed := Marshalls.raw_to_base64(ShipLogos.packed(name))
		for at in range(0, packed.length(), LONGEST_SENT):
			_logo_parts.append({"logo": name, "data": packed.substr(at, LONGEST_SENT), "at": at, "all": packed.length()})
	if _logo_parts:
		say(_logo_parts.pop_front())


func _on_logo_wanted(name: String) -> void:
	# Only what is on the player's own ship.
	if name in _logos_to_send or not players[me].look.logos.any(func(one: Dictionary) -> bool: return one.logo == name) or not ShipLogos.has(name):
		return
	if _logos_to_send.is_empty() and _logo_parts.is_empty():
		_logo_in = GATHER
	_logos_to_send.append(name)


## A part of a logo that is on the ship of whoever sent it.
func _take_logo(from: int, what: Dictionary) -> void:
	var name := str(what.logo)
	if not players.has(from) or not name in ShipLogos.missing(players[from].look):
		return
	var at := int(what.get("at", 0))
	if at == 0:
		_logos_coming[name] = ""
	var so_far: String = _logos_coming.get(name, "")
	if at != so_far.length() or at > Logos.LONGEST * 2:
		return
	so_far += str(what.get("data", "")).left(LONGEST_SENT)
	_logos_coming[name] = so_far
	if so_far.length() < int(what.get("all", 0)):
		return
	_logos_coming.erase(name)
	ShipLogos.take(name, Marshalls.base64_to_raw(so_far))


# --- Tracks from others ---

static func takes_tracks() -> bool:
	return _kept("take_tracks", true) == true


func set_takes_tracks(now: bool) -> void:
	_keep("take_tracks", now)
	players[me].takes = now
	link.tell(about_me())
	_asked = ""
	_ask_for_track()
	changed.emit()


## Asks whoever picked the track for it, if this computer doesn't have it.
func _ask_for_track() -> void:
	if settings.print == "" or settings.print == _asked or players[me].has == settings.print or not takes_tracks():
		return
	_asked = settings.print
	say({"want": settings.print}, settings.from if players.has(settings.from) else host)


## To everybody at once, however many asked.
func _send_track() -> void:
	var path := file_of(settings.track, _to_send)
	var printed := _to_send
	_to_send = ""
	if path == "":
		return
	var data := FileAccess.get_file_as_bytes(path)
	var packed := Marshalls.raw_to_base64(data.compress(FileAccess.COMPRESSION_DEFLATE))
	if data.size() > LONGEST_TRACK or packed.length() > LONGEST_SENT * MOST_PARTS:
		chat_box.note("This track is too big to send to the others.")
		return
	for at in range(0, packed.length(), LONGEST_SENT):
		say({"track": packed.substr(at, LONGEST_SENT), "at": at, "all": packed.length(), "print": printed, "size": data.size()})


## Keeps a track that was sent, if it is the one that is picked and really a track.
func _take_track(what: Dictionary) -> void:
	var size := int(what.get("size", 0))
	if not takes_tracks() or settings.print == "" or players[me].has == settings.print or str(what.get("print")) != settings.print or size <= 0 or size > LONGEST_TRACK:
		return
	var at := int(what.get("at", 0))
	if at == 0:
		_parts = ""
	if at != _parts.length() or at >= LONGEST_SENT * MOST_PARTS:
		return
	_parts += str(what.track)
	if _parts.length() < int(what.get("all", 0)):
		return
	var packed := Marshalls.base64_to_raw(_parts)
	_parts = ""
	var data := packed.decompress(size, FileAccess.COMPRESSION_DEFLATE) if packed else PackedByteArray()
	if data.is_empty() or not TrackLayout.is_track(JSON.parse_string(data.get_string_from_utf8())):
		return
	DirAccess.make_dir_recursive_absolute(SENT)
	var file := FileAccess.open(SENT.path_join(settings.print + ".json"), FileAccess.WRITE)
	if file:
		file.store_buffer(data)
		file.close()
	players[me].has = _what_i_have()
	link.tell(about_me())
	changed.emit()
	if race and not racing and file_of(race.track, race.print):
		_go_to_race(true)


## Whether every ship is kept within ShipTune.MOST points a stat: always, but for the career and
## a lobby whose host allows more.
func keeps_in_bounds() -> bool:
	if Career.racing():
		return false
	return not bool((race if racing else settings).get("wild", false)) if is_on() or racing else true


## The player picked another ship or racing number while on a server.
func tell_look() -> void:
	if is_on() and players.has(me):
		players[me].look = ShipBuild.clean(ShipBuild.load_choice())
		players[me].number = ShipBuild.number()
		link.tell(about_me())
		changed.emit()


func set_ready(now: bool) -> void:
	is_ready = now
	players[me].ready = now
	link.tell(about_me())
	changed.emit()


## Who can't race the track that is picked, as they don't have it like the host does.
func without_track() -> Array:
	return players.values().filter(func(player: Dictionary) -> bool: return player.has != settings.get("print"))


# --- The race ---

## For the host: puts everybody on the grid and starts. With bots, the players are in
## the middle of it, as in a race alone, and the bots take all the places that are
## left, in ships nobody else is using. Whoever doesn't have the track stays in the lobby.
func start_race() -> void:
	if not is_host() and players.has(host) and players[host].has != settings.print:
		# Their computer flies the bots, and says when it goes.
		chat_box.note("The host doesn't have this version of the track. Pick another one.")
		return
	var people := players.keys().filter(func(id: int) -> bool: return players[id].has == settings.print)
	people.shuffle()
	var grid := []
	var ids: Array = Fleet.racers()
	for player: Dictionary in players.values():
		ids.erase(player.look.ship)
	ids.shuffle()
	var chance := {}
	for id: String in ids.slice(0, Racers.PLACES - people.size() if settings.bots else 0):
		chance[id] = Pilot.traits_of(Pilot.file().ships.get(id, {})).skill + randfn(0.0, Racers.GRID_LUCK)
	var bots := chance.keys()
	bots.sort_custom(func(a: String, b: String) -> bool: return chance[a] > chance[b])
	for id: String in bots:
		grid.append({"ai": id})
	var from := mini(Racers.PLAYER_PLACE - 1 - people.size() / 2, grid.size())
	for id: int in people:
		grid.insert(maxi(from, 0), {"p": id})
	if last_order:
		# After the first race it goes the other way round: whoever came in first starts last.
		var by_key := {}
		for entry: Dictionary in grid:
			by_key[key_of(entry)] = entry
		grid = Racers.turned(last_order, by_key.keys()).map(func(key: String) -> Dictionary: return by_key[key])
	link.start({"track": settings.track, "print": settings.print, "difficulty": settings.difficulty, "grid": grid, "song": _song_for_race(), "wild": bool(settings.get("wild", false)), "hazards": bool(settings.get("hazards", true)), "luck": randi() % 1000000})


## Names a place on a grid by who is on it.
static func key_of(entry: Dictionary) -> String:
	return "player %d" % entry.p if entry.has("p") else str(entry.ai)


func _on_started(what: Dictionary) -> void:
	race = read_race(what)
	is_ready = false
	for player: Dictionary in players.values():
		player.ready = false
	if not race.grid.any(func(entry: Dictionary) -> bool: return entry.get("p") == me):
		# Without the track. The others race, and this player waits in the lobby.
		changed.emit()
		return
	if file_of(race.track, race.print) == "":
		leave()
		_say_why("That race couldn't be joined.")
		return
	_go_to_race(false)


## The race is loaded. The server has to know, as only somebody who has it in front of
## them can take over from a host who leaves.
func race_is_up() -> void:
	in_front = true
	link.tell(about_me())
	link.is_strict = true
	if not watching:
		_keep_ticket(true)


func _go_to_race(only_watch: bool) -> void:
	racing = true
	watching = only_watch
	if only_watch:
		is_returning = false
	early.clear()
	TrackLayout.from_editor = false
	TrackLayout.current_path = file_of(race.track, race.print)
	Racers.wanted = true
	get_tree().paused = false
	Loader.to_race()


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
	return {"track": str(what.get("track", "")), "hazards": bool(what.get("hazards", true)), "print": _clean_print(what.get("print")), "difficulty": level if Racers.LEVELS.has(level) else "medium", "grid": grid.slice(0, Racers.PLACES), "song": str(what.get("song", "")), "wild": bool(what.get("wild", false)), "luck": int(str(what.get("luck", 0)))}


func _on_said(from: int, what: Dictionary) -> void:
	if what.get("music") is Dictionary:
		if from == music_from() and not is_host():
			Music.follow(str(what.music.get("list", "")), str(what.music.get("file", "")), float(what.music.get("at", 0.0)) + delay())
		return
	if what.has("want"):
		if str(what.want) == settings.print and _to_send == "":
			_to_send = settings.print
			_send_in = GATHER
		return
	if what.get("track") is String:
		_take_track(what)
		return
	if what.get("want_logo") is String:
		_on_logo_wanted(what.want_logo)
		return
	if what.get("logo") is String:
		_take_logo(from, what)
		return
	if racing and heard.get_connections().is_empty():
		early.append([from, what, Time.get_ticks_msec()])
	else:
		heard.emit(from, what)


func _on_ended() -> void:
	race = {}
	_out_of_race()
	watching = false
	in_front = false
	link.tell(about_me())
	if racing:
		racing = false
		race_over.emit()
	changed.emit()


## Out of the race and back to the lobby. When the host does that, everybody does.
func back_to_lobby() -> void:
	if is_getting_back():
		# There is no lobby to go to while the server can't be reached.
		_out_of_race()
		_forget()
		news = REASONS.lost
		return
	if is_host():
		link.end()
		race = {}
	racing = false
	in_front = false
	_out_of_race()
	if link:
		link.tell(about_me())


func _out_of_race() -> void:
	away.clear()
	is_returning = false
	if link:
		link.is_strict = false
	if _ticket:
		_keep_ticket(false)


## Ends the race for everybody, for whoever isn't in it.
func end_race() -> void:
	link.end()
	# The server only tells the others.
	_on_ended()


func hurry() -> void:
	link.hurry()


func tell_lap(number_of_it: int, seconds: float) -> void:
	if link:
		link.tell_lap(number_of_it, seconds)


func chat(text: String) -> void:
	if link:
		link.chat(text)


func say(what: Dictionary, to := 0) -> void:
	if link:
		link.say(what, to)


func send(data: PackedByteArray) -> void:
	if link:
		link.send(data)


## Seconds to the server.
func delay() -> float:
	return link.delay if link else 0.0


# --- Lap times and ghosts from Time Trial ---

## Puts a best lap on one of the game's own tracks with what goes to the server from the
## main menu. `shape` tells apart the versions of a track.
func send_time(track: String, shape: String, time: float) -> void:
	_keep("times", _kept("times", {}).merged({track: [shape, time]}, true))


## The same for a ghost. `path` is its file.
func send_ghost(track: String, path: String) -> void:
	if FileAccess.file_exists(path_of(track)):
		_keep("ghosts", _kept("ghosts", []) + [path])


## How many ghosts and lap times wait to be sent.
func to_upload() -> Dictionary:
	return {"ghosts": _waiting_ghosts().size(), "times": _kept("times", {}).size()} if address() else {"ghosts": 0, "times": 0}


## Without those that made room for faster ones.
func _waiting_ghosts() -> Array:
	return _kept("ghosts", []).filter(func(path: String) -> bool: return FileAccess.file_exists(path))


## Sends everything that waits, and says so with `uploaded`. What doesn't get there waits
## for the next time.
func upload() -> void:
	if uploading:
		return
	uploading = true
	_upload_gone = 0
	_upload_size = _waiting_ghosts().reduce(func(sum: int, path: String) -> int: return sum + _size_of(path), 0)
	_upload_next()


func stop_upload() -> void:
	if _post:
		_post.close()
	_post = null
	uploading = false


## How far it is, from 0 to 1.
func upload_share() -> float:
	return clampf((_upload_gone - (_post.unsent() if _post else 0)) / maxf(_upload_size, 1.0), 0.0, 1.0)


func _upload_over(worked: bool) -> void:
	stop_upload()
	uploaded.emit(worked)


## The lap times go first, all at once, and then the ghosts, each with a connection of
## its own.
func _upload_next() -> void:
	var times: Dictionary = _kept("times", {})
	var ghosts := _waiting_ghosts()
	if times.is_empty() and ghosts.is_empty():
		_keep("ghosts", [])
		_upload_over(true)
		return
	var server := address()
	_post = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	if times:
		if not _kept("id", ""):
			_keep("id", Crypto.new().generate_random_bytes(12).hex_encode())
		_post.closed.connect(func(_why: String) -> void: _upload_over(false))
		_post.posted.connect(func() -> void:
			var left: Dictionary = _kept("times", {})
			for track: String in times:
				if left.get(track) == times[track]:
					left.erase(track)
			_keep("times", left)
			_upload_next())
		_post.post(_kept("id", ""), my_name(), times.keys().map(func(track: String) -> Dictionary: return {"track": track, "shape": times[track][0], "time": times[track][1]}))
		return
	var path: String = ghosts[0]
	var done := func() -> void:
		_keep("ghosts", _kept("ghosts", []).filter(func(other: String) -> bool: return other != path))
		_upload_next()
	_post.posted.connect(done)
	_post.closed.connect(func(why: String) -> void:
		# The server can't use this one, so it mustn't hold up the others.
		if why == "nonsense":
			done.call()
		else:
			_upload_over(false))
	_upload_gone += _size_of(path)
	_post.post_ghost(my_name(), FileAccess.get_file_as_bytes(path))


static func _size_of(path: String) -> int:
	return FileAccess.get_size(path)
