class_name PilotBody
## The shapes somebody in person (PilotFigure) is put together from: a man's body and a woman's,
## in a racing suit or in a crew's coveralls. Every piece is in the space of the joint it hangs
## on, limbs hang down along -y and everything looks along -z, so a pose is only turns of joints.
## The shapes are made once, painted with numbers, and then dressed in anybody's colors.

enum Piece { HIPS, CHEST, NECK, ARM_L, ARM_R, FOREARM_L, FOREARM_R, THIGH_L, THIGH_R, SHIN_L, SHIN_R, BOOT_L, BOOT_R, HAND_L, HAND_R, GRIP_L, GRIP_R, FLAT_L, FLAT_R, COVERED_NECK, OPEN_L, OPEN_R }
enum Tone { SUIT, SECOND, TRIM, GLOVES, BOOTS, SKIN, SOLE, NECK, SLEEVES, METAL }

const CLOTH := Vector2(1.0, 0.18)
const SHELL := Vector2(1.0, 0.5)
const LEATHER := Vector2(1.0, 0.32)
const SOLE := Color("17181c")
## How much the edges between faces are rounded off: 0 is cut, 1 is a balloon.
const SOFT := 0.62

## Each ring round a body: how high, how wide to the side, to the front and to the back, and
## for some how far its middle is to the right.
const MAN_CHEST: Array[Array] = [[-0.045, 0.122, 0.086, 0.074], [0.0, 0.16, 0.115, 0.102], [0.08, 0.168, 0.121, 0.108], [0.16, 0.185, 0.132, 0.117], [0.235, 0.2, 0.141, 0.126], [0.31, 0.204, 0.134, 0.127], [0.355, 0.197, 0.11, 0.118], [0.392, 0.165, 0.09, 0.1], [0.422, 0.092, 0.072, 0.08]]
const MAN_HIPS: Array[Array] = [[-0.1, 0.022, 0.03, 0.035], [-0.07, 0.07, 0.052, 0.07], [-0.03, 0.13, 0.083, 0.104], [0.01, 0.164, 0.101, 0.119], [0.04, 0.17, 0.11, 0.121], [0.07, 0.169, 0.1145, 0.117], [0.1, 0.166, 0.1165, 0.11], [0.16, 0.161, 0.115, 0.102], [0.21, 0.138, 0.099, 0.089]]
const MAN_THIGH: Array[Array] = [[-0.47, 0.03, 0.034, 0.03], [-0.45, 0.053, 0.057, 0.052], [-0.405, 0.061, 0.065, 0.061], [-0.33, 0.068, 0.071, 0.069], [-0.2, 0.082, 0.085, 0.084], [-0.08, 0.091, 0.092, 0.096], [0.0, 0.091, 0.096, 0.102, -0.002], [0.05, 0.084, 0.095, 0.098, -0.009], [0.095, 0.066, 0.078, 0.066, -0.022], [0.125, 0.036, 0.042, 0.042, -0.03]]
const MAN_SHIN: Array[Array] = [[-0.4, 0.04, 0.041, 0.044], [-0.3, 0.043, 0.043, 0.048], [-0.21, 0.051, 0.047, 0.062], [-0.13, 0.058, 0.052, 0.073], [-0.06, 0.058, 0.057, 0.066], [0.0, 0.059, 0.062, 0.058], [0.035, 0.04, 0.045, 0.04]]
const MAN_ARM: Array[Array] = [[-0.312, 0.028, 0.028, 0.03], [-0.29, 0.046, 0.045, 0.047], [-0.23, 0.05, 0.051, 0.05], [-0.14, 0.057, 0.061, 0.058], [-0.06, 0.067, 0.066, 0.066], [0.0, 0.068, 0.067, 0.067], [0.04, 0.053, 0.052, 0.052], [0.058, 0.03, 0.03, 0.03]]
const MAN_FOREARM: Array[Array] = [[-0.265, 0.032, 0.033, 0.033], [-0.2, 0.038, 0.039, 0.039], [-0.12, 0.047, 0.046, 0.047], [-0.05, 0.051, 0.05, 0.05], [0.0, 0.046, 0.046, 0.046], [0.028, 0.028, 0.028, 0.028]]
const WOMAN_CHEST: Array[Array] = [[-0.04, 0.09, 0.066, 0.058], [0.0, 0.116, 0.084, 0.079], [0.05, 0.121, 0.088, 0.083], [0.1, 0.132, 0.093, 0.088], [0.135, 0.14, 0.096, 0.091], [0.165, 0.145, 0.098, 0.093], [0.2, 0.149, 0.099, 0.095], [0.235, 0.151, 0.097, 0.096], [0.28, 0.146, 0.09, 0.093], [0.315, 0.133, 0.079, 0.086], [0.343, 0.104, 0.066, 0.074], [0.365, 0.06, 0.053, 0.06]]
const WOMAN_HIPS: Array[Array] = [[-0.095, 0.02, 0.026, 0.034], [-0.066, 0.07, 0.046, 0.072], [-0.028, 0.135, 0.076, 0.108], [0.005, 0.17, 0.093, 0.122], [0.035, 0.174, 0.1, 0.12], [0.07, 0.158, 0.0985, 0.108], [0.115, 0.134, 0.091, 0.089], [0.16, 0.117, 0.084, 0.079], [0.205, 0.1, 0.075, 0.07]]
const WOMAN_THIGH: Array[Array] = [[-0.44, 0.024, 0.028, 0.024], [-0.42, 0.042, 0.046, 0.041], [-0.38, 0.049, 0.053, 0.048], [-0.3, 0.057, 0.06, 0.057], [-0.18, 0.074, 0.075, 0.076], [-0.06, 0.089, 0.085, 0.094], [0.0, 0.091, 0.087, 0.105, -0.003], [0.045, 0.08, 0.084, 0.098, -0.013], [0.085, 0.056, 0.068, 0.062, -0.032], [0.112, 0.03, 0.036, 0.04, -0.04]]
const WOMAN_SHIN: Array[Array] = [[-0.385, 0.031, 0.033, 0.035], [-0.29, 0.034, 0.035, 0.039], [-0.2, 0.042, 0.04, 0.053], [-0.12, 0.048, 0.044, 0.062], [-0.055, 0.047, 0.047, 0.055], [0.0, 0.047, 0.051, 0.047], [0.032, 0.031, 0.036, 0.031]]
const WOMAN_ARM: Array[Array] = [[-0.284, 0.02, 0.02, 0.021], [-0.265, 0.034, 0.034, 0.035], [-0.21, 0.037, 0.038, 0.037], [-0.13, 0.043, 0.045, 0.044], [-0.05, 0.05, 0.05, 0.05], [0.0, 0.051, 0.05, 0.05], [0.032, 0.04, 0.039, 0.039], [0.047, 0.022, 0.022, 0.022]]
const WOMAN_FOREARM: Array[Array] = [[-0.243, 0.025, 0.026, 0.026], [-0.18, 0.029, 0.03, 0.03], [-0.11, 0.035, 0.035, 0.035], [-0.045, 0.038, 0.038, 0.038], [0.0, 0.035, 0.035, 0.035], [0.022, 0.02, 0.02, 0.02]]

