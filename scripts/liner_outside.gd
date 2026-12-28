class_name LinerOutside
extends Node3D
## What is outside the cruise liner (Liner): the stars, the glass of the bow window, and civilian
## ships that pass by. Their road runs right under the windows in the floor and up past the bow,
## with buoys along it, and another one crosses farther out in front of the planet.

const SKY_SHADER := preload("res://shaders/liner_sky.gdshader")
const SHIP_SHADER := preload("res://shaders/liner_ship.gdshader")
const BIG := "res://assets/scenery/garage_liners.glb"
## How far under the drum's floor that road is, and how far its two lanes are apart (m).
const UNDER := 92.0
const LANES := 34.0
## Ships in each lane round the liner. It is a road, not a highway.
const EACH := 13
const HULLS: Array[Color] = [Color("f3efe6"), Color("cfe0ea"), Color("f2b63c"), Color("e8604c"), Color("7fc4bd"), Color("d9d4c8")]
const AMBER := Color("ffb45a")
const FLAME := Color("8fe6ff")

var _in: Liner
var _rng := RandomNumberGenerator.new()


func build(liner: Liner, windows: Array[Dictionary]) -> void:
	_in = liner
	_rng.seed = 21
	_add_sky()
	_add_pane()
	_add_ships(windows)


## All round the bow, as far as anybody can see through a window.
func _add_sky() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SKY_SHADER
	paint.set_shader_parameter("radius", _in.radius)
	paint.set_shader_parameter("turning", Liner.TURNING)
	paint.set_shader_parameter("planet_z", _in.to_z + 900.0)
	var verts := PackedVector3Array()
	var from := _in.to_z - 1900.0
	var end := _in.to_z + 2600.0
	var far := 2600.0
	for i in 32:
		var a := Vector2.from_angle(TAU * i / 32.0) * far
		var b := Vector2.from_angle(TAU * (i + 1) / 32.0) * far
		var up := Vector3(0.0, _in.radius, 0.0)
		var p: Array[Vector3] = [Vector3(a.x, a.y, from) + up, Vector3(b.x, b.y, from) + up, Vector3(b.x, b.y, end) + up, Vector3(a.x, a.y, end) + up, Vector3(0.0, 0.0, end) + up]
		verts.append_array([p[0], p[1], p[2], p[0], p[2], p[3], p[3], p[2], p[4]])
	_show(verts, PackedVector3Array(), PackedVector2Array(), paint)


## One large pane in the bow window. Its frames are part of the ship.
func _add_pane() -> void:
	var glass := Track.glass_paint()
	glass.set_shader_parameter("rims", 0.0)
	glass.set_shader_parameter("apart", 620.0)
	glass.set_shader_parameter("shine", 0.07)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in 72:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 72.0), Vector2.from_angle(TAU * (i + 1) / 72.0)]:
			var at := corner * (_in.radius - 4.0)
			verts.append(Vector3(at.x, at.y + _in.radius, _in.to_z))
			normals.append(Vector3.FORWARD)
			uvs.append(at)
	_show(verts, normals, uvs, glass)


