extends Node
## Fills a multiplayer room with pretend players, to try out a full race. Every one of
## them has a connection of its own to the server, a ship, a way of driving picked at
## random, and says where it is by itself, just like somebody else's computer would.
##
##     Fake players.bat, or: godot --headless --path . res://tools/fake_players.tscn -- CODE [how many]
##
## They get ready by themselves, race whenever the host starts, and stay until the room
## closes or this is stopped.

const MOST := 31
const NAMES := ["Ada", "Bram", "Cleo", "Dax", "Edda", "Finn", "Gia", "Hugo", "Ines", "Jax", "Kira", "Leon", "Mika", "Nora", "Otto", "Pia", "Quinn", "Remy", "Suki", "Theo", "Uma", "Vito", "Wren", "Xena", "Yuri", "Zoe", "Arlo", "Bea", "Cato", "Dora", "Enzo"]
## Seconds between two of them joining.
const APART := 0.1


## Only the first one listens to where the others are, for all of them. The rest get it
## sent as well, but let it go.
class Line extends NetRelay:
	var listens := false

	func _take(data: PackedByteArray) -> void:
		if listens or not data.is_empty() and data[0] == PING:
			super(data)


## The race as these players see it. It flies all their ships.
class Crew extends OnlineRacers:
	## By player.
	var lines := {}

	func _flies(entry: Dictionary) -> bool:
		return lines.has(entry.get("p"))

	## Somebody's way of driving out of the 32, but better or worse at it.
	func _pilot_for(ship: Ship) -> Pilot:
		ship.racer = str(randi())
		var driver: Dictionary = Pilot.file().ships.values().pick_random().duplicate(true)
		driver.habits = driver.get("habits", {}).merged({"skill": Pilot.traits_of(driver).skill + randf_range(-0.12, 0.08)}, true)
		return Pilot.new(ship, _line, self, driver)

	func line_up() -> void:
		super()
		player.pilot = _pilot_for(player)
		player.pilot.get_ready()

	func portrait_of(_ship: Ship) -> Texture2D:
		return null

	func _say_for(ship: Ship, what: Dictionary) -> void:
		lines[_entry(ship).p].say(what)

	## Each at a moment of its own.
	func _physics_process(delta: float) -> void:
		super(delta)
		for i in crew.size():
			var ship := crew[i]
			if not ship.remote and ship.alive and (_ticks + i) % EVERY == 0:
				var line: Line = lines[_entry(ship).p]
				line.send(_pack([i], line.delay))

	func _report() -> void:
		pass


var _code := ""
var _lines: Array[Line] = []
var _abouts: Array[Dictionary] = []
## By line: the number it has in the room, 0 while it is on its way in, and -1 once it
## is out.
var _numbers: Array[int] = []
var _crew: Crew
var _ship: Ship
var _countdown := 0.0


func _ready() -> void:
	var said := OS.get_cmdline_user_args()
	var server: Variant = JSON.parse_string(FileAccess.get_file_as_string(Net.SERVER))
	if said.is_empty() or said[0].length() != 4 or not server is Dictionary:
		_stop("Say the room's code of 4 letters. data/server.json has to say where the server is.")
		return
	_code = said[0].to_upper()
	Engine.max_fps = 120
	var count := clampi(int(said[1]) if said.size() > 1 else MOST, 1, MOST)
	var ships: Array = Fleet.all().keys()
	ships.shuffle()
	print("%d players are joining room %s..." % [count, _code])
	for i in count:
		var line := Line.new(str(server.host), int(server.port))
		line.listens = i == 0
		_lines.append(line)
		_numbers.append(0)
		_abouts.append({"name": NAMES[i], "look": {"ship": ships[i]}, "ready": true, "has": ""})
		line.opened.connect(_on_opened.bind(i))
		line.closed.connect(_on_closed.bind(i))
		line.settings_changed.connect(_on_settings.bind(i))
	var first := _lines[0]
	first.joined.connect(Net._on_told)
	first.told.connect(Net._on_told)
	first.left.connect(Net._on_left)
	first.said.connect(Net._on_said)
	first.started.connect(_on_started)
	first.ended.connect(_on_ended)
	first.packet.connect(func(from: int, waited: float, data: PackedByteArray) -> void:
		if not from in _numbers:
			Net.packet.emit(from, waited, data))
	for i in count:
		if is_inside_tree() and _lines.size() > i:
			_lines[i].join(_code, Net.fingerprint(), _abouts[i])
			await get_tree().create_timer(APART).timeout


func _stop(why: String) -> void:
	print(why)
	get_tree().quit()


func _process(delta: float) -> void:
	for line in _lines:
		# Net takes care of the first one during a race.
		if line != Net.link:
			line.poll(delta)


func _physics_process(delta: float) -> void:
	if _countdown > 0.0:
		_countdown -= delta
		if _countdown <= 0.0:
			_crew.go()
			print("GO!")


func _on_opened(number: int, room: String, picked: Dictionary, others: Dictionary, race: Dictionary, i: int) -> void:
	_numbers[i] = number
	if i == 0 and not race.is_empty():
		print("They are in a race, so these players wait for the next one.")
	if i == 0:
		Net.link = null
		Net.me = number
		Net.code = room
		for id: int in others:
			Net._meet(id, others[id])
	_on_settings(picked, i)
	_say_if_in()


func _on_closed(why: String, i: int) -> void:
	if i == 0:
		_stop(Net.REASONS.get(why, why))
	else:
		print("%s is out: %s" % [NAMES[i], Net.REASONS.get(why, why)])
		var waited_for := _numbers[i] == 0
		_numbers[i] = -1
		if waited_for:
			_say_if_in()


func _say_if_in() -> void:
	if not 0 in _numbers:
		print("%d players are in and ready. Start the race whenever you like." % _numbers.filter(func(number: int) -> bool: return number > 0).size())


func _on_settings(picked: Dictionary, i: int) -> void:
	_abouts[i].has = Net.print_of(str(picked.get("track", "")))
	_lines[i].tell(_abouts[i])


func _on_started(what: Dictionary) -> void:
	_clear()
	Net.race = Net.read_race(what)
	Net.racing = true
	Net.early.clear()
	var road := TrackLayout.load_file(Net.path_of(Net.race.track))
	print("Race on %s" % Net.name_of_track(Net.race.track))
	Net.link = _lines[0]
	_crew = Crew.new()
	_crew.weather = road.weather
	for i in _lines.size():
		if _numbers[i] > 0:
			_crew.lines[_numbers[i]] = _lines[i]
	_ship = Ship.new()
	_ship.layout = road
	_ship.look = _abouts[0].look
	add_child(_ship)
	add_child(_crew)
	_crew.set_up(_ship, road, Callable())
	_crew.starts_in.connect(func(seconds: float) -> void: _countdown = seconds)
	_crew.over.connect(_on_over)
	_crew.line_up()
	for i in range(1, _lines.size()):
		_lines[i].say({"e": "here"}, Net.HOST)


func _on_over(ship: Ship) -> void:
	if not ship.remote:
		print("  %s: %s" % [Net.players[_crew._entry(ship).p].name, Hud.format_time(_crew.times[ship]) if _crew.times.has(ship) else "wrecked"])


func _on_ended() -> void:
	_clear()
	print("Back in the room, and ready again.")
	for i in _lines.size():
		_lines[i].tell(_abouts[i])


func _clear() -> void:
	_countdown = 0.0
	Net.racing = false
	Net.race = {}
	Net.link = null
	for old: Node in [_crew, _ship]:
		if old:
			old.queue_free()
	_crew = null
	_ship = null