static var _lock := Mutex.new()
## The shapes with numbers for colors, by body and dress, and the ones in somebody's colors.
static var _plain := {}
static var _dressed := {}
static var _man: Bones
static var _woman: Bones
## After how many corners the palm of an open hand ends, and how many each bar of its fingers has.
static var _palm := 0
static var _bar := 0


## Where the joints are (m). The hips' own middle is between the two hip joints.
class Bones:
	var woman := false
	var hip := 0.92
	var hip_side := 0.092
	var thigh := 0.43
	var shin := 0.4
	var ankle := 0.09
	## From the hips' middle, and from there in the chest's space.
	var waist := 0.16
	var shoulder := Vector3(0.19, 0.342, 0.004)
	var neck := Vector3(0.0, 0.405, 0.01)
	var throat := 0.055
	var arm := 0.29
	var forearm := 0.26
	var head := 1.0
	var hand := 1.0
	## Half as wide as the hips, for hands on them.
	var side := 0.172
	## How much further forward than usual the chest goes.
	var front := 0.0


static func bones(woman: bool) -> Bones:
	if _man == null:
		var her := Bones.new()
		her.woman = true
		her.hip = 0.875
		her.hip_side = 0.09
		her.thigh = 0.405
		her.shin = 0.385
		her.ankle = 0.09
		her.shoulder = Vector3(0.15, 0.298, 0.004)
		her.neck = Vector3(0.0, 0.355, 0.012)
		her.throat = 0.062
		her.arm = 0.265
		her.forearm = 0.24
		her.head = 0.95
		her.hand = 0.86
		her.side = 0.158
		_woman = her
		_man = Bones.new()
	return _woman if woman else _man


## All pieces of a body in these colors (see Tone), by Piece.
static func dressed(woman: bool, crew: bool, tones: PackedColorArray) -> Array[ArrayMesh]:
	var id := "%s %s" % ["crew" if crew else "suit", "woman" if woman else "man"]
	for tone in tones:
		id += " " + tone.to_html(false)
	_lock.lock()
	var found: Array[ArrayMesh] = []
	if _dressed.has(id):
		found = _dressed[id]
	else:
		for arrays: Array in _shapes(woman, crew):
			found.append(_painted(arrays, tones))
		_dressed[id] = found
	_lock.unlock()
	return found


## The slow part, on any thread.
static func make_ahead() -> void:
	_lock.lock()
	for i in 4:
		_shapes(i & 1 == 1, i & 2 == 2)
	_lock.unlock()


static func _shapes(woman: bool, crew: bool) -> Array:
	var id := int(woman) + 2 * int(crew)
	if not _plain.has(id):
		_plain[id] = _make(woman, crew)
	return _plain[id]


static func _painted(arrays: Array, tones: PackedColorArray) -> ArrayMesh:
	var own := arrays.duplicate()
	own[Mesh.ARRAY_COLOR] = colored(arrays[Mesh.ARRAY_COLOR], tones)
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, own)
	return made


