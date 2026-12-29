extends SceneTree
## Writes down what every ship model and ship part is made of, as a ShipShape next
## to the model. The game builds its ships from those, so that it never has to fetch
## a model's triangles back from the graphics card.
##
## Run it after a model changes, from the project's folder:
##     godot --headless --path . --script tools/bake_shapes.gd
## "Export AGR.bat" runs it before every build. Models that haven't changed are left
## alone.

const DONE := "done"

## Loaded once the game's own scripts are ready: named here outright, it would be
## read before they are.
var _build: GDScript


func _initialize() -> void:
	_run.call_deferred()


## A script error ends only the function it happens in, so this one always gets to
## the end, and says it went wrong.
func _run() -> void:
	quit(0 if _bake() else 1)


func _bake() -> bool:
	# Pictures packed inside a model would be saved empty without this.
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	_build = load("res://scripts/ship_build.gd")
	var models: Array[String] = []
	for ship: Dictionary in Fleet.all().values():
		models.append(ship.file)
	var parts: String = _build.DIR
	for file in DirAccess.get_files_at(parts):
		if file.ends_with(".glb"):
			models.append(parts.path_join(file))
	var written := 0
	var failed := 0
	var there := 0
	for model in models:
		# A bought model may be missing from this copy of the project.
		if not FileAccess.file_exists(model):
			continue
		there += 1
		var fingerprint := ShipShape.fingerprint(model)
		if fingerprint == "":
			failed += 1
			printerr("%s: Godot hasn't imported it yet. Run it with --import first." % model)
			continue
		var path := ShipShape.path_for(model)
		if ResourceLoader.exists(path):
			var old := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ShipShape
			if old and old.version == ShipShape.VERSION and old.made_from == fingerprint:
				continue
		var error := _write(model, path, fingerprint)
		if error == DONE:
			written += 1
		else:
			failed += 1
			printerr("%s: %s" % [model, error if error else "stopped halfway"])
	var geared := _bake_gear()
	written += maxi(geared, 0)
	failed += 1 if geared < 0 else 0
	print("Ship shapes: %d models, %d written, %d failed" % [there, written, failed])
	return failed == 0


## The racers' ships with their own hover gear, as building that takes a while. Returns how many
## were written, or -1 if one couldn't be.
func _bake_gear() -> int:
	var written := 0
	DirAccess.make_dir_recursive_absolute(ShipGear.DIR)
	for id: String in Fleet.all():
		var ship: Dictionary = Fleet.all()[id]
		if not FileAccess.file_exists(ship.file) or ShipGear.ready_made(id, ship.file):
			continue
		var arrays: Array = _build._arrays(ship.file)
		arrays = ShipGear.fit(arrays, id, [], arrays, not ship.has("paint"))
		var shape := ShipShape.new()
		shape.version = ShipShape.VERSION
		shape.made_from = ShipGear.made_from(id, ship.file)
		shape.points = arrays[Mesh.ARRAY_VERTEX]
		shape.normals = arrays[Mesh.ARRAY_NORMAL]
		shape.uvs = arrays[Mesh.ARRAY_TEX_UV]
		shape.indices = arrays[Mesh.ARRAY_INDEX]
		if ResourceSaver.save(shape, ShipGear.DIR + id + ".shape.res", ResourceSaver.FLAG_COMPRESS) != OK:
			return -1
		written += 1
	return written


## DONE if it worked, or else what went wrong. Empty after a script error.
func _write(model: String, path: String, fingerprint: String) -> String:
	var scene := load(model) as PackedScene
	if scene == null:
		return "can't be loaded"
	var arrays: Array = _build.arrays_of_model(scene)
	if arrays.size() < Mesh.ARRAY_MAX:
		return "has no triangles"
	var points = arrays[Mesh.ARRAY_VERTEX]
	if not points is PackedVector3Array or points.is_empty():
		return "has no triangles"
	for kind in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		if arrays[kind] == null or arrays[kind].size() != points.size():
			return "needs a normal and a place in its picture for every point"
	if not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return "isn't made of indexed triangles"
	var shape := ShipShape.new()
	shape.version = ShipShape.VERSION
	shape.made_from = fingerprint
	shape.points = points
	shape.normals = arrays[Mesh.ARRAY_NORMAL]
	shape.uvs = arrays[Mesh.ARRAY_TEX_UV]
	shape.indices = arrays[Mesh.ARRAY_INDEX]
	var root := scene.instantiate()
	var material := (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	root.free()
	if material and material.albedo_texture:
		shape.paint = material.albedo_texture
		shape.glow = material.emission_texture
	var error := ResourceSaver.save(shape, path, ResourceSaver.FLAG_COMPRESS)
	return DONE if error == OK else "can't be saved (%s)" % error_string(error)
