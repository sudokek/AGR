class_name NetRelay
extends NetLink
## Through the server in server/agr_server.py, which also says what is sent how.

const PROTOCOL := 2
## Seconds to get through to the server.
const PATIENCE := 8.0
const PING_EVERY := 0.5
const WORD_EVERY := 4.0
const LONGEST := 1090
## Seconds without any answer after which a strict connection is lost.
const QUIET := 4.0
const PING := 0
const SHIPS := 1

var _host := ""
var _port := 0
var _lines := StreamPeerTCP.new()
var _ships := PacketPeerUDP.new()
var _lookup := -1
var _first := {}
## What goes after that, as fast as the line takes it.
var _load := PackedByteArray()
## Bytes of a file that comes next, instead of a line.
var _awaited := 0
var _token := PackedByteArray()
var _unread := PackedByteArray()
var _state := "off"
var _clock := 0.0
var _ping_in := 0.0
var _word_in := WORD_EVERY
var _quiet := 0.0
## The there-and-back times of the last ten seconds, in seconds.
var _trips: Array[float] = []


func _init(server: String, port: int) -> void:
	_host = server
	_port = port


func play(game: String, about: Dictionary, settings: Dictionary, files := "", back := "") -> void:
	_open({"do": "play", "game": game, "about": about, "settings": settings, "files": files, "back": back})


func ticket() -> String:
	return _token.hex_encode()


func tell(about: Dictionary) -> void:
	_write({"do": "about", "about": about})


func set_settings(settings: Dictionary) -> void:
	_write({"do": "settings", "settings": settings})


func start(race: Dictionary) -> void:
	_write({"do": "start", "race": race})


func end() -> void:
	_write({"do": "over"})


func hurry() -> void:
	_write({"do": "hurry"})


func claim() -> void:
	_write({"do": "claim"})


## What is sent only works for this one visit, so nobody can use it again.
func prove(key: PackedByteArray) -> void:
	var words := ("agr host " + _token.hex_encode()).to_utf8_buffer()
	_write({"do": "prove", "with": Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key, words).hex_encode()})


func chat(text: String) -> void:
	_write({"do": "chat", "text": text})


func tell_lap(number: int, seconds: float) -> void:
	_write({"do": "lap", "number": number, "time": seconds})


func post(who: String, name: String, laps: Array) -> void:
	_open({"do": "lap times", "who": who, "name": name, "laps": laps})


func post_ghost(name: String, file: PackedByteArray) -> void:
	_load = file
	_open({"do": "ghost", "name": name, "size": file.size()})


func share_ghost(name: String, file: PackedByteArray) -> void:
	_load = file
	_open({"do": "share", "name": name, "size": file.size()})


func fetch_ghost(code: String) -> void:
	_open({"do": "fetch", "code": code})


func share_logo(name: String, file: PackedByteArray) -> void:
	_load = file
	_open({"do": "share logo", "name": name, "size": file.size()})


func fetch_logo(code: String) -> void:
	_open({"do": "fetch logo", "code": code})


func ask_top(kind: String, track: String, shape: String) -> void:
	_open({"do": "top", "kind": kind, "map": track, "shape": shape})


## One of those.
func fetch_top(file: String) -> void:
	_open({"do": "fetch", "file": file})


func post_crash(name: String, at: String, file: PackedByteArray) -> void:
	_load = file
	_open({"do": "crash", "name": name, "at": at, "size": file.size()})


func unsent() -> int:
	return _load.size()


func say(what: Dictionary, to := 0) -> void:
	var message := {"do": "say", "what": what}
	if to:
		message.to = to
	_write(message)


func send(data: PackedByteArray) -> void:
	if _state == "in" and data.size() <= LONGEST:
		_ships.put_packet(_token + PackedByteArray([SHIPS]) + data)


## Leaves. Without a word the server would take the connection for lost.
func close() -> void:
	if _state == "in":
		_write({"do": "bye"})
	_hang_up()


func _hang_up() -> void:
	_state = "off"
	_lines.disconnect_from_host()
	_ships.close()


func _open(first: Dictionary) -> void:
	_first = first.merged({"protocol": PROTOCOL})
	_clock = 0.0
	if _host.is_valid_ip_address():
		_reach(_host)
	else:
		# Looking up a name can take a while, so the game goes on meanwhile.
		_lookup = IP.resolve_hostname_queue_item(_host, IP.TYPE_IPV4)
		_state = "looking up"


func _reach(address: String) -> void:
	_state = "reaching"
	if address == "" or _lines.connect_to_host(address, _port) != OK or _ships.connect_to_host(address, _port) != OK:
		_fail("no server")


func _fail(why: String) -> void:
	_hang_up()
	closed.emit(why)


func _write(message: Dictionary) -> void:
	if _state in ["reaching", "asking", "in"]:
		_lines.put_data((JSON.stringify(message) + "\n").to_utf8_buffer())


