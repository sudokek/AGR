extends SceneTree
## Takes a picture of each planet with nothing around it, for the map list and the loading
## screen. They go to assets/planets. Run it again when a planet looks different, from the
## project's folder. It needs a window:
##     godot --path . --script tools/planet_pictures.gd
## Names take those planets only: -- Ochre Hoar
## "Liner" is the ship that the map with that name is in.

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
	around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color = Color("8fa0c4")
	around.environment.ambient_light_energy = 0.35
	view.add_child(around)
	var camera := Camera3D.new()
	camera.near = FAR * 0.5
	camera.far = FAR * 1.5
	camera.rotation.x = -deg_to_rad(ABOVE)
	camera.position = camera.basis.z * FAR
	view.add_child(camera)
	var wanted: Array = Array(OS.get_cmdline_user_args())
	if wanted.is_empty():
		wanted = space.PLANETS.keys() + ["Liner", load("res://scripts/map_list.gd").RING_PLANET]
	for id: String in wanted:
		if id == load("res://scripts/map_list.gd").RING_PLANET:
			(await _from_ring(view, camera)).save_webp(FOLDER.path_join(id.to_lower() + ".webp"), true, 0.92)
			continue
		var globe: Node3D = _liner() if id == "Liner" else space.globe(id)
		view.add_child(globe)
		camera.fov = rad_to_deg(2.0 * atan(_reach(globe, camera.basis) * ROOM / FAR))
		var on_black := await _shot(view, around.environment, Color.BLACK)
		var on_white := await _shot(view, around.environment, Color.WHITE)
		_cut_out(on_black, on_white).save_webp(FOLDER.path_join(id.to_lower() + ".webp"), true, 0.92)
		globe.free()
	quit()


## The planet of the ring world is part of that one's sky. It is cut out of it in a circle.
func _from_ring(view: SubViewport, camera: Camera3D) -> Image:
	var ring: GDScript = load("res://scripts/ring_world.gd")
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.custom_aabb = AABB(Vector3.ONE * -FAR * 2.0, Vector3.ONE * FAR * 4.0)
	var paint := ShaderMaterial.new()
	paint.shader = ring.SKY_SHADER
	paint.set_shader_parameter("star", ring.STAR)
	paint.set_shader_parameter("planet", ring.PLANET)
	ball.material_override = paint
	view.add_child(ball)
	var was := camera.transform
	camera.transform = Transform3D(Basis.looking_at(ring.PLANET), Vector3.ZERO)
	# As wide as ring_sky.gdshader has it.
	camera.fov = rad_to_deg(2.0 * atan(tan(0.52) * ROOM))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var taken := view.get_texture().get_image()
	taken.convert(Image.FORMAT_RGBAF)
	var middle := taken.get_width() * 0.5
	for y in taken.get_height():
		for x in taken.get_width():
			if Vector2(x + 0.5 - middle, y + 0.5 - middle).length() > middle / ROOM - 3.0:
				taken.set_pixel(x, y, Color(0, 0, 0, 0))
	taken.premultiply_alpha()
	taken.resize(SIZE, SIZE, Image.INTERPOLATE_TRILINEAR)
	for y in SIZE:
		for x in SIZE:
			var c := taken.get_pixel(x, y)
			if c.a > 0.0:
				taken.set_pixel(x, y, Color(c.r / c.a, c.g / c.a, c.b / c.a, c.a))
	taken.convert(Image.FORMAT_RGBA8)
	ball.free()
	camera.transform = was
	return taken


## How far the planet reaches from its middle, rings and all, as the camera sees it.
func _reach(globe: Node3D, seen: Basis) -> float:
	var most := 0.0
	for part: MeshInstance3D in globe.find_children("*", "MeshInstance3D", true, false):
		for corner in part.mesh.get_faces():
			var at := part.global_transform * corner
			most = maxf(most, maxf(absf(at.dot(seen.x)), absf(at.dot(seen.y))))
	return most


## The liner from the outside: a drum as wide as a town, with the parks behind long windows,
## the bridge at one end and the engines at the other. It is as large as it has to be here.
func _liner() -> Node3D:
	var made := Node3D.new()
	var hull := Color("e9edf2")
	var gold := Color("d9a441")
	var dark := Color("3a4254")
	var turned := Node3D.new()
	made.add_child(turned)
	# Along x, with the bridge at -x.
	_drum(turned, 0.0, 3.0, 1.0, 1.0, hull)
	for x: float in [-1.5, 1.5]:
		_drum(turned, x, 0.14, 1.06, 1.06, gold)
	for x: float in [-0.5, 0.5]:
		_drum(turned, x, 0.09, 1.04, 1.04, hull.darkened(0.25))
	_drum(turned, -1.86, 0.6, 0.55, 0.96, hull)
	_drum(turned, -1.9, 0.12, 0.72, 0.86, Color(1.0, 0.86, 0.55), 1.4)
	_drum(turned, -2.28, 0.26, 0.2, 0.55, dark)
	_drum(turned, 1.74, 0.36, 0.86, 0.72, dark)
	for i in 6:
		var way := Vector3(0, sin(TAU * i / 6.0), cos(TAU * i / 6.0)) * 0.48
		_drum(turned, 2.02, 0.3, 0.2, 0.25, dark.lightened(0.15), 0.0, way)
		_drum(turned, 2.18, 0.03, 0.2, 0.2, Color(0.45, 0.85, 1.0), 2.4, way)
	for i in 6:
		for x: float in [-1.0, 0.0, 1.0]:
			_window(turned, x, 0.72, TAU * i / 6.0 + 0.2, deg_to_rad(30.0))
	turned.rotation = Vector3(0.25, 0.62, -0.42)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	made.add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(25, 140, 0)
	back.light_color = Color("7fa8ff")
	back.light_energy = 0.5
	made.add_child(back)
	return made


func _drum(on: Node3D, x: float, long: float, front: float, rear: float, color: Color, lit := 0.0, off := Vector3.ZERO) -> void:
	var made := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.height = long
	shape.bottom_radius = rear
	shape.top_radius = front
	shape.radial_segments = 96
	made.mesh = shape
	made.material_override = _paint(color, lit)
	# Its top is the front.
	made.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 0, 0) + off)
	on.add_child(made)


## A long pane round the hull, with the green of the parks behind it.
func _window(on: Node3D, x: float, long: float, at: float, wide: float) -> void:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var spots: Array[Vector3] = []
		for k: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
			var way := at + wide * ((i + k.y) / 10.0 - 0.5)
			spots.append(Vector3(x + long * k.x, cos(way) * 1.012, sin(way) * 1.012))
		for k: int in [0, 1, 2, 0, 2, 3]:
			to.set_normal(Vector3(0, spots[k].y, spots[k].z).normalized())
			to.add_vertex(spots[k])
	var made := MeshInstance3D.new()
	made.mesh = to.commit()
	made.material_override = _paint(Color("4fc6a0"), 0.75)
	(made.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	on.add_child(made)


func _paint(color: Color, lit: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = 0.55
	made.metallic_specular = 0.3
	if lit > 0.0:
		made.emission_enabled = true
		made.emission = color
		made.emission_energy_multiplier = lit
	return made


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
