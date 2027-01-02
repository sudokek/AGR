class_name PoisonGas
extends FogSea
## The air of the weather "Sulphur rain": heavy yellow-green gas that lies over the land as far as
## one can see and flows slowly, and thick fumes that rise from the mountains of acid pools and from
## the chimneys and drift off with the wind. Only to look at. The gas sinks away under every road,
## so that it never hides one.

const FUMES := preload("res://shaders/poison_fumes.gdshader")
## How the gas and the mist over it look, by what their shaders ask for.
const GAS := {"lit": Color("8e8c20"), "dark": Color("26260c"), "sheen": Color("c8a840"), "thick": 0.045}
const OVER := {"pale": Color("77761c"), "sheen": Color("b89a36"), "thick": 0.0032, "high": 46.0, "starts": 110.0, "most": 0.95}
const WISPS := Color("84841f")
## What rises from a road through acid: how far apart along it, how far beside its middle, and how far
## from any other road (m).
const STEAM := preload("res://shaders/poison_steam.gdshader")
const STEAM_STEP := 18.0
const STEAM_BESIDE := Vector2(42.0, 90.0)
const STEAM_CLEAR := 62.0
## The low things whose shadows would fall into the gas, where nobody sees them.
const UNDER_IT: Array[String] = ["petrified_tree", "sludge_puddle", "acid_pool", "hazard_drums", "gas_vent"]
## The chimneys that fume.
const STACKS := "rust_stacks"
## How high the fumes rise over a mountain of pools as large as most, and over a chimney (m), and how
## many clouds are in one of each.
const RISE := Vector2(2300.0, 520.0)
const CLOUDS := Vector2i(32, 24)
## Which way the wind blows them (degrees by compass).
const WIND := 70.0

var _shadowless: Array[GeometryInstance3D] = []
## Where the smoke of each model comes out. Maps are built on two threads.
static var _mouths := {}
static var _mouths_lock := Mutex.new()


func build(lap: TrackLayout, _kind: Dictionary, sun: Vector3) -> void:
	var road := PackedVector3Array()
	var heights := PackedFloat32Array()
	for one: TrackLayout in lap.roads():
		for i in int(one.length / 30.0):
			var at := one.point(i * 30.0, 0.0, 0.0)
			# Where it leans, the gas stays under its lower edge.
			at.y = minf(one.point(i * 30.0, -Track.ROAD_HALF_WIDTH, 0.0).y, one.point(i * 30.0, Track.ROAD_HALF_WIDTH, 0.0).y)
			road.append(at)
			heights.append(at.y)
	heights.sort()
	_level = heights[heights.size() / 4]
	_add_fog(road, PackedVector3Array(), sun)
	_dye(GAS)
	_add_mist(sun)
	_dye(OVER)
	_add_fumes(lap, sun)
	# Wisps of it creep over the land beside the road.
	var wisps := Spindrift.new()
	wisps.build(lap, 0.75)
	wisps.material_override.set_shader_parameter("snow", WISPS)
	wisps.material_override.set_shader_parameter("fast", 0.35)
	add_child(wisps)
	_add_steam(lap, road)


## Steam along both banks wherever the acid is the road.
func _add_steam(lap: TrackLayout, road: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var spots := PackedVector3Array()
	for one: TrackLayout in lap.roads():
		for i in int(one.length / STEAM_STEP):
			var s := i * STEAM_STEP
			if not one.piece_at(s).get("ground", false):
				continue
			for side: float in [-1.0, 1.0]:
				var at := one.point(s + rng.randf() * STEAM_STEP, side * rng.randf_range(STEAM_BESIDE.x, STEAM_BESIDE.y), 0.0)
				var own := one.point(s, 0.0, 0.0)
				var free := true
				for spot in road:
					if Vector2(spot.x - at.x, spot.z - at.z).length_squared() < STEAM_CLEAR * STEAM_CLEAR and Vector2(spot.x - own.x, spot.z - own.z).length_squared() > 130.0 * 130.0:
						free = false
						break
				if not free:
					continue
				# The land comes up to such a road.
				at.y = maxf(lap.ground.call(at.x, at.z) if lap.ground.is_valid() else -INF, at.y + 5.0)
				spots.append(at)
	if spots.is_empty():
		return
	var places: Array[Transform3D] = []
	var looks: Array[Color] = []
	for spot in spots:
		places.append(Transform3D(Basis(), spot))
		looks.append(Color(rng.randf(), rng.randf(), 0.0))
	var paint := ShaderMaterial.new()
	paint.shader = STEAM
	paint.render_priority = -15
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, QuadMesh.new(), places, [], looks)
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(node)


