class_name WarmUp
extends SubViewport
## Draws a little of everything a race can show, in a tiny picture nobody sees.
## A graphics card stalls the first time it draws a new kind of thing, and this
## way that happens behind the loading screen instead of in a race. What it drew stays here
## for as long as the game runs, as the preparations go when the last user does.

const DISPLAY: Array[Shader] = [preload("res://shaders/dust_veil.gdshader"), preload("res://shaders/speed_lines.gdshader"), preload("res://shaders/danger_edges.gdshader"), preload("res://shaders/energy_bar.gdshader")]
const MENU := "res://scenes/menu.tscn"
const SHIP_AT := 40.0
## Frames each map and each effect is drawn for.
const FRAMES := 4
## Seconds it waits at most until everything is prepared, see _settle().
const LONGEST_WAIT := 20.0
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
const HALLS: Array[String] = ["hall bay", "hall arrival"]
var _places: Array[String] = []
var _running := false
## Whether it should be at it, and whether a round still is. One that was told to stop needs a moment
## to end, and until then the next one waits, so that there are never two.
var _wanted := false
var _at_it := false
## The threads that have answered since the last preparation began, see _wait_for_threads(), and
## which question it is. They share these, under the lock.
var _lock := Mutex.new()
var _answered := {}
var _question := 0


func _exit_tree() -> void:
	# A map that is still being dressed isn't in the scene, so nobody else lets go of it.
	if _map and not _map.get_parent():
		_running = false
		_weather.leave_off()
		_weather.free()
		_map.free()
		_map = null


func _init() -> void:
	size = Vector2i(320, 180)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	audio_listener_enable_3d = false


## Works through the maps as they get finished, while a menu shows.
func resume() -> void:
	_wanted = true
	if _at_it:
		return
	_at_it = true
	while _wanted and is_inside_tree():
		_running = true
		await _go_on()
	_at_it = false


func _go_on() -> void:
	while _running and is_inside_tree():
		if Loader.translates():
			await get_tree().process_frame
			continue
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


## The two halls, the garages and the shed.
static func all_places() -> Array[String]:
	return HALLS + PLACES + ([SHED] as Array[String])


func has_place(place: String) -> bool:
	return place in _places or HALLS.find(place) in range(_halls.size())


## How far it is with what the menu waits for, 0 to 1.
func share() -> float:
	return (_halls.size() + mini(_places.size(), 1) + mini(_done.size(), 1)) / 4.0


## How many maps it is done with.
func drawn() -> int:
	return _done.size()


## Stops at once and hands back the map it is on.
func pause() -> void:
	_wanted = false
	_running = false
	_clear()


## Draws the next of the halls the menus stand in, which stays here, asleep.
func _show_hall() -> void:
	if not await _begin():
		return
	await _a_moment()
	var hall := PlaceHall.make([PlaceHall.BAY, PlaceHall.ARRIVAL][_halls.size()])
	hall.slowly = true
	_halls.append(hall)
	add_child(hall)
	while not hall.built:
		await get_tree().process_frame
	_sun.hide()
	_world.environment = hall.air
	var view := PlaceHall.overview(PlaceHall.pad_count())
	_camera.look_at_from_position(view[0] if hall.how.has("fan") else Vector3(-3.0, 6.8, 17.5), view[1])
	if await _settle() and await _draw(FRAMES):
		_note(HALLS[_halls.size() - 1], [hall])
	hall.hide()
	_sun.show()


## Where the player's career is comes first after the arcade's: the shed, or their garage.
func _next_place() -> String:
	var first: String = Career.garage_look() if Career.open() and Career.now.built else SHED
	if first not in _places:
		return first
	# The shed too, as the next career starts there.
	for kind in PLACES + ([SHED] as Array[String]):
		if kind not in _places:
			return kind
	return ""


func _show_shed() -> void:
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
	var is_done := await _settle() and await _draw(FRAMES)
	if is_done:
		_note(SHED, [place, ship])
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
	var how := {"world": Garage.WORLD, "teams": Garage.TEAMS, "room": true} if kind == "bay" else {"world": Garage.WORLD, "teams": Garage.TEAMS}
	var ship := GarageShips.choice_of(GarageShips.last_used())
	var task := WorkerThreadPool.add_task(GarageShip.ready_ship.bind(ship))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	await _a_moment()
	var place := GaragePlace.make(kind, ship, how)
	place.slowly = true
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
	var is_done := await _settle() and await _draw(FRAMES)
	if is_done:
		_note(kind, [place])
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
		if not await _set_up():
			return false
		return await _settle() and await _draw(FRAMES)
	return true


