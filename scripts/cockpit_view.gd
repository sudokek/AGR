class_name CockpitView
## What a pilot sees around them from their seat. The ships have no insides yet, so this is a plain
## stand-in for the opening: the window frame, a low dashboard and the ship's own nose.
## Once there are real insides, make() gives back the one of that ship instead, and eyes() where its
## pilot's eyes are.

const DARK := Color("15161b")
const TRIM := Color("ff2e88")
## The canopy that is looked out of, which is taken off the ship (m).
const CANOPY := AABB(Vector3(-0.56, 0.43, -2.42), Vector3(1.12, 0.6, 3.5))


static func eyes(_id: String) -> Vector3:
	return Vector3(0.0, 0.98, -0.5)


## The inside of a ship, in the ship's own space.
static func make(_id: String) -> Node3D:
	var room := Node3D.new()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = DARK
	dark.roughness = 0.55
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	# What is under the glass, so that nobody looks through the ship.
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color("4a4f5d")
	hull.roughness = 0.45
	hull.metallic = 0.3
	_plate(room, hull, [Vector3(-0.2, 0.415, -2.44), Vector3(0.2, 0.415, -2.44), Vector3(0.54, 0.47, -1.62), Vector3(-0.54, 0.47, -1.62)])
	_plate(room, hull, [Vector3(-0.54, 0.47, -1.62), Vector3(0.54, 0.47, -1.62), Vector3(0.56, 0.45, 0.9), Vector3(-0.56, 0.45, 0.9)])
	# The light of the window's edge on the nose, so that it can be seen at night.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.0, -3.2)
	lamp.light_color = Color("dcd6ea")
	lamp.light_energy = 1.7
	lamp.omni_range = 6.0
	lamp.light_specular = 0.2
	room.add_child(lamp)
	# The dashboard, higher in the middle.
	var lip := [Vector3(-0.60, 0.47, -1.02), Vector3(-0.34, 0.505, -1.24), Vector3(0.34, 0.505, -1.24), Vector3(0.60, 0.47, -1.02)]
	for i in 3:
		var a: Vector3 = lip[i]
		var b: Vector3 = lip[i + 1]
		_plate(room, dark, [a, b, b + Vector3(0, -0.22, 0.17), a + Vector3(0, -0.22, 0.17)])
		_bar(room, dark, a, b, 0.032)
		_bar(room, _glow(TRIM, 1.3), a + Vector3(0, 0.004, 0.018), b + Vector3(0, 0.004, 0.018), 0.006)
	# Its screens: how fast, the road ahead, and how the ship is.
	for x: float in [-0.22, 0.0, 0.22]:
		var wide := 0.09 if x else 0.10
		var top := Vector3(x, 0.472, -1.205)
		var down := Vector3(0, -0.095, 0.0735)
		_plate(room, _glow(Color("1a0b16"), 1.0), [top + Vector3(-wide, 0, 0), top + Vector3(wide, 0, 0), top + Vector3(wide, 0, 0) + down, top + Vector3(-wide, 0, 0) + down])
		for k in 5:
			var from := top + down * (0.16 + k * 0.17) + Vector3(-wide * 0.82, 0.004, 0.006)
			var length: float = wide * 1.64 * [0.92, 0.55, 0.74, 0.38, 0.66][(k + int(x * 8.0) + 5) % 5]
			_bar(room, _glow(TRIM if k % 2 == 0 else Color("ff9ad0"), 1.6), from, from + Vector3(length, 0, 0), 0.006)
	# The frame of the window.
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(0.62 * side, 0.42, -1.72)
		var knee := Vector3(0.74 * side, 1.02, -1.36)
		var head := Vector3(0.52 * side, 1.42, -1.16)
		_bar(room, dark, foot, knee, 0.042)
		_bar(room, dark, knee, head, 0.042)
		_bar(room, _glow(TRIM, 0.5), foot + Vector3(-0.022 * side, 0, 0.022), knee + Vector3(-0.022 * side, 0, 0.022), 0.005)
		_bar(room, dark, knee, Vector3(0.86 * side, 0.97, -0.3), 0.036)
		_bar(room, dark, head, Vector3(0.54 * side, 1.46, -0.2), 0.036)
	_bar(room, dark, Vector3(-0.52, 1.42, -1.16), Vector3(0.52, 1.42, -1.16), 0.042)
	return room


## The ship's mesh without the canopy, or only the canopy.
static func opened(mesh: Mesh, only_canopy := false) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX]:
		order = arrays[Mesh.ARRAY_INDEX]
	else:
		order = PackedInt32Array(range(points.size()))
	var kept := PackedInt32Array()
	for i in range(0, order.size(), 3):
		if only_canopy == CANOPY.has_point((points[order[i]] + points[order[i + 1]] + points[order[i + 2]]) / 3.0):
			kept.append_array(order.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


static func _glow(color: Color, strength: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(color.r * strength, color.g * strength, color.b * strength)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


static func _bar(room: Node3D, paint: Material, a: Vector3, b: Vector3, thick: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(thick, thick, a.distance_to(b) + thick * 0.6)
	var one := MeshInstance3D.new()
	one.mesh = box
	one.material_override = paint
	one.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT), (a + b) * 0.5)
	room.add_child(one)


static func _plate(room: Node3D, paint: Material, corners: Array) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(corners[k])
	tool.generate_normals()
	var one := MeshInstance3D.new()
	one.mesh = tool.commit()
	one.material_override = paint
	room.add_child(one)
