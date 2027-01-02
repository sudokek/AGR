class_name MenuShow
extends Node3D
## What goes on behind the main menu: a flight along one of the game's own maps, without
## any racers, and after a while along another. If the player has ghosts, it follows a lap
## of theirs a little more often than not. The maps are the ones Loader keeps ready, so stop() has to
## be called before a race wants one.

## Seconds a map is shown, the fade at both ends included.
const TIME := 15.0
## The same for one of the player's ghosts.
const GHOST_TIME := 30.0
## How often it is a ghost, if there are any.
const GHOST_SHARE := 0.6
const FADE := 0.6
## Once the view has left the champion's cockpit, it takes these seconds to rise, and to become as slow
## as the other flights. For so long he can still be seen, and for so long it gets darker.
const RISES := 1.8
const SLOWS := 3.6
const STAYS := 7.0
const DARKENS := 2.2
## How dark it stays, so that the menu is easy to read.
const SHADE := 0.4
const DARK := Color(0.02, 0.02, 0.05)
## Along the road (m/s): low over it, or from high above.
const PACE := 95.0
const LOW := 5.0
const HIGH := 30.0
## Where the camera is from a ghost, in metres.
const BEHIND := 13.0
const ABOVE := 4.0

## The one that the game opened with, which the main menu goes on with. See Opening.
static var running: MenuShow = null

var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _world := WorldEnvironment.new()
## Weather asks it where on the map this is.
var _ship := Ship.new()
var _cover := ColorRect.new()
var _weather: Weather
var _ghost: Ghost
var _map: Track
var _path := ""
var _s := 0.0
var _left := 0.0
## How long this one is shown.
var _time := TIME
var _high := false
var _aside := 0.0
## The final that the game opens with, and the seconds since the view left it, or -1.
var _lap: LastLap
var _since := -1.0
var _fov := 0.0
## How far the eyes in the cockpit were from where the flight goes on.
var _off := Vector3.ZERO
## Which way the camera looks, and what is up for it.
var _way := Vector3.ZERO
var _up := Vector3.UP


func _ready() -> void:
	add_child(_world)
	_sun.light_energy = 1.1
	add_child(_sun)
	_camera.far = 5000.0
	_camera.fov = 70.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_ship.controls_enabled = false
	add_child(_ship)
	_ship.set_physics_process(false)
	_ship.hide()
	# Behind the menu, which is drawn on the layer this is on.
	var under := CanvasLayer.new()
	under.layer = -1
	add_child(under)
	_cover.color = DARK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Settings.changed.connect(_on_setting_changed)


func _on_setting_changed(id: String) -> void:
	if id == "menu_show":
		stop()


## Hands back the map.
func stop() -> void:
	_left = 0.0
	_cover.modulate.a = 1.0
	if _map:
		_weather.leave_off()
		_weather.queue_free()
		_weather = null
		Loader.give_back(_path, _map)
		_map = null
	if _lap:
		_lap.queue_free()
		_lap = null
		_since = -1.0
	if _ghost:
		if _ghost.hazards:
			_ghost.hazards.queue_free()
		_ghost.queue_free()
		_ghost = null


func _process(delta: float) -> void:
	if _lap:
		# As long as Opening is there, that says where they are.
		if not Opening.on:
			fly_lap(_lap.left - delta, delta)
		return
	if _map == null:
		if Settings.of("menu_show") != "off" and not Loader.busy():
			_begin()
		return
	# Still being built, see _put_up().
	if not _weather.is_inside_tree():
		return
	_left -= delta
	if _left <= 0.0:
		stop()
		return
	_cover.modulate.a = maxf(SHADE, 1.0 - minf(_time - _left, _left) / FADE * (1.0 - SHADE))
	if _ghost:
		_follow_ghost(delta)
	else:
		_fly(delta)


func _begin() -> void:
	var ready_now := Loader.shown_maps().filter(func(path: String) -> bool: return path.begins_with(Loader.MAPS))
	if ready_now.is_empty():
		return
	ready_now.shuffle()
	# Not the same map twice in a row, if there is another.
	if _path in ready_now:
		ready_now.erase(_path)
		ready_now.append(_path)
	var kind: String = Settings.of("menu_show")
	var lap := _find_lap(ready_now) if kind == "ghosts" or kind == "all" and randf() < GHOST_SHARE else {}
	_path = lap.path if lap else ready_now[0]
	if not await _put_up():
		return
	var layout := _map.layout
	_time = GHOST_TIME if lap else TIME
	_left = _time
	_s = randf() * layout.length
	_high = randf() < 0.4
	_aside = randf_range(-0.4, 0.4) * Track.ROAD_HALF_WIDTH
	# Beside the menu, which would hide it.
	_camera.h_offset = [-7.0, 7.0].pick_random() if lap else 0.0
	if lap:
		_ghost = Ghost.new()
		add_child(_ghost)
		_ghost.replay(lap.kept, randf() * maxf(lap.kept.time - _time, 0.0), _map)
	_way = Vector3.ZERO
	_process(0.0)
	_camera.reset_physics_interpolation()


## The map, with its light and its weather, a little in each frame so that the menu goes on. False if
## it was stopped meanwhile.
func _put_up() -> bool:
	_map = Loader.lend(_path)
	var layout := _map.layout
	_ship.layout = layout
	_world.environment = Settings.world
	_sun.shadow_enabled = Settings.of("shadows") > 0
	_sun.directional_shadow_max_distance = Settings.of("shadow_far")
	_weather = Weather.new()
	_weather.silent = true
	var mine := _weather
	mine.make_ahead(Weather.plan_of(layout), _map, _ship, layout.look())
	while is_instance_valid(mine) and mine.builds():
		await get_tree().process_frame
	if not is_instance_valid(mine) or mine != _weather:
		return false
	add_child(_map)
	await get_tree().process_frame
	if not is_instance_valid(mine) or mine != _weather:
		return false
	add_child(_weather)
	_weather.start(Weather.plan_of(layout), _world, _sun, _camera, _ship, _map.outside, layout.look())
	_camera.make_current()
	return true