func _show(path: String) -> void:
	if not await _begin():
		return
	_map_path = path
	_map = Loader.lend(path)
	var layout := _map.layout
	_ship.layout = layout
	_ship.reset(SHIP_AT)
	_camera.look_at_from_position(layout.point(SHIP_AT - 12.0, 0.0, 5.0), layout.point(SHIP_AT + 12.0, 0.0, 1.0))
	_world.environment = Settings.world
	_weather = Weather.new()
	_weather.silent = true
	var mine := _weather
	mine.make_ahead(Weather.plan_of(layout), _map, _ship, layout.look())
	while is_instance_valid(mine) and mine.builds():
		await get_tree().process_frame
	if not _running or not await _wait_for_threads():
		return
	# One thing in each frame.
	add_child(_map)
	await get_tree().process_frame
	if not _running:
		return
	add_child(_weather)
	_weather.start(Weather.plan_of(layout), _world, _sun, _camera, _ship, _map.outside, layout.look())
	if not await _settle():
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not await _draw(FRAMES):
		return
	if _wreck == null:
		_wreck = ShipWreck.new()
		add_child(_wreck)
		await get_tree().process_frame
		if not _running:
			return
		_wreck.explode(_ship.body(), _ship.parts, layout, SHIP_AT, Vector3.ZERO, "chain")
		# As one in the way of the near view.
		await get_tree().process_frame
		_ship.see_through(0.5)
		for part: GeometryInstance3D in _ship.find_children("*", "GeometryInstance3D", true, false):
			ask_again(part)
		if not await _settle() or not await _draw(FRAMES * 10):
			return
		_ship.see_through(0.0)
		_wreck.process_mode = Node.PROCESS_MODE_DISABLED
		_wreck.hide()
		if not await _start_race():
			return
	for id: String in _weather.plan.values():
		if id != _weather.now:
			_weather.turn_to(id, 0.0)
			if not await _settle() or not await _draw(FRAMES):
				return
		if Weather.KINDS[id].has("lightning"):
			_weather.strike()
			if not await _draw(FRAMES):
				return
	_done[path] = true
	_note(Loader.world_of(path), [_map, _weather])
	# The weather stays, but not its own copy of the sky, which is large and never seen again.
	_world.environment = Settings.world
	_weather._sky.sky = null
	_clear()


## What is only there at the start of a race, which is seen as soon as its screen opens.
func _start_race() -> bool:
	var start := RaceStart.new()
	add_child(start)
	start.again([_ship] as Array[Ship], null)
	# It is hidden until the countdown, and nothing that is hidden is drawn.
	start.visible = true
	for part: GeometryInstance3D in start.find_children("*", "GeometryInstance3D", true, false):
		part.visible = true
		ask_again(part)
	start.count(1.0)
	if not await _settle() or not await _draw(FRAMES):
		return false
	start.go(0.5)
	var is_on := await _draw(FRAMES)
	start.go(RaceStart.GONE)
	start.process_mode = Node.PROCESS_MODE_DISABLED
	return is_on and await _hazards_and_display()


## What else is there for the first time in a race: what the hazards are painted with, and what lies
## over the picture, see Hud. Made as the race opens, it would hold up that picture.
func _hazards_and_display() -> bool:
	var road := MeshInstance3D.new()
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/road_shell.gdshader")
	for part in _map.get_children():
		if part is MeshInstance3D and part.mesh is ArrayMesh:
			road.mesh = part.mesh
			break
	road.material_override = shell
	var spot := MeshInstance3D.new()
	spot.mesh = HazardLooks.spot(0.05, 1, 0.55)
	var pieces: Array[GeometryInstance3D] = [road, spot, HazardLooks.steam(1, 1.0, 1.0, 1.0, {})]
	for piece in pieces:
		add_child(piece)
		piece.position = _ship.position
	var is_on := await _settle() and await _draw(FRAMES)
	for piece in pieces:
		piece.queue_free()
	for shader: Shader in DISPLAY:
		if not is_on:
			break
		var over := ColorRect.new()
		var paint := ShaderMaterial.new()
		paint.shader = shader
		over.material = paint
		over.size = size
		add_child(over)
		is_on = await _draw(FRAMES)
		over.queue_free()
	return is_on


## Writes down that this is drawn, and which shaders are in it.
func _note(piece: String, nodes: Array) -> void:
	var found := {}
	for node: Node in nodes:
		for part: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
			var paints: Array[Material] = [part.material_override, part.material_overlay]
			var mesh: Mesh = part.mesh if part is MeshInstance3D else part.multimesh.mesh if part is MultiMeshInstance3D and part.multimesh else null
			for i in mesh.get_surface_count() if mesh and not part.material_override else 0:
				paints.append(part.get_active_material(i) if part is MeshInstance3D else mesh.surface_get_material(i))
			for paint in paints:
				while paint:
					if paint is ShaderMaterial and paint.shader:
						found[paint.shader.resource_path.get_file().get_basename()] = true
					paint = paint.next_pass
	Loader.note(piece, found.keys())


## Waits, without drawing, until the graphics card has prepared what adding something has asked for.
## Drawing any earlier would stop the picture until then. Then it draws once with nothing to see,
## as the way a picture is put together can ask for more, and waits for that too. False if it was
## told to stop meanwhile.
func _settle() -> bool:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not await _wait_for_threads():
		return false
	var before := _prepared()
	var eye := get_camera_3d()
	var layers := eye.cull_mask
	eye.cull_mask = 0
	var is_on := await _draw(1)
	if is_instance_valid(eye):
		eye.cull_mask = layers
	return is_on and (_prepared() == before or await _wait_for_threads())


