class_name WarmUp
extends SubViewport
## Draws a little of everything a race can show, in a tiny picture nobody sees.
## A graphics card stalls the first time it draws a new kind of thing, and this
## way that happens behind the loading screen instead of in a race. What it drew stays here
## for as long as the game runs, as the preparations go when the last user does.

const MENU := "res://scenes/menu.tscn"
const SHIP_AT := 40.0
## Frames each map and each effect is drawn for.
const FRAMES := 4
## Seconds without anything new to prepare before it draws. That splits the wait on
## the very first launch into a few short ones.
const QUIET := 0.35
const LONGEST_WAIT := 6.0
## The same while a menu shows, once drawing has made the picture stop for this long (s). That
## is on a graphics card that sees the game, or this version of it, for the first time: it
## needs seconds for what it has been told to prepare, and doesn't say when it is done.
const NEW_QUIET := 3.0
const STOPS := 0.25
## Frames after which a map that brought nothing new to prepare is drawn right away.
const NOTHING_NEW := 6
const PREPARED: Array[RenderingServer.RenderingInfo] = [
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]

var _ship: Ship
var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _world := WorldEnvironment.new()
var _weather: Weather
var _wreck: ShipWreck
var _map: Track
var _map_path := ""
var _done := {}
var _halls: Array[PlaceHall] = []
## The garages in the order they are drawn, the arcade's behind the loading screen, and those
## that are done.
const PLACES: Array[String] = ["bay", "corner", "middle", "transport", "flagship"]
const SHED := "shed"
## The two halls, the garages and the shed.
const PLACES_ALL := 8
var _places: Array[String] = []
var _running := false
## Whether the graphics card still has to be given time, see NEW_QUIET.
var _is_new := false


func _init() -> void:
	size = Vector2i(320, 180)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	audio_listener_enable_3d = false


## Works through the maps as they get finished, while a menu shows.
func resume() -> void:
	if _running:
		return
	_running = true
	while _running and is_inside_tree():
		# Not while maps are being built: the two get in each other's way on the graphics card.
		# Behind the loading screen nobody sees that, and what is drawn there while the first map
		# is built costs no time and is out of the menu's way.
		if Loader.building() and not (Loader.at_start() and Loader.halls_made()):
			await get_tree().create_timer(0.05).timeout
			continue
		var lead := Loader.leads()
		if lead:
			if Loader.map_ready(lead):
				await _show(lead)
			if has_drawn(lead) or Loader.has_failed(lead):
				Loader.lead_drawn()
			else:
				Loader.more()
				await get_tree().process_frame
			continue
		if Loader.holds():
			await get_tree().create_timer(0.05).timeout
			continue
		# A race waits for this one.
		var wanted := Loader.wanted()
		if wanted:
			if Loader.map_ready(wanted) and not has_drawn(wanted):
				await _show(wanted)
			else:
				Loader.more()
				await get_tree().process_frame
			continue
		if not Loader.halls_made():
			Loader.more()
			await get_tree().create_timer(0.05).timeout
			continue
		if _halls.size() < 2:
			await _show_hall()
			continue
		if _places.is_empty():
			await _show_place("bay")
			continue
		if wants_place():
			await _show_place(_next_place())
			continue
		var next := ""
		for path in Loader.ready_maps():
			if not _done.has(path):
				next = path
				break
		if next:
			await _show(next)
		else:
			# A moment without any work, for the menu.
			Loader.more()
			await get_tree().create_timer(0.1).timeout


func has_drawn(path: String) -> bool:
	return _done.has(path)


## Whether the halls and the arcade's garage are drawn.
func has_places() -> bool:
	return _halls.size() >= 2 and not _places.is_empty()


## Whether a garage comes next, and not a map. The career's only while the game starts or the player
## is on the main menu.
func wants_place() -> bool:
	if not has_places():
		return true
	var scene := get_tree().current_scene
	return _next_place() != "" and (Loader.at_start() or scene != null and scene.scene_file_path == MENU)


## How many of the halls, the garages and the shed are still to be drawn.
func places_left() -> int:
	return PLACES_ALL - _halls.size() - _places.size()


