class_name ShipBuild
## The garage's parts, and how a ship is put together from them. Any engine
## fits any mount and any wings. The models come from art/ships/make_parts.py.

const PATH := "user://garage.cfg"
const DIR := "res://assets/parts/"
const APOLLO := "res://assets/ships/apollo_01.glb"
## The engine models run from z -3 to 3 with a radius of 1.6.
const MODEL_LENGTH := 6.0
const MODEL_RADIUS := 1.6

const APOLLO_ID := "apollo_01"
## flame is the size of its fire: width and height, as shares of the engine's radius.
const ENGINES := {
	"barrel": {name = "Barrel", flame = Vector2(0.7, 0.7)},
	"spike": {name = "Spike", flame = Vector2(0.65, 0.65)},
	"cluster": {name = "Rocket cluster", flame = Vector2(0.85, 0.85)},
	"ring": {name = "Ring", flame = Vector2(0.8, 0.8)},
	"rotor": {name = "Rotor", flame = Vector2(0.3, 0.3)},
	"radial": {name = "Radial", flame = Vector2(0.65, 0.65)},
	"slab": {name = "Slab", flame = Vector2(1.1, 0.35)},
	"cage": {name = "Glowing core", flame = Vector2(0.8, 0.8)},
}
## Each engine: middle x and y, front z, length, radius. An x other than 0 is
## mirrored. Wide engines reach 1.3 times the radius, and the ship may reach 3.1.
const MOUNTS := {
	"side_by_side": {name = "Side by side", engines = [[1.2, -0.15, 0.2, 3.7, 0.64]]},
	"straight_arms": {name = "Straight arms", engines = [[2.3, -0.3, -0.7, 3.4, 0.61]]},
	"swept_arms": {name = "Swept arms", engines = [[2.3, -0.3, 1.8, 3.4, 0.61]]},
	"wingtips": {name = "Wingtips", engines = []},
	"on_its_back": {name = "On its back", engines = [[0.0, 1.25, -0.4, 3.6, 0.72]]},
	"stacked": {name = "Stacked", engines = [[1.4, 0.42, 0.2, 3.5, 0.48], [1.4, -0.68, 0.2, 3.5, 0.48]]},
	"out_front": {name = "Out front", engines = [[2.15, -0.35, -6.0, 3.6, 0.66]]},
	"one_big_one": {name = "One big one", engines = [[0.0, 0.05, 0.9, 4.0, 1.05]]},
}
## tip is where the Wingtips mount puts an engine: middle x and y, front z.
const WINGS := {
	"drooping": {name = "Drooping", tip = Vector3(2.5, -0.2, 0.4)},
	"upturned": {name = "Upturned", tip = Vector3(2.5, 0.1, 0.4)},
	"swept_back": {name = "Swept back", tip = Vector3(2.5, -0.38, 0.9)},
	"swept_forward": {name = "Swept forward", tip = Vector3(2.5, -0.38, -2.0)},
	"double": {name = "Double", tip = Vector3(2.5, 0.05, 0.2)},
	"box": {name = "Box", tip = Vector3(2.5, 0.2, 0.2)},
	"stub_fins": {name = "Stub fins", tip = Vector3(2.1, -0.4, 0.9)},
	"tall_tails": {name = "Tall tails", tip = Vector3(1.4, 1.6, 1.5)},
}
const TIP_LENGTH := 2.8
const TIP_RADIUS := 0.44

const SLOTS := ["engine", "mount", "wings"]
## A new ship, before the player changes anything.
const START := {"name": "", "engine": "ring", "mount": "out_front", "wings": "tall_tails"}


## The saved ships by id, each {name, engine, mount, wings}, in the order made.
static func ships() -> Dictionary:
	var config := ConfigFile.new()
	config.load(PATH)
	var found := {}
	var kept: Dictionary = config.get_value("garage", "ships", {})
	for id in kept:
		if not kept[id] is Dictionary:
			continue
		# A part that no longer exists falls back to the first ship's.
		var ship := START.duplicate()
		ship.name = str(kept[id].get("name", "Ship"))
		for slot: String in SLOTS:
			if options(slot).has(kept[id].get(slot, "")):
				ship[slot] = kept[id][slot]
		found[str(id)] = ship
	return found


## The id of the ship the player races, "apollo_01" or a saved one.
static func flying() -> String:
	var config := ConfigFile.new()
	config.load(PATH)
	var id := str(config.get_value("garage", "flying", APOLLO_ID))
	return id if ships().has(id) else APOLLO_ID


static func fly(id: String) -> void:
	_write(ships(), id)


## Saves a ship and flies it. Without an id it is a new one. Returns its id.
static func save_ship(ship: Dictionary, id := "") -> String:
	var all := ships()
	if id == "":
		var n := 1
		while all.has("ship_%d" % n):
			n += 1
		id = "ship_%d" % n
	all[id] = ship.duplicate()
	_write(all, id)
	return id


static func delete_ship(id: String) -> void:
	var all := ships()
	all.erase(id)
	_write(all, APOLLO_ID)


static func _write(all: Dictionary, id: String) -> void:
	var config := ConfigFile.new()
	config.set_value("garage", "ships", all)
	config.set_value("garage", "flying", id)
	config.save(PATH)