## Somebody's colors in place of the numbers.
static func colored(numbers: PackedColorArray, tones: PackedColorArray) -> PackedColorArray:
	var colors := PackedColorArray()
	colors.resize(numbers.size())
	for i in numbers.size():
		var number := numbers[i]
		var color := tones[int(number.r)] * number.g
		color.a = 1.0
		colors[i] = color
	return colors


## The number a face is painted with until somebody wears it. `shade` makes it darker.
static func tone(what: Tone, shade := 1.0) -> Color:
	return Color(what, shade, 0.0)


# --- Skins over rings ---

## One ring around something that stands up. `square` rounds it off less: 2 is an ellipse.
static func ring(at: Vector3, wide: float, front: float, back: float, sides: int, start := 0.5, square := 2.0) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in sides:
		var turn := TAU * (i + start) / sides
		var x := sin(turn)
		var z := cos(turn)
		x = signf(x) * pow(absf(x), 2.0 / square)
		z = signf(z) * pow(absf(z), 2.0 / square)
		points.append(at + Vector3(x * wide, 0.0, -z * (front if z > 0.0 else back)))
	return points


static func rings(table: Array[Array], sides: int, start := 0.5, square := 2.0, grow := 0.0) -> Array[PackedVector3Array]:
	var made: Array[PackedVector3Array] = []
	for one: Array in table:
		var high: float = one[0]
		var wide: float = one[1]
		var front: float = one[2]
		var back: float = one[3]
		var aside: float = one[4] if one.size() > 4 else 0.0
		made.append(ring(Vector3(aside, high, 0.0), wide + grow, front + grow, back + grow, sides, start, square))
	return made


## Skin over rings of points, all going round the same way, closed at both ends. `paint` is
## called with a ring and a side and says what the face from there to the next ones is painted
## with. No face is left out for being hidden: whatever overlaps may be seen when it bends.
static func skin(kit: PlaceKit, over: Array[PackedVector3Array], paint: Callable, look := CLOTH, soft := SOFT) -> void:
	var sides := over[0].size()
	var flat: Array[PackedVector3Array] = []
	var whole := 0.0
	var smooth: Array[PackedVector3Array] = []
	for k in over.size():
		var none := PackedVector3Array()
		none.resize(sides)
		smooth.append(none)
	for k in over.size() - 1:
		var row := PackedVector3Array()
		var middle := Vector3.ZERO
		for i in sides:
			middle += (over[k][i] + over[k + 1][i]) / (sides * 2.0)
		for i in sides:
			var j := (i + 1) % sides
			var a := over[k][i]
			var c := over[k + 1][j]
			var out := (over[k + 1][i] - over[k][j]).cross(c - a)
			whole += out.dot((a + c) * 0.5 - middle)
			row.append(out)
			smooth[k][i] += out
			smooth[k][j] += out
			smooth[k + 1][i] += out
			smooth[k + 1][j] += out
		flat.append(row)
	var way := 1.0 if whole > 0.0 else -1.0
	var order := PackedInt32Array([0, 1, 2, 0, 2, 3] if way > 0.0 else [0, 2, 1, 0, 3, 2])
	for k in over.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var out := flat[k][i].normalized()
			var four: Array[Vector3] = [over[k][i], over[k][j], over[k + 1][j], over[k + 1][i]]
			var ways: Array[Vector3] = [smooth[k][i], smooth[k][j], smooth[k + 1][j], smooth[k + 1][i]]
			for c in 4:
				ways[c] = out.lerp(ways[c].normalized(), soft) * way
			_corners(kit, four, ways, order)
			var color: Color = paint.call(k, i)
			kit._add(6, color, look)
	for last: int in [0, over.size() - 1]:
		var next := 1 if last == 0 else last - 1
		var middle := Vector3.ZERO
		var from := Vector3.ZERO
		for i in sides:
			middle += over[last][i] / sides
			from += over[next][i] / sides
		var color: Color = paint.call(mini(last, over.size() - 2), 0)
		kit.face(over[last], middle - from, color, look)


static func _corners(kit: PlaceKit, four: Array[Vector3], ways: Array[Vector3], order: PackedInt32Array) -> void:
	for i in order:
		kit._points.append(kit.to * four[i])
		kit._normals.append((kit.to.basis * ways[i]).normalized())


static func all_in(color: Color) -> Callable:
	return func(_k: int, _i: int) -> Color: return color


## A thin raised line along the skin.
static func line(kit: PlaceKit, points: PackedVector3Array, wide: float, color: Color, look := SHELL) -> void:
	for i in points.size() - 1:
		kit.bar(points[i], points[i + 1], wide, color, look)


## The same shape for the other side of the body.
static func _mirrored(arrays: Array) -> Array:
	var made := arrays.duplicate()
	var points: PackedVector3Array = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ways: PackedVector3Array = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	# Seen in a mirror every face runs the wrong way round. All of a face's corners look alike
	# but for their place and their normal.
	for i in range(0, points.size(), 3):
		var point := points[i + 1]
		points[i + 1] = points[i + 2]
		points[i + 2] = point
		var way := ways[i + 1]
		ways[i + 1] = ways[i + 2]
		ways[i + 2] = way
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = ways
	return made


