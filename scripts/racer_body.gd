class_name RacerBody
## The racers from the neck down: the shapes of PilotBody, made broader, rounder or leaner as
## RacerLooks.BUILDS says, and what they have around their necks.

static var _bones := {}


static func build(racer: String, what: String) -> float:
	return float((RacerLooks.BUILDS.get(racer, {}) as Dictionary).get(what, 0.0 if what == "belly" else 1.0))


## Where their joints are, moved along with how broad they are.
static func bones(racer: String) -> PilotBody.Bones:
	if _bones.has(racer):
		return _bones[racer]
	var from := PilotBody.bones(RacerLooks.is_woman(racer))
	var made := PilotBody.Bones.new()
	for key: String in ["woman", "hip", "hip_side", "thigh", "shin", "ankle", "waist", "shoulder", "neck", "throat", "arm", "forearm", "head", "hand", "side"]:
		made.set(key, from.get(key))
	made.shoulder.x = from.shoulder.x * build(racer, "wide") + 0.03 * (build(racer, "arm") - 1.0)
	made.hip_side = from.hip_side * build(racer, "hips")
	made.head = from.head * build(racer, "head")
	made.side = absf(_trunk(racer, Vector3(from.side, -0.06, 0.0)).x)
	made.front = absf(_trunk(racer, Vector3(0.0, 0.12, -0.12)).z) - 0.12
	_bones[racer] = made
	return made


## Where a point of the trunk goes, by how high it is over the waist.
static func _trunk(racer: String, at: Vector3) -> Vector3:
	var up := smoothstep(-0.14, 0.12, at.y)
	var wide := lerpf(build(racer, "hips"), build(racer, "wide"), up)
	var deep := lerpf(lerpf(1.0, build(racer, "deep"), 0.6), build(racer, "deep"), up)
	var belly := build(racer, "belly") * exp(-pow((at.y - 0.03) / 0.15, 2.0))
	return Vector3(at.x * wide * (1.0 + belly * 0.5), at.y, at.z * deep * (1.0 + belly * (1.35 if at.z < 0.0 else 0.3)))


## The same for the chest, whose collar goes by the neck.
static func on_chest(racer: String, at: Vector3) -> Vector3:
	var from := PilotBody.bones(RacerLooks.is_woman(racer)).neck.y
	var collar := smoothstep(from - 0.075, from - 0.01, at.y) * (1.0 - smoothstep(0.10, 0.145, absf(at.x)))
	var neck := build(racer, "neck")
	return _trunk(racer, at).lerp(Vector3(at.x * neck, at.y, at.z * neck), collar)


static func _moved(racer: String, piece: PilotBody.Piece, at: Vector3) -> Vector3:
	var thick := 1.0
	match piece:
		PilotBody.Piece.CHEST:
			return on_chest(racer, at)
		PilotBody.Piece.HIPS:
			var waist := PilotBody.bones(RacerLooks.is_woman(racer)).waist
			return _trunk(racer, at - Vector3(0, waist, 0)) + Vector3(0, waist, 0)
		PilotBody.Piece.ARM_L, PilotBody.Piece.ARM_R, PilotBody.Piece.FOREARM_L, PilotBody.Piece.FOREARM_R:
			thick = build(racer, "arm")
		PilotBody.Piece.THIGH_L, PilotBody.Piece.THIGH_R, PilotBody.Piece.SHIN_L, PilotBody.Piece.SHIN_R:
			thick = build(racer, "leg")
		PilotBody.Piece.BOOT_L, PilotBody.Piece.BOOT_R:
			return Vector3(at.x * lerpf(1.0, build(racer, "leg"), 0.6), at.y, at.z)
		PilotBody.Piece.NECK, PilotBody.Piece.COVERED_NECK:
			thick = build(racer, "neck")
		_:
			return at * lerpf(1.0, build(racer, "arm"), 0.5)
	return Vector3(at.x * thick, at.y, at.z * thick)


