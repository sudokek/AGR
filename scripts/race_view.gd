class_name RaceView
extends SubViewport
## A race as television shows it: a real map with its weather, the ships that are put on it,
## and one camera. Drawn small and only when draw() is called. The map is one that Loader
## keeps, so it is there only once Loader has got to it, and it goes back when this
## leaves. CareerShedRace and RaceReplay say who flies and what the camera does.

const SMALL := Vector2i(640, 316)

## The map's file.
var _path := ""
var _map: Track
var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _world := WorldEnvironment.new()
## Weather asks it where on the map this is.
var _where: Ship
var _weather: Weather


func _init() -> void:
	size = SMALL
	own_world_3d = true
	# As everything is got ready for.
	msaa_3d = (Engine.get_main_loop() as SceneTree).root.msaa_3d
	audio_listener_enable_3d = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _exit_tree() -> void:
	if _map:
		_weather.free()
		Loader.give_back(_path, _map)
		_map = null


## Whether there is something to see. Asks for the map again if there isn't.
func is_on() -> bool:
	if _map == null and not Loader.busy() and _path:
		if _path in Loader.shown_maps():
			_begin()
		else:
			Loader.hurry(_path)
	return _map != null


## The file of the map it is on.
func path() -> String:
	return _path


func _begin() -> void:
	_map = Loader.lend(_path)
	add_child(_map)
	var layout := _map.layout
	_where = Ship.new()
	_where.controls_enabled = false
	add_child(_where)
	_where.set_physics_process(false)
	_where.hide()
	_where.layout = layout
	_world.environment = Settings.world
	add_child(_world)
	add_child(_sun)
	_camera.far = 8000.0
	add_child(_camera)
	_camera.make_current()
	_weather = Weather.new()
	_weather.silent = true
	add_child(_weather)
	_weather.start(Weather.plan_of(layout), _world, _sun, _camera, _where, _map.outside, layout.look())
	var air := _world.environment
	# What a small picture can do without.
	for key: String in ["volumetric_fog_enabled", "ssao_enabled", "ssil_enabled", "ssr_enabled"]:
		air.set(key, false)


## A ship at full throttle, its flames this long.
func _add_ship(choice: Dictionary, long: float) -> Node3D:
	var ship := ShipBuild.model(choice)
	for flame in ShipBuild.flames(choice):
		ship.add_child(flame)
		ShipBuild.fire_up(flame, 1.7)
		flame.scale.y = long
	add_child(ship)
	return ship


## Has the picture drawn once, with everybody where they are now. The first of them is this
## far along the lap.
func _show(along: float) -> void:
	_where.s = fposmod(along, _map.layout.length)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _look(eye: Vector3, at: Vector3, up: Vector3) -> void:
	_camera.look_at_from_position(eye, at, up)