# --- The final that the game opens with ---

## Gets the final on this map ready, and draws it once, so it has to be dark meanwhile.
func set_lap(path: String) -> void:
	_path = path
	await _put_up()
	_lap = LastLap.new(_map.layout)
	add_child(_lap)
	_cover.modulate.a = 0.0
	_camera.near = 0.05
	await _lap.rehearse(_see_lap, _camera)


## The final so many seconds before the champion is over the line. `delta` is how long it has been
## since the last time.
func fly_lap(left: float, delta: float) -> void:
	if _since >= 0.0:
		_since += delta
		_lap.leave(delta)
	_lap.show_at(left)
	if _since < 0.0:
		_see_lap()
	else:
		_fly_on(delta)


## The view leaves the cockpit, and becomes the flight behind the main menu.
func let_go() -> void:
	if not _lap or _since >= 0.0:
		return
	_since = 0.0
	_s = _lap.place().x
	_aside = _lap.place().y
	_fov = _camera.fov
	_way = -_camera.global_basis.z
	_up = _camera.global_basis.y
	_off = _camera.global_position - _map.layout.point(_s, _aside, LOW)


func _see_lap() -> void:
	_camera.global_transform = _lap.eye
	_camera.fov = _lap.fov
	_ship.s = _lap.place().x
	_ship.global_position = _lap.eye.origin


func _fly_on(delta: float) -> void:
	var layout := _map.layout
	_s = fposmod(_s + lerpf(FinalLap.PACE, PACE, smoothstep(0.0, SLOWS, _since)) * delta, layout.length)
	_ship.s = _s
	_camera.fov = lerpf(_fov, 70.0, smoothstep(0.0, SLOWS, _since))
	_cover.modulate.a = SHADE * smoothstep(0.0, DARKENS, _since)
	var up := layout.frame_at(_s).basis.y
	_see(layout.point(_s, _aside, LOW) + _off * (1.0 - smoothstep(0.0, RISES, _since)), layout.point(fposmod(_s + 60.0, layout.length), _aside * 0.5, LOW * 0.6), up, delta, lerpf(2.0, 9.0, smoothstep(0.0, SLOWS, _since)))
	if _since < STAYS:
		return
	_lap.go_away()
	_lap = null
	_since = -1.0
	_camera.near = 0.05
	_high = false
	_time = TIME
	_left = TIME * 0.6 if Settings.of("menu_show") != "off" else FADE


## One of the player's laps on one of these maps, or empty without any.
func _find_lap(paths: Array[String]) -> Dictionary:
	for path in paths:
		var runs: Array[Dictionary] = []
		for kind: Variant in Ghost.KINDS:
			runs.append_array(Ghost.runs_of(path.get_file().get_basename(), Loader.layout_of(path).shape(), kind))
		if runs:
			var kept := Ghost.read(runs.pick_random().path)
			if kept:
				return {"path": path, "kept": kept}
	return {}


func _fly(delta: float) -> void:
	var layout := _map.layout
	_s = fposmod(_s + PACE * delta, layout.length)
	_ship.s = _s
	if _high:
		var ahead := layout.point(fposmod(_s + 110.0, layout.length), 0.0, 0.0)
		_see(layout.point(_s, _aside, 0.0) + Vector3.UP * HIGH, ahead, Vector3.UP, delta, 3.0)
	else:
		_see(layout.point(_s, _aside, LOW), layout.point(fposmod(_s + 45.0, layout.length), _aside * 0.5, LOW * 0.6), layout.frame_at(_s).basis.y, delta, 9.0)


func _follow_ghost(delta: float) -> void:
	if not _ghost.visible:
		_left = minf(_left, FADE)
		return
	var there := _ghost.get_global_transform_interpolated()
	_ship.s = _ghost.along()
	# Behind it on the road it is on, and always above that, however the ship leans or
	# points.
	var road: TrackLayout
	var spot := Vector2.ZERO
	var nearest := INF
	for one in _map.layout.roads():
		var at := one.locate(there.origin, _ship.s)
		var off := there.origin.distance_to(one.point(at.x, 0.0, 0.0))
		if off < nearest and (one.parent == null or at.x >= 0.0 and at.x <= one.length):
			nearest = off
			road = one
			spot = at
	var above := (there.origin - road.point(spot.x, spot.y, 0.0)).dot(road.frame_at(spot.x).basis.y)
	var behind := road.frame_at(spot.x - BEHIND)
	# The camera itself is that much further to the side.
	var side := clampf(spot.y + _camera.h_offset, -Track.ROAD_HALF_WIDTH, Track.ROAD_HALF_WIDTH) - _camera.h_offset
	_see(behind * Vector3(side, maxf(above, 0.0) + ABOVE, 0.0), there.origin - there.basis.z * 18.0 + there.basis.y, behind.basis.y, delta, 12.0)


## Puts the camera there. It turns smoothly.
func _see(eye: Vector3, look: Vector3, up: Vector3, delta: float, firm: float) -> void:
	var share := 1.0 if _way == Vector3.ZERO else 1.0 - exp(-firm * delta)
	_way = _way.lerp((look - eye).normalized(), share).normalized()
	_up = _up.lerp(up, share).normalized()
	if absf(_way.dot(_up)) < 0.98:
		_camera.look_at_from_position(eye, eye + _way, _up)