func _show(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, paint: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if normals:
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


# --- The ships ---

func _add_ships(windows: Array[Dictionary]) -> void:
	var many := {}
	var kinds: Array[String] = ["taxi", "ferry", "taxi", "yacht", "hauler", "taxi", "van", "yacht", "ferry"]
	var rings: Array[Vector2] = [Vector2(_in.radius - 105.0, _in.to_z + 85.0)]
	for one in windows:
		if one.road:
			rings.append(Vector2(_in.radius + UNDER, one.z))
	for ring in rings:
		for way: float in [-1.0, 1.0]:
			for i in EACH:
				var what := kinds[(i * 2 + int(way > 0.0)) % kinds.size()]
				# Straight below the middle, its nose along the ring. The rest is up to the shader.
				var at := Vector3(0.0, _in.radius - ring.x + _rng.randf_range(-5.0, 5.0), ring.y + way * LANES * 0.5)
				_put(many, what, Transform3D(Basis(Vector3.UP, -PI * 0.5 * way), at), _coat(what), Color(0.0, 0.0, (i + _rng.randf_range(-0.28, 0.28)) / EACH, way * _rng.randf_range(0.075, 0.1)))
		for i in 72:
			for off: float in [-LANES, LANES]:
				_put(many, "buoy", Transform3D(Basis(), Vector3(0.0, _in.radius - ring.x, ring.y + off)), AMBER if off < 0.0 else FLAME, Color(0.0, 0.0, i / 72.0, 0.0))
	# The road farther out stays with the stars, so it goes round with them.
	for way: float in [-1.0, 1.0]:
		for i in 9:
			var what := kinds[(i * 4 + 1 + int(way > 0.0)) % kinds.size()]
			var at := Vector3(0.0, _in.radius - 250.0 + way * 30.0 + _rng.randf_range(-8.0, 8.0), _in.to_z + 330.0)
			_put(many, what, Transform3D(Basis(Vector3.UP, -PI * 0.5 * way), at), _coat(what), Color((i + _rng.randf_range(-0.3, 0.3)) / 9.0, _rng.randf_range(70.0, 95.0), 0.0, -Liner.TURNING))
	for what: String in many:
		_send(_model(what), many[what], Vector3.FORWARD)
	# Another cruise liner, on its own slow way.
	var other := {}
	_put(other, "liner", Transform3D(Basis(Vector3.UP, 0.35).scaled(Vector3.ONE * 3.2), Vector3(0.0, _in.radius + 330.0, _in.to_z + 950.0)), Color.WHITE, Color(0.5, 14.0, 0.0, -Liner.TURNING))
	_send(GarageTransportSpace._models(BIG).liner, other.liner, Vector3.RIGHT)


func _coat(what: String) -> Color:
	# The containers of a hauler have colors of their own.
	return Color("ffc531") if what == "taxi" else HULLS[0] if what == "hauler" else HULLS[_rng.randi() % HULLS.size()]


func _put(many: Dictionary, what: String, place: Transform3D, color: Color, custom: Color) -> void:
	var list: Array = many.get_or_add(what, [[], [], []])
	list[0].append(place)
	list[1].append(color.srgb_to_linear())
	list[2].append(custom)


func _send(mesh: Mesh, list: Array, nose: Vector3) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SHIP_SHADER
	paint.set_shader_parameter("radius", _in.radius)
	paint.set_shader_parameter("nose", nose)
	var node := MultiMeshInstance3D.new()
	ToCard.place(node, mesh, list[0], list[1], list[2])
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They fly a long way from where they are put.
	node.custom_aabb = AABB(Vector3(-3200.0, _in.radius - 3200.0, _in.to_z - 700.0), Vector3(6400.0, 6400.0, 2600.0))
	add_child(node)


## Each at its true size, the nose towards -Z. A white part takes the color of the ship.
static func _model(what: String) -> ArrayMesh:
	var dark := Color("26364a")
	var grey := Color("8d98a5")
	match what:
		"taxi":
			# 12 m, for four.
			return Life._model([[Vector3(0, 0, 1.5), Vector2(4.4, 2.4), Vector2(4.6, 2.6), 6.0], [Vector3(0, -0.2, -4.0), Vector2(4.6, 2.2), Vector2(2.4, 0.9), 5.0], [Vector3(0, 1.5, 0.4), Vector2(3.2, 1.2), Vector2(2.6, 0.3), 5.6, 1.0, dark],
					[Vector3(0, 0.1, 1.0), Vector2(4.8, 0.5), Vector2(4.8, 0.5), 5.4, 1.0, dark], [Vector3(0, 2.4, 1.6), Vector2(1.8, 0.6), Vector2(1.8, 0.6), 0.8, 0.2, Color.WHITE],
					[Vector3(-2.9, -0.4, 3.0), Vector2(1.5, 1.5), Vector2(1.7, 1.7), 5.0, 1.0, grey], [Vector3(2.9, -0.4, 3.0), Vector2(1.5, 1.5), Vector2(1.7, 1.7), 5.0, 1.0, grey],
					[Vector3(-2.9, -0.4, 7.4), Vector2(0.2, 0.2), Vector2(1.2, 1.2), 3.8, 0.05, Color.WHITE], [Vector3(2.9, -0.4, 7.4), Vector2(0.2, 0.2), Vector2(1.2, 1.2), 3.8, 0.05, Color.WHITE]])
		"van":
			return Life._model([[Vector3(0, 0, 1), Vector2(7, 6.4), Vector2(7, 6.4), 16.0], [Vector3(0, -0.6, -9.6), Vector2(7, 5.2), Vector2(4.6, 2.2), 5.2], [Vector3(0, 1.8, -8.6), Vector2(6.2, 2.4), Vector2(4.6, 0.6), 4.6, 1.0, dark],
					[Vector3(0, 0.4, 1), Vector2(7.3, 1.4), Vector2(7.3, 1.4), 15.0, 1.0, Color("e8604c")], [Vector3(0, -1.0, 11.6), Vector2(1.6, 0.6), Vector2(5.4, 2.0), 5.2, 0.05, Color.WHITE]])
		"yacht":
			# 40 m, with a long bow and a swept wing.
			return Life._model([[Vector3(0, 0, 8), Vector2(8, 4), Vector2(9, 5), 20.0], [Vector3(0, 0.2, -11), Vector2(9, 5), Vector2(1.4, 0.9), 18.0], [Vector3(0, 3.2, 6), Vector2(6, 2.2), Vector2(4.6, 0.8), 15.0, 1.0, dark],
					[Vector3(0, 4.6, 9), Vector2(5, 1.4), Vector2(3.4, 0.5), 8.0], [Vector3(0, -0.8, 9), Vector2(24, 0.7), Vector2(10, 0.7), 9.0], [Vector3(-11.6, 1.2, 12), Vector2(0.6, 4.6), Vector2(0.6, 2.0), 5.0, 1.0, Color("2aa6a0")], [Vector3(11.6, 1.2, 12), Vector2(0.6, 4.6), Vector2(0.6, 2.0), 5.0, 1.0, Color("2aa6a0")],
					[Vector3(0, 0.4, 5), Vector2(9.3, 0.6), Vector2(9.3, 0.6), 18.0, 0.2, Color.WHITE], [Vector3(-2.4, 0, 21), Vector2(0.4, 0.4), Vector2(2.6, 2.0), 7.0, 0.05, Color.WHITE], [Vector3(2.4, 0, 21), Vector2(0.4, 0.4), Vector2(2.6, 2.0), 7.0, 0.05, Color.WHITE]])
		"ferry":
			# 70 m, three decks of lit windows.
			var parts := [[Vector3(0, 0, 4), Vector2(16, 14), Vector2(16, 14), 48.0], [Vector3(0, -1, -27), Vector2(16, 12), Vector2(7, 5), 14.0], [Vector3(0, 8.6, 8), Vector2(11, 3.4), Vector2(9, 2.6), 28.0], [Vector3(0, 8.4, -8.6), Vector2(9, 2.4), Vector2(7, 0.6), 5.0, 1.0, dark],
					[Vector3(0, -5.4, 4), Vector2(16.4, 2.0), Vector2(16.4, 2.0), 48.2, 1.0, Color("3f7fd0")], [Vector3(-10.6, -3, 20), Vector2(5, 5), Vector2(5.6, 5.6), 18.0, 1.0, grey], [Vector3(10.6, -3, 20), Vector2(5, 5), Vector2(5.6, 5.6), 18.0, 1.0, grey],
					[Vector3(-10.6, -3, 34), Vector2(0.6, 0.6), Vector2(4.2, 4.2), 10.0, 0.05, Color.WHITE], [Vector3(10.6, -3, 34), Vector2(0.6, 0.6), Vector2(4.2, 4.2), 10.0, 0.05, Color.WHITE]]
			for deck in 3:
				for i in 7:
					parts.append([Vector3(0, 4.4 - deck * 3.2, -16.0 + i * 6.6), Vector2(16.3, 1.3), Vector2(16.3, 1.3), 4.6, 0.2, Color.WHITE])
			return Life._model(parts)
		"hauler":
			# 150 m, containers on a long spine.
			var parts := [[Vector3(0, 0, -64), Vector2(20, 16), Vector2(11, 8), 20.0], [Vector3(0, 7, -62), Vector2(14, 6), Vector2(11, 2), 9.0, 1.0, dark], [Vector3(0, 0, 0), Vector2(6, 6), Vector2(6, 6), 120.0, 1.0, grey],
					[Vector3(0, 0, 61), Vector2(24, 18), Vector2(22, 16), 18.0], [Vector3(-7, 0, 79), Vector2(1, 1), Vector2(8, 8), 18.0, 0.05, Color.WHITE], [Vector3(7, 0, 79), Vector2(1, 1), Vector2(8, 8), 18.0, 0.05, Color.WHITE], [Vector3(0, 0, -74.4), Vector2(9, 1), Vector2(9, 1), 0.6, 0.2, Color.WHITE]]
			var goods: Array[Color] = [Color("e8604c"), Color("3f7fd0"), Color("f2b63c"), Color("5fbf7f"), Color("e7ebf0"), Color("b06ad8")]
			for i in 7:
				for side: float in [-1.0, 1.0]:
					for level: float in [-1.0, 1.0]:
						parts.append([Vector3(side * 7.4, level * 5.2, -45.0 + i * 14.6), Vector2(8.6, 9.6), Vector2(8.6, 9.6), 13.4, 1.0, goods[(i * 5 + int(side) * 2 + int(level) + 7) % 6]])
			return Life._model(parts)
	# A buoy, 5 m high.
	return Life._model([[Vector3(0, 0, 0), Vector2(1.4, 3.0), Vector2(1.4, 3.0), 1.4, 1.0, grey], [Vector3(0, 2.4, 0), Vector2(2.2, 1.8), Vector2(2.2, 1.8), 2.2, 0.0]])