static func _arrays(kit: PlaceKit) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = kit._points
	arrays[Mesh.ARRAY_NORMAL] = kit._normals
	arrays[Mesh.ARRAY_COLOR] = kit._colors
	arrays[Mesh.ARRAY_TEX_UV] = kit._looks
	return arrays


# --- The pieces ---

static func _make(woman: bool, crew: bool) -> Array:
	var made := []
	made.resize(Piece.size())
	made[Piece.HIPS] = _arrays(_hips(woman, crew))
	made[Piece.CHEST] = _arrays(_chest(woman, crew))
	made[Piece.NECK] = _arrays(_neck(woman, Tone.SKIN))
	made[Piece.COVERED_NECK] = _arrays(_neck(woman, Tone.NECK))
	var pairs := {
		Piece.ARM_L: _arm(woman, crew), Piece.FOREARM_L: _forearm(woman, crew), Piece.THIGH_L: _thigh(woman, crew), Piece.SHIN_L: _shin(woman, crew),
		Piece.BOOT_L: _boot(woman, crew), Piece.HAND_L: _hand(woman, 0.32), Piece.GRIP_L: _hand(woman, 1.35), Piece.FLAT_L: _hand(woman, 0.08), Piece.OPEN_L: _open_hand(woman),
	}
	for piece: Piece in pairs:
		var right := _arrays(pairs[piece])
		made[piece] = _mirrored(right)
		made[piece + 1] = right
	return made