## All pieces of their body in their colors, by PilotBody.Piece.
static func dressed(racer: String, who: Dictionary) -> Array[ArrayMesh]:
	PilotBody.make_ahead()
	var woman := RacerLooks.is_woman(racer)
	var tones := PackedColorArray()
	for part: String in ["suit", "second", "trim", "gloves", "boots", "skin", "", "neck", "sleeves", "metal"]:
		var color: Color = who[part] if part != "" else PilotBody.SOLE
		tones.append(color)
	var made: Array[ArrayMesh] = []
	var shapes: Array = PilotBody._shapes(woman, false)
	for piece: PilotBody.Piece in shapes.size():
		var arrays: Array = shapes[piece]
		if piece == PilotBody.Piece.NECK:
			arrays = PilotBody._arrays(_neck(woman))
		arrays = _bent(racer, piece, arrays)
		if piece == PilotBody.Piece.CHEST:
			var kit := HeadKit.new()
			worn(kit, racer)
			if not kit._points.is_empty():
				# In the numbers of PilotBody.Tone as well, with tones of its own after those.
				var numbers := PackedColorArray()
				for color in kit._colors:
					var number := tones.rfind(color)
					if number < PilotBody.Tone.size():
						number = tones.size()
						tones.append(color)
					numbers.append(Color(number, 1.0, 0.0))
				arrays[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX] + kit._points
				arrays[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL] + kit._normals
				arrays[Mesh.ARRAY_COLOR] = arrays[Mesh.ARRAY_COLOR] + numbers
				arrays[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV] + kit._looks
		made.append(PilotBody._painted(arrays, tones))
	return made


## A piece with every point moved. The normals follow from where two points beside it go.
static func _bent(racer: String, piece: PilotBody.Piece, arrays: Array) -> Array:
	var points: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var ways: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	for i in points.size():
		var at := points[i]
		var out := ways[i]
		var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized() * 0.001
		var up := side.cross(out).normalized() * 0.001
		var there := _moved(racer, piece, at)
		var way := (_moved(racer, piece, at + side) - there).cross(_moved(racer, piece, at + up) - there).normalized()
		points[i] = there
		ways[i] = way if way.dot(out) > 0.0 else -way
	var made := arrays.duplicate()
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = ways
	return made