## What has become see-through since it came into the scene is another thing to draw, which the engine
## prepares only if it is told to look at it again. Without that it stops the picture when it is drawn.
static func ask_again(part: GeometryInstance3D) -> void:
	part.material_overlay = part.material_overlay


## The same for the picture the player sees, which shows nothing meanwhile.
func settle_view(eye: Camera3D) -> void:
	var layers := eye.cull_mask
	eye.cull_mask = 0
	# The second one is there when the first one is drawn.
	for i in 2:
		await get_tree().process_frame
	await _wait_for_threads(false)
	if is_instance_valid(eye):
		eye.cull_mask = layers


## Nothing says when the graphics card is done, but that work is done by the game's threads, which
## take it in the order it came. So once every one of them has answered a question that was asked
## after the last of it, none is left. Those that build maps are busy for longer and don't count.
func _wait_for_threads(stops := true, longest := LONGEST_WAIT) -> bool:
	var known := -1
	var group := -1
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < longest * 1000.0:
		var now := _prepared()
		_lock.lock()
		if now != known:
			known = now
			_question += 1
			_answered.clear()
		var missing := Loader.threads - _answered.size()
		for thread: int in Loader.busy_threads():
			if not _answered.has(thread):
				missing -= 1
		_lock.unlock()
		if group >= 0 and WorkerThreadPool.is_group_task_completed(group):
			WorkerThreadPool.wait_for_group_task_completion(group)
			group = -1
		if missing <= 0:
			break
		if group < 0:
			group = WorkerThreadPool.add_group_task(_answer.bind(_question), missing, missing, true)
		await get_tree().process_frame
		if stops and not _running:
			break
	if group >= 0:
		_let_go(group)
	return _running


## Whoever was told to stop leaves a question behind, which has its turn after all that was asked
## for before it. Waiting for that right here would stop the picture for more than a second.
func _let_go(group: int) -> void:
	while not WorkerThreadPool.is_group_task_completed(group):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(group)


## Stops, and waits until nothing is left of what it has asked for, while the pictures go on. What a
## race needs itself would have to wait for all that otherwise, and the picture with it.
func finish() -> void:
	pause()
	await get_tree().process_frame
	await _wait_for_threads(false, 3.0)


## Takes a moment, so that no thread answers for the others.
func _answer(_index: int, question: int) -> void:
	OS.delay_usec(200)
	_lock.lock()
	if question == _question:
		_answered[OS.get_thread_caller_id()] = true
	_lock.unlock()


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
	for i in frames:
		await get_tree().process_frame
		if not _running:
			return false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	return true


func _clear() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _map == null:
		return
	if not _weather.is_inside_tree():
		# It was still being built.
		_weather.leave_off()
		_weather.free()
		Loader.give_back(_map_path, _map)
		_map = null
		return
	# The weather stays, asleep, for the kinds of thing only it uses.
	_weather.hide()
	_weather.set_process(false)
	Loader.give_back(_map_path, _map)
	_map = null


func _set_up() -> bool:
	# It may have been told to stop halfway.
	for part: Node in [_world, _sun, _camera]:
		if part.get_parent() == null:
			add_child(part)
	_sun.rotation_degrees = Vector3(-38, 140, 0)
	_sun.shadow_enabled = Settings.of("shadows") > 0
	_sun.directional_shadow_max_distance = Settings.of("shadow_far")
	_camera.far = 5000.0
	_camera.make_current()
	# What the settings change in how a picture is put together is on in the first one, which shows
	# nothing. All that comes later is prepared for that from the start, and not in the moment it
	# is first drawn.
	var air := Settings.world.duplicate() as Environment
	air.ssr_enabled = Settings.of("reflections")
	air.ssao_enabled = Settings.of("occlusion")
	air.volumetric_fog_enabled = Settings.of("shafts")
	_world.environment = air
	if not await _light_rooms():
		return false
	_ship = Ship.new()
	_ship.controls_enabled = false
	add_child(_ship)
	_ship.set_physics_process(false)
	await get_tree().process_frame
	_ship.show_fire()
	await get_tree().process_frame
	var wake := Wakes.make()
	(wake.material_override as ShaderMaterial).set_shader_parameter("strength", 1.0)
	add_child(wake)
	return true


## The same for what only rooms have: a picture all round for what mirrors, and lamps that throw
## shadows. Whenever one of these is there for the first time, everything is prepared once more, and
## with more of that than there are threads the picture waits for it as soon as it shows any scene.
## So it has to be now, before the film.
func _light_rooms() -> bool:
	var mirror := ReflectionProbe.new()
	mirror.cull_mask = 0
	mirror.visible = Settings.of("reflections")
	var extras: Array[Node3D] = [mirror, OmniLight3D.new(), SpotLight3D.new()]
	for extra in extras:
		extra.position = Vector3(0, 0, -6)
		if extra is Light3D:
			(extra as Light3D).shadow_enabled = Settings.of("shadows") > 0
		add_child(extra)
	var is_on := await _draw(FRAMES * 2)
	for extra in extras:
		extra.queue_free()
		await get_tree().process_frame
	return is_on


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