static func _hips(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var over := rings(WOMAN_HIPS if woman else MAN_HIPS, 16, 0.0, 2.15)
	var top := over.size() - 2
	skin(kit, over, func(k: int, i: int) -> Color:
		var m := mini(i, 15 - i)
		if m in [3, 4] and k < top and not crew:
			return tone(Tone.SECOND)
		return tone(Tone.SUIT, 0.96 if k < 2 else 1.0))
	if not crew:
		for side: int in [3, 5, 11, 13]:
			var seam := PackedVector3Array()
			for k in range(4, top + 1):
				seam.append(over[k][side])
			line(kit, seam, 0.009, tone(Tone.TRIM))
	# The belt, over the joint of the waist.
	var waist: Array = (WOMAN_HIPS if woman else MAN_HIPS)[top]
	var belt: Array[Array] = []
	for step: Array in [[-0.03, 0.002], [-0.026, 0.01], [0.012, 0.01], [0.016, 0.002]]:
		belt.append([float(waist[0]) + float(step[0]), float(waist[1]) + float(step[1]) + (0.003 if step[0] < 0.0 and woman else 0.0), float(waist[2]) + float(step[1]), float(waist[3]) + float(step[1])])
	skin(kit, rings(belt, 16, 0.0, 2.15), all_in(tone(Tone.GLOVES)), LEATHER, 0.2)
	var front := -float(waist[2]) - 0.014
	kit.box(Vector3(0, float(waist[0]) - 0.007, front), Vector3(0.05, 0.036, 0.012), tone(Tone.METAL), PlaceKit.METAL, Basis.IDENTITY, 0.005)
	if crew:
		# Something for nuts and bolts on the belt.
		kit.box(Vector3(float(waist[1]) + 0.016, float(waist[0]) - 0.05, 0.02), Vector3(0.045, 0.1, 0.1), tone(Tone.GLOVES), LEATHER, Basis(Vector3.BACK, 0.14), 0.012)
		kit.box(Vector3(float(waist[1]) + 0.022, float(waist[0]) - 0.022, 0.02), Vector3(0.05, 0.035, 0.106), tone(Tone.GLOVES, 0.8), LEATHER, Basis(Vector3.BACK, 0.14), 0.01)
	return kit


## How far a chest stands out in front, at `x` and `y` of it.
static func _bust(x: float, y: float) -> float:
	var up := y - 0.168
	var high := exp(-pow(up / (0.075 if up > 0.0 else 0.05), 2.0))
	var side := absf(x)
	return 0.036 * high * maxf(exp(-pow((side - 0.064) / 0.05, 2.0)), 0.62 if side < 0.064 else 0.0)


static func _chest(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var table := WOMAN_CHEST if woman else MAN_CHEST
	var over := rings(table, 16, 0.0, 2.25)
	if woman:
		for k in over.size():
			for i: int in [15, 0, 1, 2, 3, 13, 14]:
				var point := over[k][i]
				over[k][i] = point + Vector3(0, 0, -_bust(point.x, point.y))
	var top := over.size() - 1
	var pit := top - 3
	skin(kit, over, func(k: int, i: int) -> Color:
		var m := mini(i, 15 - i)
		var high: float = table[k][0]
		if crew:
			return tone(Tone.SECOND) if k >= pit else tone(Tone.SUIT)
		if m in [3, 4] and k < pit:
			return tone(Tone.SECOND)
		if m >= 6 and k >= pit - (3 if woman else 1) and k < top - 1:
			return tone(Tone.SECOND)
		return tone(Tone.SUIT, 0.96 if high < 0.04 else 1.0))
	var front := func(k: int, x: float) -> Vector3:
		# A spot on the front of ring k, x beside its middle.
		var i := 0
		while i < 3 and over[k][i + 1].x < absf(x):
			i += 1
		var t := inverse_lerp(over[k][i].x, over[k][i + 1].x, absf(x))
		var found := over[k][i].lerp(over[k][i + 1], t)
		return Vector3(x, found.y, found.z)
	# The zip, right up the middle.
	var zip := PackedVector3Array()
	for k in range(1, top + 1):
		zip.append(over[k][0] + Vector3(0, 0, -0.001))
	line(kit, zip, 0.011, tone(Tone.GLOVES) if crew else tone(Tone.TRIM), PlaceKit.METAL)
	kit.box(over[top - 1][0] + Vector3(0, -0.02, -0.008), Vector3(0.013, 0.03, 0.007), tone(Tone.METAL), PlaceKit.METAL, Basis(Vector3.RIGHT, 0.5))
	if crew:
		_coverall(kit, woman, over, table, front, pit)
	else:
		for side: float in [-1.0, 1.0]:
			# From the collar over the chest to the waist, and along the panel under the arm.
			var seam := PackedVector3Array()
			var edge := PackedVector3Array()
			var behind := PackedVector3Array()
			for k in range(1, top + 1):
				var high := float(table[k][0]) / float(table[top][0])
				var x := lerpf(0.055 if woman else 0.082, 0.046 if woman else 0.062, high) + sin(high * PI) * (0.05 if woman else 0.055)
				seam.append(front.call(k, side * minf(x, over[k][3].x)))
				if k <= pit:
					edge.append(over[k][3 if side > 0.0 else 13])
					behind.append(over[k][5 if side > 0.0 else 11])
			line(kit, seam, 0.009, tone(Tone.TRIM))
			line(kit, edge, 0.009, tone(Tone.TRIM))
			line(kit, behind, 0.009, tone(Tone.TRIM))
		# A name tag on one side, a patch on the other.
		var row := pit - (1 if woman else 0)
		var tag: Vector3 = front.call(row, -0.082 if woman else -0.1)
		kit.box(tag + Vector3(0, 0.02, -0.002), Vector3(0.05, 0.018, 0.01), tone(Tone.GLOVES), CLOTH, Basis(Vector3.UP, 0.35), 0.003)
	_collar(kit, woman, crew)
	return kit


## What makes it coveralls: pockets, bright bands and a collar that lies down.
static func _coverall(kit: PlaceKit, woman: bool, over: Array[PackedVector3Array], table: Array[Array], front: Callable, pit: int) -> void:
	var band := 2 if not woman else 3
	var low: Array = table[band]
	var strip: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(-0.018, 0.001), Vector2(-0.016, 0.005), Vector2(0.016, 0.005), Vector2(0.018, 0.001)]:
		strip.append(ring(Vector3(0, float(low[0]) + step.x, 0), float(low[1]) + step.y, float(low[2]) + step.y + (0.006 if woman else 0.0), float(low[3]) + step.y, 16, 0.0, 2.25))
	skin(kit, strip, all_in(tone(Tone.TRIM)), SHELL, 0.2)
	if woman:
		var tag: Vector3 = front.call(pit - 1, -0.08)
		kit.box(tag + Vector3(0, 0.018, 0.0), Vector3(0.05, 0.02, 0.01), tone(Tone.SECOND), CLOTH, Basis(Vector3.UP, 0.35), 0.003)
	else:
		for side: float in [-1.0, 1.0]:
			var at: Vector3 = front.call(pit - 1, side * 0.09)
			var turn := Basis(Vector3.UP, -side * 0.3)
			kit.box(at + Vector3(0, -0.01, 0.0), Vector3(0.062, 0.066, 0.014), tone(Tone.SUIT, 0.9), CLOTH, turn, 0.005)
			kit.box(at + Vector3(0, 0.018, -0.002), Vector3(0.068, 0.022, 0.016), tone(Tone.SECOND), CLOTH, turn, 0.005)
	# Straps of a harness over the shoulders, behind too.
	for side: int in [2, 14]:
		var strap := PackedVector3Array()
		for k in range(band, over.size() - 1):
			strap.append(over[k][8 - side if side == 2 else 24 - side])
		line(kit, strap, 0.02, tone(Tone.TRIM), CLOTH)


static func _collar(kit: PlaceKit, woman: bool, crew: bool) -> void:
	var at := bones(woman).neck
	var wide := 0.066 if woman else 0.09
	var high := 0.052 if woman else 0.056
	var sides := 12
	if crew:
		skin(kit, [ring(at + Vector3(0, -0.02, 0), wide + 0.012, wide + 0.008, wide + 0.01, sides), ring(at + Vector3(0, -0.012, 0), wide + 0.022, wide + 0.02, wide + 0.016, sides),
			ring(at + Vector3(0, 0.022, 0.003), wide + 0.002, wide, wide, sides), ring(at + Vector3(0, 0.02, 0.003), wide - 0.012, wide - 0.012, wide - 0.012, sides)], all_in(tone(Tone.SUIT, 0.9)), CLOTH, 0.4)
		return
	# It stands up, open a little in front, with an edge in the trim's color.
	var low := ring(at + Vector3(0, -0.03, 0), wide + 0.014, wide + 0.006, wide + 0.008, sides, 0.0)
	var middle := ring(at + Vector3(0, high * 0.35, -0.001), wide + 0.005, wide + 0.002, wide + 0.002, sides, 0.0)
	var up := ring(at + Vector3(0, high, -0.004), wide + 0.002, wide + 0.002, wide, sides, 0.0)
	var inside := ring(at + Vector3(0, high - 0.004, -0.004), wide - 0.011, wide - 0.011, wide - 0.012, sides, 0.0)
	for one_ring: PackedVector3Array in [up, inside]:
		one_ring[0] += Vector3(0, -0.02, 0.004)
		for i: int in [1, 11]:
			one_ring[i] += Vector3(0, -0.006, 0)
		for i: int in [5, 6, 7]:
			one_ring[i] += Vector3(0, 0.012, 0)
	skin(kit, [low, middle, up, inside], all_in(tone(Tone.SUIT)), CLOTH, 0.45)
	var edge := up.duplicate()
	edge.append(up[0])
	line(kit, edge, 0.01, tone(Tone.TRIM))
	kit.bar(low[0] + Vector3(0, 0, -0.002), up[0], 0.011, tone(Tone.TRIM), PlaceKit.METAL)


static func _neck(woman: bool, color: Tone) -> PlaceKit:
	var kit := PlaceKit.new()
	var wide := 0.043 if woman else 0.06
	var long := bones(woman).throat
	skin(kit, [ring(Vector3(0, -0.05, 0.006), wide * 1.25, wide * 1.1, wide * 1.15, 10), ring(Vector3(0, long * 0.4, 0), wide, wide, wide * 1.02, 10), ring(Vector3(0, long + 0.05, -0.006), wide * 0.98, wide * 0.92, wide * 1.05, 10)], all_in(tone(color)), CLOTH, 0.8)
	return kit


static func _arm(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var table := WOMAN_ARM if woman else MAN_ARM
	skin(kit, rings(table, 8, 0.5, 2.0, 0.003 if crew else 0.0), func(k: int, i: int) -> Color:
		if crew:
			return tone(Tone.TRIM) if k == 2 else tone(Tone.SLEEVES)
		return tone(Tone.SECOND) if i == 1 else tone(Tone.SLEEVES, 0.95 if k < 2 else 1.0))
	if crew:
		return kit
	# A pad over the shoulder, with a bright edge.
	var s := 0.72 if woman else 1.0
	var pad: Array[PackedVector3Array] = []
	for step: Array in [[-0.092, 0.07, 0.066], [-0.086, 0.08, 0.075], [-0.03, 0.084, 0.082], [0.022, 0.076, 0.078], [0.056, 0.054, 0.06], [0.074, 0.02, 0.026]]:
		var high := float(step[0]) * s
		pad.append(ring(Vector3((0.008 - maxf(high, 0.0) * 0.22) * s, high, 0), float(step[1]) * s, float(step[2]) * s, float(step[2]) * s, 10))
	skin(kit, pad, all_in(tone(Tone.SECOND)), SHELL, 0.45)
	var edge := pad[1].duplicate()
	edge.append(edge[0])
	line(kit, edge, 0.009, tone(Tone.TRIM))
	return kit


static func _forearm(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var table := WOMAN_FOREARM if woman else MAN_FOREARM
	skin(kit, rings(table, 8, 0.5, 2.0, 0.003 if crew else 0.0), func(_k: int, i: int) -> Color: return tone(Tone.SECOND) if i == 1 and not crew else tone(Tone.SLEEVES))
	# The glove goes over the sleeve.
	var long := float(table[0][0])
	var s := 0.78 if woman else 1.0
	var cuff := [[0.0, 0.034], [0.03, 0.041], [0.095, 0.052], [0.1, 0.044]]
	var over: Array[PackedVector3Array] = []
	for step: Array in cuff.slice(0, 3 if crew else 4):
		over.append(ring(Vector3(0, long + float(step[0]) * (0.6 if crew else 1.0), 0), float(step[1]) * s, float(step[1]) * s, float(step[1]) * s, 8))
	skin(kit, over, all_in(tone(Tone.GLOVES)), LEATHER, 0.5)
	if not crew:
		var edge := over[2].duplicate()
		edge.append(edge[0])
		line(kit, edge, 0.008, tone(Tone.TRIM))
	return kit


static func _thigh(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var table := WOMAN_THIGH if woman else MAN_THIGH
	var over := rings(table, 8, 0.5, 2.1, 0.003 if crew else 0.0)
	skin(kit, over, func(k: int, i: int) -> Color:
		if i == 1 and not crew:
			return tone(Tone.SECOND)
		return tone(Tone.SUIT, 0.95 if k < 2 else 1.0))
	if crew:
		# A pocket on the side.
		var out := (0.076 if woman else 0.086)
		kit.box(Vector3(out, -0.19, 0), Vector3(0.018, 0.13, 0.1), tone(Tone.SUIT, 0.9), CLOTH, Basis(Vector3.BACK, 0.09), 0.006)
		kit.box(Vector3(out + 0.007, -0.135, 0), Vector3(0.018, 0.035, 0.106), tone(Tone.SECOND), CLOTH, Basis(Vector3.BACK, 0.09), 0.006)
		return kit
	for side: int in [1, 2]:
		var seam := PackedVector3Array()
		for k in range(2, over.size() - 3):
			seam.append(over[k][side])
		line(kit, seam, 0.009, tone(Tone.TRIM))
	return kit


static func _shin(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var table := WOMAN_SHIN if woman else MAN_SHIN
	skin(kit, rings(table, 8, 0.5, 2.1, 0.003 if crew else 0.0), func(k: int, i: int) -> Color:
		if crew and k == 3:
			return tone(Tone.TRIM)
		return tone(Tone.SECOND) if i == 1 and not crew else tone(Tone.SUIT))
	# The shaft of the boot, high and slim on a woman.
	var top := -0.15 if woman else -0.18
	if crew:
		top = -0.25
	var over: Array[PackedVector3Array] = []
	var ends := table[0]
	over.append(ring(Vector3(0, float(ends[0]) - 0.02, 0), float(ends[1]), float(ends[2]), float(ends[3]), 8))
	for one_step: float in [0.0, 0.33, 0.66, 1.0]:
		var high := lerpf(float(ends[0]) + 0.02, top, one_step)
		var k := 0
		while k < table.size() - 2 and float(table[k + 1][0]) < high:
			k += 1
		var t := clampf(inverse_lerp(float(table[k][0]), float(table[k + 1][0]), high), 0.0, 1.0)
		var grow := 0.009 + 0.004 * one_step
		over.append(ring(Vector3(0, high, 0), lerpf(table[k][1], table[k + 1][1], t) + grow, lerpf(table[k][2], table[k + 1][2], t) + grow, lerpf(table[k][3], table[k + 1][3], t) + grow, 8))
	skin(kit, over, all_in(tone(Tone.BOOTS)), LEATHER, 0.55)
	var edge := over[-1].duplicate()
	edge.append(edge[0])
	line(kit, edge, 0.01, tone(Tone.TRIM) if not crew else tone(Tone.BOOTS, 0.7))
	# The knee.
	var s := 0.8 if woman else 1.0
	var pad: Array[PackedVector3Array] = []
	for step: Array in [[-0.092, 0.024, 0.0], [-0.078, 0.036, 0.012], [-0.02, 0.046, 0.022], [0.026, 0.038, 0.014], [0.042, 0.022, -0.004]]:
		pad.append(ring(Vector3(0, float(step[0]) * s, (-0.047 - float(step[2])) * s), float(step[1]) * s, 0.012 * s, 0.03 * s, 8))
	skin(kit, pad, all_in(tone(Tone.SECOND)), SHELL, 0.4)
	return kit


static func _palm_of(kit: PlaceKit) -> void:
	var palm: Array[PackedVector3Array] = []
	for step: Array in [[0.02, 0.024, 0.028], [-0.012, 0.024, 0.032], [-0.045, 0.021, 0.043], [-0.088, 0.017, 0.044], [-0.096, 0.01, 0.036]]:
		palm.append(ring(Vector3(0, float(step[0]), 0), float(step[1]), float(step[2]), float(step[2]), 8, 0.5, 2.6))
	skin(kit, palm, all_in(tone(Tone.GLOVES)), LEATHER, 0.45)
	# The back of the glove.
	kit.box(Vector3(0.018, -0.056, 0), Vector3(0.012, 0.05, 0.056), tone(Tone.SECOND), SHELL, Basis.IDENTITY, 0.005)


## `curl` is how far the fingers are bent (radians). Made as a right hand that hangs: the palm
## looks to -x and the thumb to -z.
static func _hand(woman: bool, curl: float) -> PlaceKit:
	var kit := PlaceKit.new()
	var s := 0.86 if woman else 1.0
	var thin := 0.86 if woman else 1.0
	kit.to = Transform3D(Basis.from_scale(Vector3(s * thin, s, s * thin)), Vector3.ZERO)
	_palm_of(kit)
	for i in 4:
		var z := -0.0325 + i * 0.0215
		var long: float = [0.92, 1.0, 0.95, 0.78][i]
		var from := Vector3(0.002, -0.088, z)
		var bend := curl * (0.75 + 0.05 * i)
		for part: float in [0.04, 0.031, 0.022]:
			var next := from + Vector3(-sin(bend), -cos(bend), 0) * part * long
			kit.bar(from - (next - from) * 0.12, next, 0.0195 if part > 0.03 else 0.0175, tone(Tone.GLOVES, 0.94 if i % 2 else 1.0), LEATHER)
			from = next
			bend += curl * 0.72
	var thumb: Array[Vector3] = [Vector3(-0.006, -0.028, -0.032), Vector3(-0.016, -0.06, -0.056), Vector3(-0.022, -0.09, -0.06)]
	if curl > 1.0:
		thumb = [Vector3(-0.008, -0.03, -0.034), Vector3(-0.036, -0.056, -0.05), Vector3(-0.056, -0.078, -0.03)]
	elif curl < 0.2:
		thumb = [Vector3(-0.004, -0.028, -0.032), Vector3(-0.008, -0.052, -0.064), Vector3(-0.01, -0.076, -0.084)]
	kit.bar(thumb[0], thumb[1], 0.025, tone(Tone.GLOVES), LEATHER)
	kit.bar(thumb[1], thumb[2], 0.021, tone(Tone.GLOVES), LEATHER)
	return kit


## The same hand with its fingers straight, for somebody with bones in them (PilotRig). First the
## palm and its back, then finger by finger from the index on, then the thumb.
static func _open_hand(woman: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var s := 0.86 if woman else 1.0
	kit.to = Transform3D(Basis.from_scale(Vector3(s * s, s, s * s)), Vector3.ZERO)
	_palm_of(kit)
	_palm = kit._points.size()
	for i in 4:
		var long: float = [0.92, 1.0, 0.95, 0.78][i]
		var from := Vector3(0.002, -0.088, -0.0325 + i * 0.0215)
		for part in 3:
			# Nobody's last joint is ever quite straight.
			var bend := 0.3 if part == 2 else 0.04
			var far: float = [0.04, 0.031, 0.022][part]
			var next := from + Vector3(-sin(bend), -cos(bend), 0.0) * far * long
			kit.bar(from - (next - from) * 0.12, next, 0.0195 if part < 2 else 0.0175, tone(Tone.GLOVES, 0.94 if i % 2 else 1.0), LEATHER)
			_bar = kit._points.size() - _palm if i == 0 and part == 0 else _bar
			from = next
	kit.bar(Vector3(-0.004, -0.022, -0.027), Vector3(-0.016, -0.06, -0.056), 0.025, tone(Tone.GLOVES), LEATHER)
	kit.bar(Vector3(-0.015, -0.056, -0.0555), Vector3(-0.022, -0.09, -0.06), 0.021, tone(Tone.GLOVES), LEATHER)
	return kit


## How many bones after the one of the hand the one is that moves this corner, see PilotRig.Bone.
static func open_hand_part(corner: int) -> int:
	if corner < _palm:
		return 0
	var bar := (corner - _palm) / _bar
	if bar >= 12:
		return 1 + bar - 12
	return (3 if bar < 6 else 5) + (1 if bar % 3 > 0 else 0)


static func _boot(woman: bool, crew: bool) -> PlaceKit:
	var kit := PlaceKit.new()
	var s := 0.86 if woman else 1.0
	var thin := 0.92 if woman else 1.0
	var floor_at := -0.09
	# From the heel to the toes: where, how wide and how high. A woman's stands on a low heel.
	var parts: Array[Array] = [[0.08, 0.026, -0.04], [0.064, 0.038, 0.012], [0.02, 0.042, 0.04], [-0.03, 0.043, 0.026], [-0.075, 0.048, -0.02], [-0.125, 0.05, -0.04], [-0.17, 0.042, -0.052], [-0.196, 0.022, -0.066]]
	var over: Array[PackedVector3Array] = []
	var soles: Array[PackedVector3Array] = []
	for part: Array in parts:
		var z := float(part[0]) * s
		var wide := float(part[1]) * s * thin
		var top := float(part[2])
		var low := floor_at + 0.014 + (0.016 * smoothstep(-0.09, 0.0, z) if woman else 0.0)
		over.append([Vector3(-wide * 0.92, low, z), Vector3(-wide, lerpf(low, top, 0.35), z), Vector3(-wide * 0.86, lerpf(low, top, 0.74), z), Vector3(-wide * 0.42, top, z),
			Vector3(wide * 0.42, top, z), Vector3(wide * 0.86, lerpf(low, top, 0.74), z), Vector3(wide, lerpf(low, top, 0.35), z), Vector3(wide * 0.92, low, z)])
		var out := wide + 0.005
		var arch := 0.012 if woman and z > -0.06 * s and z < 0.012 else 0.0
		soles.append([Vector3(-out, floor_at + arch, z * 1.03), Vector3(-out, low + 0.006, z * 1.03), Vector3(out, low + 0.006, z * 1.03), Vector3(out, floor_at + arch, z * 1.03)])
	skin(kit, over, func(k: int, _i: int) -> Color: return tone(Tone.BOOTS, 0.86 if k == 6 else 1.0), LEATHER, 0.55)
	skin(kit, soles, all_in(tone(Tone.SOLE)), CLOTH, 0.0)
	if not crew:
		# A strap over the instep.
		var strap := PackedVector3Array()
		for i in 8:
			strap.append(over[4][i].lerp(over[3][i], 0.35) * Vector3(1.05, 1.0, 1.0) + Vector3(0, 0.003, 0))
		line(kit, strap, 0.013, tone(Tone.TRIM))
	return kit