## A bare neck with the dark undersuit around the lower half.
static func _neck(woman: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var wide := 0.043 if woman else 0.06
	var long := PilotBody.bones(woman).throat
	var under := PilotBody.tone(PilotBody.Tone.NECK)
	PilotBody.skin(kit, [PilotBody.ring(Vector3(0, long * 0.1, 0.002), wide * 1.02, wide, wide * 1.04, 10), PilotBody.ring(Vector3(0, long + 0.05, -0.006), wide * 0.98, wide * 0.92, wide * 1.05, 10)], PilotBody.all_in(PilotBody.tone(PilotBody.Tone.SKIN)), PilotBody.CLOTH, 0.8)
	PilotBody.skin(kit, [PilotBody.ring(Vector3(0, -0.05, 0.006), wide * 1.30, wide * 1.18, wide * 1.18, 10), PilotBody.ring(Vector3(0, long * 0.42, 0), wide * 1.13, wide * 1.13, wide * 1.13, 10), PilotBody.ring(Vector3(0, long * 0.44, 0), wide * 1.0, wide * 0.98, wide * 1.0, 10)], PilotBody.all_in(under), PilotBody.CLOTH, 0.5)
	return kit


# --- Around their necks ---

## What hangs around somebody's neck, in the space of the chest.
static func worn(kit: HeadKit, racer: String) -> void:
	match racer:
		"fenrir_01":
			_chain(kit, _loop(racer, 0.300, 0.010), 0.0300, 0.0215, 0.0062, Color("8f9096"), Color("5c5d66"))
		"yaksha_01":
			var gold := Color("f0c040")
			_chain(kit, _loop(racer, 0.262, 0.008), 0.0215, 0.0115, 0.0046, gold, Color("b98028"))
			for i in 4:
				var x := (i - 1.5) * 0.030
				_key(kit, on_chest(racer, _front(x, 0.262 + absf(x) * 0.30, 0.014)), 0.066 + 0.014 * (i % 2), gold.darkened(0.10 * (i % 2)), (i - 1.5) * 0.16)
		_:
			RacerMore.worn(kit, racer)


## A spot on the front of a man's chest before it is bent.
static func _front(x: float, y: float, lift: float) -> Vector3:
	var table := PilotBody.MAN_CHEST
	var k := 0
	while k < table.size() - 2 and float(table[k + 1][0]) < y:
		k += 1
	var t := inverse_lerp(float(table[k][0]), float(table[k + 1][0]), y)
	var wide := lerpf(table[k][1], table[k + 1][1], t)
	var deep := lerpf(table[k][2], table[k + 1][2], t)
	return Vector3(x, y, -deep * pow(maxf(1.0 - pow(absf(x) / wide, 2.25), 0.0), 1.0 / 2.25) - lift)


## All round the collar and down in front to a height.
static func _loop(racer: String, low: float, lift: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	for x: float in [0.0, 0.052, 0.096]:
		path.append(on_chest(racer, _front(x, lerpf(low, 0.385, pow(x / 0.105, 1.7)), lift)))
	path.append(on_chest(racer, Vector3(0.121, 0.404 + lift, -0.040)))
	path.append(on_chest(racer, Vector3(0.121, 0.414 + lift, 0.030)))
	path.append(on_chest(racer, Vector3(0.080, 0.410 + lift, 0.088)))
	path.append(on_chest(racer, Vector3(0.0, 0.404 + lift, 0.100 + lift)))
	for i in range(path.size() - 2, -1, -1):
		path.append(path[i] * Vector3(-1, 1, 1))
	return path


## Links along a path, every other one on its edge.
static func _chain(kit: HeadKit, path: PackedVector3Array, long: float, wide: float, thick: float, color: Color, dark: Color) -> void:
	var line := HeadKit.smooth(path, 8)
	var gone := 0.0
	var next := 0.0
	var number := 0
	for i in line.size() - 1:
		var step := line[i].distance_to(line[i + 1])
		while next <= gone + step:
			var at := line[i].lerp(line[i + 1], (next - gone) / step)
			var along := (line[i + 1] - line[i]).normalized()
			var out := Vector3(at.x, 0.05, at.z).normalized()
			var side := along.cross(out).normalized()
			if number % 2 == 0:
				for way: float in [-1.0, 1.0]:
					kit.bar(at - along * long * 0.5 + side * way * wide * 0.36, at + along * long * 0.5 + side * way * wide * 0.36, thick, color, HeadKit.METAL)
					kit.bar(at + along * way * long * 0.44 - side * wide * 0.36, at + along * way * long * 0.44 + side * wide * 0.36, thick, color, HeadKit.METAL)
			else:
				kit.bar(at - along * long * 0.46, at + along * long * 0.46, thick * 1.1, dark, HeadKit.METAL)
			next += long * 0.72
			number += 1
		gone += step


static func _key(kit: HeadKit, at: Vector3, long: float, color: Color, lean: float) -> void:
	var down := Vector3(sin(lean), -cos(lean), -0.10).normalized()
	var side := down.cross(Vector3.BACK).normalized()
	var middle := at + down * 0.013
	var last := middle + side * 0.011
	for i in range(1, 9):
		var a := TAU * i / 8.0
		var next := middle + (side * cos(a) + down * sin(a)) * 0.011
		kit.bar(last, next, 0.0055, color, HeadKit.METAL)
		last = next
	var from := middle + down * 0.010
	kit.bar(from, from + down * long, 0.0065, color, HeadKit.METAL)
	for part: float in [0.72, 0.95]:
		kit.bar(from + down * long * part, from + down * long * part + side * 0.015, 0.0065, color, HeadKit.METAL)