## The ship to race, as model(), flames() and wreck_parts() take it.
static func load_choice() -> Dictionary:
	return choice_of(ships().get(flying(), {}))


## An empty ship is Apollo 01.
static func choice_of(ship: Dictionary) -> Dictionary:
	if ship.is_empty():
		return {"ship": APOLLO_ID}
	return ship.merged({"ship": "custom"})


static func options(slot: String) -> Dictionary:
	return {"engine": ENGINES, "mount": MOUNTS, "wings": WINGS}[slot]


static func option_name(slot: String, id: String) -> String:
	return options(slot)[id].name


## The ship as one model, its mesh the first child.
static func model(choice: Dictionary) -> Node3D:
	if choice.ship == APOLLO_ID:
		return load(APOLLO).instantiate()
	var tris := []
	for piece in _pieces(choice):
		tris.append_array(piece.tris)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for tri in tris:
		for corner in tri:
			points.append(corner[0])
			normals.append(corner[1])
			uvs.append(corner[2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _mesh("body").surface_get_material(0))
	var body := MeshInstance3D.new()
	body.mesh = mesh
	var root := Node3D.new()
	root.add_child(body)
	return root


## What it breaks into, in the form ShipWreck takes. See ShipParts.
static func wreck_parts(choice: Dictionary, stats: ShipStats) -> Array[Dictionary]:
	if choice.ship == APOLLO_ID:
		var apollo := model(choice)
		var mesh: Mesh = apollo.find_children("*", "MeshInstance3D", true, false)[0].mesh
		apollo.free()
		return ShipParts.split(mesh, stats.wing_line, stats.break_lines)
	var parts := ShipParts.split(_mesh("body"), stats.wing_line, stats.break_lines)
	for piece in _pieces(choice):
		if piece.kind != "body":
			parts.append(ShipParts._finish(piece.tris, piece.caps, piece.kind))
	return parts


## Where fire comes out: each {place, size}, size being width and height in m.
static func flames(choice: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if choice.ship == APOLLO_ID:
		for side in [-1.0, 1.0]:
			found.append({place = Vector3(side, 0.0, 3.2), size = Vector2(0.42, 0.42)})
		return found
	for engine in _engines(choice):
		found.append({place = Vector3(engine[0], engine[1], engine[2] + engine[3] * 0.96), size = ENGINES[choice.engine].flame * engine[4]})
	return found


## Every engine on the ship, both sides, as [x, y, front z, length, radius].
static func _engines(choice: Dictionary) -> Array:
	var half: Array = MOUNTS[choice.mount].engines
	if choice.mount == "wingtips":
		var tip: Vector3 = WINGS[choice.wings].tip
		half = [[tip.x, tip.y, tip.z, TIP_LENGTH, TIP_RADIUS]]
	var all := []
	for engine: Array in half:
		all.append(engine)
		if engine[0] != 0.0:
			var other := engine.duplicate()
			other[0] = -engine[0]
			all.append(other)
	return all


## The body, each engine with the arm that holds it, and each side's wings.
static func _pieces(choice: Dictionary) -> Array:
	var pieces := [{kind = "body", tris = _tris("body"), caps = []}]
	var strut := "mount_" + str(choice.mount)
	var arms := {tris = _tris(strut) if ResourceLoader.exists(DIR + strut + ".glb") else [], caps = []}
	var sides := ShipParts._slice(arms, Plane(Vector3.RIGHT, 0.0))
	for engine: Array in _engines(choice):
		var radius: float = engine[4] / MODEL_RADIUS
		var length: float = engine[3] / MODEL_LENGTH
		var place := Transform3D(Basis.from_scale(Vector3(radius, radius, length)), Vector3(engine[0], engine[1], engine[2] + engine[3] * 0.5))
		var arm: Dictionary = arms if engine[0] == 0.0 else sides[0 if engine[0] > 0.0 else 1]
		pieces.append({kind = "engine", tris = _tris("engine_" + str(choice.engine), place) + arm.tris, caps = [] if engine[0] == 0.0 else arm.caps})
	for side in ShipParts._slice({tris = _tris("wings_" + str(choice.wings)), caps = []}, Plane(Vector3.RIGHT, 0.0)):
		pieces.append({kind = "wing", tris = side.tris, caps = side.caps})
	return pieces


static func _mesh(part: String) -> Mesh:
	var scene: Node = load(DIR + part + ".glb").instantiate()
	var mesh: Mesh = scene.find_children("*", "MeshInstance3D", true, false)[0].mesh
	scene.free()
	return mesh


## A part's triangles, each three [point, normal, uv], as ShipParts uses them.
static func _tris(part: String, place := Transform3D.IDENTITY) -> Array:
	var arrays := _mesh(part).surface_get_arrays(0)
	var turned := place.basis.inverse().transposed()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tris := []
	for i in range(0, indices.size(), 3):
		var tri := []
		for k in 3:
			var n := indices[i + k]
			tri.append([place * arrays[Mesh.ARRAY_VERTEX][n], (turned * arrays[Mesh.ARRAY_NORMAL][n]).normalized(), arrays[Mesh.ARRAY_TEX_UV][n]])
		tris.append(tri)
	return tris
