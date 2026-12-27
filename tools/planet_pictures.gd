extends SceneTree
## Takes a picture of each planet with nothing around it, for the map list and the loading
## screen. They go to assets/planets. Run it again when a planet looks different, from the
## project's folder. It needs a window:
##     godot --path . --script tools/planet_pictures.gd
## Names take those planets only: -- Ochre Hoar

const FOLDER := "res://assets/planets"
const SIZE := 384
## Drawn this many times larger first, for clean edges.
const FINER := 4
## From how far away, where nothing is bent any more, and from how far above (degrees).
const FAR := 2000.0
const ABOVE := 4.0
## Room round the planet, for its thin air.
const ROOM := 1.02


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(FOLDER)
	# Loaded here, as its scripts need the game to be up.
	var space: GDScript = load("res://scripts/garage_flagship_space.gd")
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i.ONE * SIZE * FINER
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var around := WorldEnvironment.new()
	around.environment = Environment.new()
	around.environment.background_mode = Environment.BG_COLOR
	view.add_child(around)
	var camera := Camera3D.new()
	camera.near = FAR * 0.5
	camera.far = FAR * 1.5
	camera.rotation.x = -deg_to_rad(ABOVE)
	camera.position = camera.basis.z * FAR
	view.add_child(camera)
	var wanted: Array = Array(OS.get_cmdline_user_args())
	for id: String in wanted if wanted else space.PLANETS.keys():
		var globe: Node3D = space.globe(id)
		view.add_child(globe)
		camera.fov = rad_to_deg(2.0 * atan(_reach(globe, camera.basis) * ROOM / FAR))
		var on_black := await _shot(view, around.environment, Color.BLACK)
		var on_white := await _shot(view, around.environment, Color.WHITE)
		_cut_out(on_black, on_white).save_webp(FOLDER.path_join(id.to_lower() + ".webp"), true, 0.92)
		globe.free()
	quit()


## How far the planet reaches from its middle, rings and all, as the camera sees it.
func _reach(globe: Node3D, seen: Basis) -> float:
	var most := 0.0
	for part: MeshInstance3D in globe.find_children("*", "MeshInstance3D", true, false):
		for corner in part.mesh.get_faces():
			most = maxf(most, maxf(absf(corner.dot(seen.x)), absf(corner.dot(seen.y))))
	return most


func _shot(view: SubViewport, around: Environment, behind: Color) -> Image:
	around.background_color = behind
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var taken := view.get_texture().get_image()
	taken.convert(Image.FORMAT_RGBF)
	taken.resize(SIZE, SIZE, Image.INTERPOLATE_TRILINEAR)
	return taken


## What looks the same on black and on white is solid. The rest is as clear as the two differ,
## which gets the thin air right as well.
func _cut_out(on_black: Image, on_white: Image) -> Image:
	var made := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var dark := on_black.get_pixel(x, y)
			var light := on_white.get_pixel(x, y)
			var solid := clampf(1.0 - minf(light.r - dark.r, minf(light.g - dark.g, light.b - dark.b)), 0.0, 1.0)
			if solid > 0.004:
				made.set_pixel(x, y, Color(dark.r / solid, dark.g / solid, dark.b / solid, solid))
	return made