## How far it is with what the menu waits for, 0 to 1.
func share() -> float:
	return (_halls.size() + mini(_places.size(), 1) + mini(_done.size(), 1)) / 4.0


## How many maps it is done with.
func drawn() -> int:
	return _done.size()


## Stops at once and hands back the map it is on.
func pause() -> void:
	_running = false
	_clear()


## Draws the next of the halls the menus stand in, which stays here, asleep.
func _show_hall() -> void:
	if not await _begin():
		return
	var before := _prepared()
	var hall := PlaceHall.make([PlaceHall.BAY, PlaceHall.ARRIVAL][_halls.size()])
	_halls.append(hall)
	add_child(hall)
	_sun.hide()
	_world.environment = hall.air
	var view := PlaceHall.overview(PlaceHall.pad_count())
	_camera.look_at_from_position(view[0] if hall.how.has("fan") else Vector3(-3.0, 6.8, 17.5), view[1])
	if await _settle(before):
		await _draw(FRAMES)
	hall.hide()
	_sun.show()


## Where the player's career is comes first after the arcade's: the shed, or their garage.
func _next_place() -> String:
	var first: String = Career.garage_look() if Career.open() and Career.now.built else SHED
	if first not in _places:
		return first
	for kind in PLACES:
		if kind not in _places:
			return kind
	return ""


func _show_shed() -> void:
	var before := _prepared()
	await _a_moment()
	var place := CareerShedPlace.new()
	place.slowly = true
	add_child(place)
	while not place.built:
		await get_tree().process_frame
	var ship := CareerShedShip.new()
	add_child(ship)
	if not _running:
		place.queue_free()
		ship.queue_free()
		return
	_camera.look_at_from_position(Vector3(4.2, 3.0, 7.6), Vector3(0.0, 1.4, -1.0))
	_sun.hide()
	var is_done := await _settle(before) and await _draw(FRAMES)
	place.queue_free()
	ship.queue_free()
	_sun.show()
	_camera.make_current()
	if is_done:
		_places.append(SHED)


func _show_place(kind: String) -> void:
	if not await _begin():
		return
	if kind == SHED:
		await _show_shed()
		return
	var before := _prepared()
	var how := {"world": Garage.WORLD, "teams": Garage.TEAMS, "room": true} if kind == "bay" else {"world": Garage.WORLD, "teams": Garage.TEAMS}
	var menu := kind != "bay"
	if menu:
		await _a_moment()
	var place := GaragePlace.make(kind, GarageShips.choice_of(GarageShips.last_used()), how)
	place.slowly = menu
	if menu:
		await get_tree().process_frame
	add_child(place)
	while not place.built:
		await get_tree().process_frame
	if not _running:
		place.queue_free()
		_camera.make_current()
		return
	if kind == "bay":
		place.add_child(GarageArcadeRack.new())
	place.look._travel({"eye": Vector3(5.6, 3.6, 13.4), "aim": Vector3(1.1, 2.3, 0), "fov": 60.0}, true)
	_sun.hide()
	var is_done := await _settle(before) and await _draw(FRAMES)
	place.queue_free()
	_sun.show()
	_camera.make_current()
	if is_done:
		_places.append(kind)


## A few frames for the menu, so that putting one thing away and building the next are never
## in the same one.
func _a_moment() -> void:
	for i in 3:
		await get_tree().process_frame


## Gets it ready to draw. False if it was told to stop meanwhile.
func _begin() -> bool:
	_match_window()
	if _ship == null:
		_set_up()
		# With nothing to see yet, this only settles how the picture is put together.
		return await _draw(FRAMES)
	return true