func poll(delta: float) -> void:
	if _state == "off":
		return
	_clock += delta
	if _state == "looking up":
		var found := IP.get_resolve_item_status(_lookup)
		if found == IP.RESOLVER_STATUS_DONE:
			var address := IP.get_resolve_item_address(_lookup)
			IP.erase_resolve_item(_lookup)
			_reach(address)
		elif found == IP.RESOLVER_STATUS_ERROR or _clock > PATIENCE:
			IP.erase_resolve_item(_lookup)
			_fail("no server")
		return
	_lines.poll()
	var status := _lines.get_status()
	if _state == "reaching":
		if status == StreamPeerTCP.STATUS_CONNECTED:
			_lines.set_no_delay(true)
			_state = "asking"
			_write(_first)
		elif status != StreamPeerTCP.STATUS_CONNECTING or _clock > PATIENCE:
			_fail("no server")
		return
	if _state == "asking" and _load:
		var sent: Array = _lines.put_partial_data(_load)
		if sent[0] == OK and sent[1] > 0:
			_load = _load.slice(sent[1])
			_clock = 0.0
	_read_lines()
	if _state == "off":
		return
	if status != StreamPeerTCP.STATUS_CONNECTED:
		_fail("lost")
		return
	if _state != "in":
		if _clock > PATIENCE:
			_fail("no server")
		return
	_word_in -= delta
	if _word_in <= 0.0:
		_word_in = WORD_EVERY
		_write({"do": "still here"})
	_ping_in -= delta
	if _ping_in <= 0.0:
		_ping_in = PING_EVERY
		var now := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
		now.encode_u64(0, Time.get_ticks_usec())
		_ships.put_packet(_token + PackedByteArray([PING]) + now)
		if _trips.is_empty() and _clock > PATIENCE:
			_fail("blocked")
			return
	# A frame that took long, as when a race is made, says nothing about the connection.
	_quiet += minf(delta, 0.1)
	while _state == "in" and _ships.get_available_packet_count() > 0:
		_quiet = 0.0
		_take(_ships.get_packet())
	if _state == "in" and is_strict and _quiet > QUIET:
		_fail("lost")


func _read_lines() -> void:
	var waiting := _lines.get_available_bytes()
	if waiting > 0:
		_unread.append_array(_lines.get_data(waiting)[1])
		if _awaited:
			_clock = 0.0
	while _state != "off":
		if _awaited:
			if _unread.size() >= _awaited:
				close()
				fetched.emit(_unread.slice(0, _awaited))
			return
		var end := _unread.find(10)
		if end < 0:
			return
		var message: Variant = JSON.parse_string(_unread.slice(0, end).get_string_from_utf8())
		_unread = _unread.slice(end + 1)
		if message is Dictionary:
			_hear(message)


static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _hear(message: Dictionary) -> void:
	var id := int(message.get("id", 0))
	match message.get("is"):
		"in":
			_state = "in"
			_clock = 0.0
			_ping_in = 0.0
			_quiet = 0.0
			_token = str(message.token).hex_decode()
			is_back = message.get("back") == true
			for other: String in _dict(message.get("away")):
				away[int(other)] = _dict(message.away[other])
			var players := {}
			for other: String in message.players:
				players[int(other)] = _dict(message.players[other])
			opened.emit(int(message.you), int(message.server), int(message.host), _dict(message.settings), players, _dict(message.get("race")))
		"refused":
			Updater.on_server = str(message.get("version", ""))
			_fail(str(message.why))
		"host":
			host_changed.emit(id)
		"joined":
			joined.emit(id, _dict(message.about))
		"left":
			left.emit(id, message.get("dropped") == true)
		"about":
			told.emit(id, _dict(message.about))
		"settings":
			settings_changed.emit(_dict(message.settings))
		"start":
			started.emit(_dict(message.race))
		"over":
			ended.emit()
		"said":
			said.emit(int(message.from), _dict(message.what))
		"chat":
			chatted.emit(int(message.get("from", 0)), str(message.get("text", "")))
		"note":
			noted.emit(str(message.get("text", "")))
		"rights":
			trusted.emit()
		"hurry":
			hurried.emit()
		"thanks":
			close()
			if message.has("code"):
				shared.emit(str(message.code))
			else:
				posted.emit()
		"top":
			close()
			var runs: Variant = message.get("runs")
			topped.emit(runs.filter(func(run: Variant) -> bool: return run is Dictionary) if runs is Array else [])
		"ghost", "logo":
			_awaited = int(message.get("size", 0))
			if _awaited not in range(1, Ghost.LONGEST):
				_fail("nonsense")


func _take(data: PackedByteArray) -> void:
	if data.is_empty():
		return
	if data[0] == PING:
		if data.size() < 9:
			return
		_trips.append((Time.get_ticks_usec() - data.decode_u64(1)) / 1e6)
		if _trips.size() > 20:
			_trips.pop_front()
		# The quickest one, as OnlineRacers goes by the quickest reports too.
		delay = _trips.min() / 2.0
	elif data[0] == SHIPS:
		var at := 1
		while at + 4 <= data.size():
			var end := at + 4 + data.decode_u16(at + 2)
			packet.emit(int(data[at]), data[at + 1] / 1000.0, data.slice(at + 4, end))
			at = end