## Gives what was added last its colors.
func _dye(looks: Dictionary) -> void:
	var paint: ShaderMaterial = get_child(-1).material_override
	for what: String in looks:
		paint.set_shader_parameter(what, looks[what])


## One cloud after the other on its way up out of each mountain and chimney, see the shader.
func _add_fumes(lap: TrackLayout, sun: Vector3) -> void:
	# Where each begins, how high it rises, and how many clouds it has.
	var from: Array[Transform3D] = []
	var many := PackedInt32Array()
	for one in lap.pools():
		var low: float = lap.ground.call(one.at.x, one.at.y) if lap.ground.is_valid() else -40.0
		from.append(Transform3D(Basis.from_scale(Vector3.ONE * RISE.x * one.big), Vector3(one.at.x, low + AcidPools.HIGH * one.big, one.at.y)))
		many.append(CLOUDS.x)
	for land: Scenery in scene.find_children("*", "Scenery", true, false):
		for node: GeometryInstance3D in land.find_children("*", "MeshInstance3D", true, false):
			if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				_shadowless.append(node)
		for one in land.props:
			if one.model.get_slice("/", 1) in UNDER_IT and one.node not in _shadowless:
				_shadowless.append(one.node)
			if one.model.get_slice("/", 1) == STACKS and not one.gone:
				from.append(Transform3D(Basis.from_scale(Vector3.ONE * RISE.y * one.at.basis.get_scale().y), one.at * _mouth(one.node.multimesh.mesh)))
				many.append(CLOUDS.y)
	if from.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cloud := _cloud(rng)
	var places: Array[Transform3D] = []
	var looks: Array[Color] = []
	for i in from.size():
		var begun := rng.randf()
		for k in many[i]:
			places.append(from[i])
			looks.append(Color(fposmod(begun + (k + rng.randf_range(-0.3, 0.3)) / many[i], 1.0), rng.randf(), rng.randf(), 1.0 if many[i] == CLOUDS.x else 0.0))
	var paint := ShaderMaterial.new()
	paint.shader = FUMES
	paint.set_shader_parameter("wind", way_to(WIND))
	paint.set_shader_parameter("sun", sun)
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, cloud, places, [], looks)
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(node)


## The land and the low things on it throw no shadows while the gas lies there.
func _shade(yes: bool) -> void:
	for node in _shadowless:
		if is_instance_valid(node):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if yes else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The land may stay when the weather goes, as in the track editor.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_shade(true)


func show_sky(there: float, _sky: ProceduralSkyMaterial, mist: Color) -> void:
	_shade(there <= 0.0)
	for node: GeometryInstance3D in get_children():
		node.material_override.set_shader_parameter("there", there)
		node.material_override.set_shader_parameter("mist", mist)


## The highest place of a model, where its smoke comes out. Its corners are only looked at once, as they
## have to be fetched back from the graphics card.
static func _mouth(mesh: Mesh) -> Vector3:
	_mouths_lock.lock()
	var known: Vector3 = _mouths.get(mesh, Vector3.INF)
	_mouths_lock.unlock()
	if known != Vector3.INF:
		return known
	var top := Vector3(0.0, -INF, 0.0)
	for i in mesh.get_surface_count():
		for spot: Vector3 in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if spot.y > top.y:
				top = spot
	top *= Vector3(1.0, 0.97, 1.0)
	_mouths_lock.lock()
	_mouths[mesh] = top
	_mouths_lock.unlock()
	return top


## One cloud, as large as 1, with flat faces and a few lumps.
static func _cloud(rng: RandomNumberGenerator) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SplitSky._ball()
	for lump: Vector4 in [Vector4(0, 0, 0, 0.9), Vector4(0.6, 0.3, 0.1, 0.55)]:
		var bumps := Vector3(rng.randf(), rng.randf(), rng.randf()) * 9.0
		for i in range(0, ball.size(), 3):
			var corners: Array[Vector3] = []
			for k in 3:
				var spot := ball[i + k]
				corners.append(Vector3(lump.x, lump.y, lump.z) + spot * lump.w * (1.0 + 0.16 * sin(spot.x * 3.0 + bumps.x) * sin(spot.y * 3.0 + bumps.y)))
			var out := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
			if out.dot(ball[i]) < 0.0:
				out = -out
				corners = [corners[0], corners[2], corners[1]]
			to.set_normal(out)
			for spot in corners:
				to.add_vertex(spot)
	return to.commit()