func _show(path: String) -> void:
	if not await _begin():
		return
	var before := _prepared()
	_map_path = path
	_map = Loader.lend(path)
	add_child(_map)
	var layout := _map.layout
	_ship.layout = layout
	_ship.reset(SHIP_AT)
	_camera.look_at_from_position(layout.point(SHIP_AT - 12.0, 0.0, 5.0), layout.point(SHIP_AT + 12.0, 0.0, 1.0))
	_world.environment = Settings.world
	_weather = Weather.new()
	_weather.silent = true
	add_child(_weather)
	_weather.start(Weather.plan_of(layout), _world, _sun, _camera, _ship, _map.outside, layout.look())
	if not await _settle(before):
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not await _draw(FRAMES):
		return
	if _wreck == null:
		_wreck = ShipWreck.new()
		add_child(_wreck)
		_wreck.explode(_ship.body(), _ship.parts, layout, SHIP_AT, Vector3.ZERO, "chain")
		# As one in the way of the near view.
		_ship.see_through(0.5)
		if not await _draw(FRAMES * 10):
			return
		_ship.see_through(0.0)
		_wreck.process_mode = Node.PROCESS_MODE_DISABLED
		_wreck.hide()
	for id: String in _weather.plan.values():
		if id != _weather.now:
			before = _prepared()
			_weather.turn_to(id, 0.0)
			if not await _settle(before) or not await _draw(FRAMES):
				return
		if Weather.KINDS[id].has("lightning"):
			_weather.strike()
			if not await _draw(FRAMES):
				return
	_done[path] = true
	# The weather stays, but not its own copy of the sky, which is large and never seen again.
	_world.environment = Settings.world
	_weather._sky.sky = null
	_clear()


## Waits, without drawing, for the preparations that adding something has started.
## `before` is how many there had been until then. False if it was told to stop meanwhile.
func _settle(before: int) -> bool:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var known := -1
	var frames := 0
	var since := Time.get_ticks_msec()
	var began := since
	var scene := get_tree().current_scene
	var quiet := NEW_QUIET if _is_new and scene and scene.scene_file_path != Loader.LOADING and not Opening.dark else QUIET
	while Time.get_ticks_msec() - since < quiet * 1000.0 and Time.get_ticks_msec() - began < LONGEST_WAIT * 1000.0:
		await get_tree().process_frame
		if not _running:
			return false
		var now := _prepared()
		if now != known:
			known = now
			since = Time.get_ticks_msec()
		frames += 1
		if frames >= NOTHING_NEW and now == before:
			return true
	return true


## How many things the graphics card has been told to prepare so far.
func _prepared() -> int:
	var all := 0
	for kind in PREPARED:
		all += RenderingServer.get_rendering_info(kind)
	return all


## Draws some frames, and only those: anything that comes in while it goes on drawing would
## stop the picture until the graphics card is ready for it. False if it was told to stop
## meanwhile.
func _draw(frames: int) -> bool:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var longest := 0
	for i in frames:
		var since := Time.get_ticks_msec()
		await get_tree().process_frame
		longest = maxi(longest, Time.get_ticks_msec() - since)
		if not _running:
			return false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_is_new = longest > STOPS * 1000.0
	return true


func _clear() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _map == null:
		return
	# The weather stays, asleep, for the kinds of thing only it uses.
	_weather.hide()
	_weather.set_process(false)
	Loader.give_back(_map_path, _map)
	_map = null


func _set_up() -> void:
	add_child(_world)
	_sun.rotation_degrees = Vector3(-38, 140, 0)
	_sun.shadow_enabled = Settings.of("shadows") > 0
	_sun.directional_shadow_max_distance = Settings.of("shadow_far")
	add_child(_sun)
	_camera.far = 5000.0
	add_child(_camera)
	_camera.make_current()
	_ship = Ship.new()
	_ship.controls_enabled = false
	add_child(_ship)
	_ship.set_physics_process(false)
	_ship.show_fire()
	var wake := Wakes.make()
	(wake.material_override as ShaderMaterial).set_shader_parameter("strength", 1.0)
	add_child(wake)


## What is prepared depends on how the picture is put together, so this one has to
## be put together like the real one.
func _match_window() -> void:
	var window := get_window()
	msaa_3d = window.msaa_3d
	screen_space_aa = window.screen_space_aa
	scaling_3d_mode = window.scaling_3d_mode
	scaling_3d_scale = window.scaling_3d_scale
	use_hdr_2d = window.use_hdr_2d
	use_debanding = window.use_debanding
	positional_shadow_atlas_size = window.positional_shadow_atlas_size
