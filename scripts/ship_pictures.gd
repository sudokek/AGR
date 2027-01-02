class_name ShipPictures
extends Node
## Small pictures of ships for the cards of ShipSelect. They are taken one after the other, out of
## sight, and kept until the game closes. Whatever leads to those cards adds one of these, so that
## the pictures are there by the time somebody looks.

signal taken(id: String)

const SIZE := Vector2i(420, 252)
## Where the camera is and looks, in the ship's own measure.
const EYE := Vector3(-13.5, 8.6, -17.5)
const AIM := Vector3(0, -0.2, -0.9)
const FOV := 21.0
## Pictures drawn of a ship before one is kept, as its paint may only be there on the second.
const FRAMES := 2

## By ship: {look, picture}. Its look says which paint and parts the picture shows.
static var _kept := {}
var _wanted: Array[String] = []
var _doing := ""
var _drawn := 0
var _view := SubViewport.new()
var _stand := Node3D.new()


## The ship's picture, or null as long as there is none.
static func of(id: String) -> Texture2D:
	var kept: Dictionary = _kept.get(id, {})
	return kept.picture if kept and kept.look == _look_of(id) else null


static func _look_of(id: String) -> String:
	var choice := ShipBuild.choice_of(id).duplicate()
	choice.erase("name")
	choice.erase("pilot")
	return str(choice)


## Smooth edges for a small picture of its own. Everything is got ready for the smoothing the player
## picked (see Settings), and for any other the whole game would stand still when this is drawn.
## With less than 4x it is drawn twice as large instead.
static func smooth(view: SubViewport) -> void:
	view.msaa_3d = (Engine.get_main_loop() as SceneTree).root.msaa_3d
	view.scaling_3d_scale = 1.0 if view.msaa_3d >= Viewport.MSAA_4X else 2.0


## Light for a ship by itself, with nothing around it.
static func light(view: SubViewport) -> void:
	view.own_world_3d = true
	view.transparent_bg = true
	smooth(view)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0, 0, 0, 0)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe6ff")
	air.environment.ambient_light_energy = 0.75
	view.add_child(air)
	for one: Array in [[Vector3(-46, 40, 0), 1.3, true], [Vector3(-14, 205, 0), 0.6, false]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = one[0]
		lamp.light_energy = one[1]
		lamp.shadow_enabled = one[2]
		lamp.directional_shadow_max_distance = 60.0
		view.add_child(lamp)


func _ready() -> void:
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	light(_view)
	var camera := Camera3D.new()
	_view.add_child(camera)
	camera.fov = FOV
	camera.look_at_from_position(EYE, AIM)
	_view.add_child(_stand)
	add_child(_view)
	for id: String in ShipSelect.all():
		if of(id) == null:
			_wanted.append(id)
	RenderingServer.frame_post_draw.connect(_take)


func _exit_tree() -> void:
	RenderingServer.frame_post_draw.disconnect(_take)


## These come before the others.
func hurry(ids: Array) -> void:
	var first: Array[String] = []
	first.assign(ids.filter(func(id: String) -> bool: return id in _wanted))
	for id in _wanted:
		if not id in first:
			first.append(id)
	_wanted = first


func _process(_delta: float) -> void:
	if _doing or _wanted.is_empty():
		return
	_doing = _wanted.pop_front()
	_drawn = 0
	for old in _stand.get_children():
		old.free()
	_stand.add_child(ShipBuild.model(ShipBuild.choice_of(_doing)))
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _take() -> void:
	if _doing == "":
		return
	_drawn += 1
	if _drawn < FRAMES:
		return
	var picture := _view.get_texture().get_image()
	picture.generate_mipmaps()
	_kept[_doing] = {"look": _look_of(_doing), "picture": ImageTexture.create_from_image(picture)}
	var id := _doing
	_doing = ""
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	taken.emit(id)
