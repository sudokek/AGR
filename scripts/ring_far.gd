class_name RingFar
## The road of the ring world as it is seen from the other side of the ring, fourteen kilometres
## up: a line of light along it that keeps some width however far it is, with pulses that run
## the way of the lap. Close by there is nothing of it, the road is as it is.

const LINE := preload("res://shaders/ring_far.gdshader")
const STEP := 60.0


static func add(ring: RingWorld) -> void:
	var road := ring.layout
	var count := int(road.length / STEP)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in count + 1:
		var s := road.length * i / count
		var frame := road.frame_at(fposmod(s, road.length))
		var up := road.up_at(frame.origin)
		for side: float in [-1.0, 1.0]:
			verts.append(road.point(fposmod(s, road.length), 0.0, 0.0) + up * 4.0)
			# Which way it widens.
			normals.append(frame.basis.x * side)
			uvs.append(Vector2(side, s))
	for i in count:
		# None over the gap of a jump, where there is no road.
		if ring._no_road((i + 0.5) * road.length / count):
			continue
		var a := i * 2
		indices.append_array([a, a + 1, a + 2, a + 3, a + 2, a + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ToCard.sent_arrays(arrays)
	var paint := ShaderMaterial.new()
	paint.shader = LINE
	paint.set_shader_parameter("lap", road.length)
	paint.set_shader_parameter("radius", ring.radius)
	paint.set_shader_parameter("star", RingWorld.STAR)
	paint.set_shader_parameter("middle", ring.middle)
	paint.set_shader_parameter("planet", 1.0 / RingPlanet.RING)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 200.0
	ring.add_child(node)
