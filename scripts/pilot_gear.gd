class_name PilotGear
## What the people of PilotFigure have on and in their hands that isn't their suit: the heads of
## a crew, with their caps and welding masks, a plain head and helmet for whoever has none of
## their own, and the tools. Heads are in the space PilotLooks tells about. Tools are in the
## space of a closed hand: held at the origin, the thumb to -z, the knuckles to -y.

const SKINS: Array[Color] = [Color("e8b996"), Color("c89a78"), Color("a8734f"), Color("7a4e36"), Color("d9a67e"), Color("5a3a2a")]
const HAIRS: Array[Color] = [Color("2a1f1a"), Color("4a3222"), Color("8a5a34"), Color("c79a55"), Color("1c1c20"), Color("7a3a22"), Color("8a8a8c")]
const CLOTH := Vector2(1.0, 0.12)
const IRON := Color("9aa3ad")
const BLACK := Color("1c1e24")
## The welding mask turns round here, in the head's space, and this far when it is pushed up.
const HINGE := Vector3(0.0, 0.03, 0.01)
const PUSHED_UP := 1.28
## Where the tools end.
const TORCH_TIP := Vector3(0.0, -0.17, -0.055)
const WRENCH_TIP := Vector3(0.0, 0.0, -0.185)
## Each ring of a head: how high, how wide, how far to the front and to the back.
const MAN_HEAD: Array[Array] = [[-0.13, 0.034, 0.07, 0.02], [-0.118, 0.05, 0.088, 0.034], [-0.09, 0.066, 0.094, 0.062], [-0.055, 0.077, 0.095, 0.088], [-0.02, 0.084, 0.094, 0.106], [0.015, 0.088, 0.093, 0.114], [0.045, 0.09, 0.097, 0.116], [0.08, 0.084, 0.088, 0.108], [0.108, 0.066, 0.064, 0.086], [0.124, 0.04, 0.036, 0.054], [0.13, 0.014, 0.012, 0.02]]
const WOMAN_HEAD: Array[Array] = [[-0.128, 0.022, 0.07, 0.014], [-0.116, 0.036, 0.085, 0.028], [-0.09, 0.053, 0.091, 0.056], [-0.055, 0.069, 0.093, 0.084], [-0.02, 0.079, 0.092, 0.104], [0.015, 0.084, 0.091, 0.113], [0.045, 0.086, 0.094, 0.116], [0.08, 0.081, 0.086, 0.108], [0.108, 0.064, 0.063, 0.086], [0.124, 0.039, 0.036, 0.054], [0.13, 0.014, 0.012, 0.02]]
const SIDES := 14

static var _lock := Mutex.new()
static var _kept := {}


static func _keep(id: String, make: Callable) -> ArrayMesh:
	_lock.lock()
	var found: ArrayMesh = _kept.get(id)
	if found == null:
		found = (make.call() as PlaceKit).mesh()
		_kept[id] = found
	_lock.unlock()
	return found


static func make_ahead() -> void:
	torch()
	wrench()
	rag()
	tablet()
	flame()
	mask()
	for i in 4:
		crew_head(i % 2 == 1, i, Color("c8862e"), false)


# --- Heads ---

## How far out the skin of a head is at a height, `grow` over it: x is wide, y front, z back.
static func _at(table: Array[Array], high: float, grow := 0.0) -> Vector3:
	var k := 0
	while k < table.size() - 2 and float(table[k + 1][0]) < high:
		k += 1
	var t := clampf(inverse_lerp(float(table[k][0]), float(table[k + 1][0]), high), 0.0, 1.0)
	return Vector3(lerpf(table[k][1], table[k + 1][1], t), lerpf(table[k][2], table[k + 1][2], t), lerpf(table[k][3], table[k + 1][3], t)) + Vector3.ONE * grow


## A spot on the skin of the face.
static func _face(table: Array[Array], x: float, high: float, out := 0.0) -> Vector3:
	var size := _at(table, high)
	return Vector3(x, high, -size.y * sqrt(maxf(1.0 - pow(x / size.x, 2.0), 0.0)) - out)


## Hair, beards and caps: a shell round the head that begins and ends at other heights on each
## side. `low` and `high` are called with the angle from the face (0) to the back (PI).
static func _shell(kit: PlaceKit, table: Array[Array], low: Callable, high: Callable, thick: float, color: Color, mottled := true) -> void:
	var over: Array[PackedVector3Array] = []
	for t: float in [0.0, 0.03, 0.25, 0.5, 0.75, 0.92, 1.0]:
		var ring := PackedVector3Array()
		for i in SIDES:
			var turn := TAU * i / SIDES
			var from: float = low.call(minf(turn, TAU - turn))
			var till: float = high.call(minf(turn, TAU - turn))
			var y := lerpf(from, till, t)
			var top := till >= 0.13
			var size := _at(table, y, 0.0 if t == 0.0 or t == 1.0 and not top or till - from < 0.002 else thick)
			var up := (thick if t > 0.9 else thick * t * 0.6) if top else 0.0
			ring.append(Vector3(sin(turn) * size.x, y + up, -cos(turn) * (size.y if cos(turn) > 0.0 else size.z)))
		over.append(ring)
	PilotBody.skin(kit, over, func(k: int, i: int) -> Color: return color.darkened(0.1 if mottled and (i + k) % 3 == 0 else 0.0), CLOTH, 0.5)


static func _crown(_turn: float) -> float:
	return 0.13


## The face and its features, without hair.
static func bald(kit: PlaceKit, woman: bool, skin: Color, brows: Color, eyes: Color, lips: Color) -> void:
	var table := WOMAN_HEAD if woman else MAN_HEAD
	PilotBody.skin(kit, PilotBody.rings(table, SIDES, 0.0), func(k: int, _i: int) -> Color: return skin.darkened(0.12) if k < 1 else skin, CLOTH, 0.72)
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, -side * 0.36)
		var eye := _face(table, side * 0.034, 0.006, -0.001)
		var high := 0.0145 if woman else 0.011
		kit.box(eye, Vector3(0.028, high, 0.006), Color("eef0f2"), PlaceKit.SATIN, turn)
		kit.box(eye + Vector3(-side * 0.001, 0, -0.002), Vector3(0.0125, high, 0.006), eyes, PlaceKit.SATIN, turn)
		kit.box(eye + Vector3(-side * 0.001, 0, -0.0035), Vector3(0.006, 0.007, 0.005), BLACK, PlaceKit.SATIN, turn)
		if woman:
			kit.box(eye + Vector3(side * 0.002, high * 0.5 + 0.001, -0.002), Vector3(0.034, 0.0045, 0.01), BLACK, CLOTH, turn * Basis(Vector3.BACK, side * 0.1))
			kit.box(_face(table, side * 0.036, 0.034, 0.0), Vector3(0.031, 0.0045, 0.006), brows, CLOTH, turn * Basis(Vector3.BACK, side * 0.13))
		else:
			kit.box(eye + Vector3(0, high * 0.5 + 0.0015, -0.001), Vector3(0.031, 0.0035, 0.008), skin.darkened(0.45), CLOTH, turn)
			kit.box(_face(table, side * 0.035, 0.028, 0.002), Vector3(0.035, 0.0085, 0.009), brows, CLOTH, turn * Basis(Vector3.BACK, -side * 0.06))
		var ear := _at(table, -0.004)
		kit.box(Vector3(side * (ear.x + 0.002), -0.006, 0.014), Vector3(0.013, 0.044, 0.026), skin.darkened(0.05), CLOTH, Basis(Vector3.UP, side * 0.25), 0.005)
	# The nose.
	var s := 0.82 if woman else 1.0
	var bridge := _face(table, 0.0, 0.014, 0.001)
	var tip := _face(table, 0.0, -0.028, 0.02 * s)
	var under := _face(table, 0.0, -0.038, -0.002)
	for side: float in [-1.0, 1.0]:
		var wing := _face(table, side * 0.0155 * s, -0.034, -0.003)
		kit.face([bridge, wing, tip], Vector3(side, 0.2, -0.6), skin.darkened(0.03), CLOTH)
		kit.face([wing, under, tip], Vector3(side * 0.2, -1, -0.2), skin.darkened(0.16), CLOTH)
	var mouth := _face(table, 0.0, -0.066, -0.001)
	if woman:
		kit.box(mouth + Vector3(0, 0.003, 0), Vector3(0.034, 0.0065, 0.009), lips, PlaceKit.SATIN)
		kit.box(mouth + Vector3(0, -0.0045, 0), Vector3(0.027, 0.008, 0.011), lips.lightened(0.08), PlaceKit.SATIN)
	else:
		kit.box(mouth, Vector3(0.042, 0.005, 0.007), skin.darkened(0.42), CLOTH)
		kit.box(mouth + Vector3(0, -0.011, 0), Vector3(0.028, 0.007, 0.007), skin.darkened(0.1), CLOTH)


static func _hair(kit: PlaceKit, woman: bool, color: Color, dress: int, under_cap: bool) -> void:
	var table := WOMAN_HEAD if woman else MAN_HEAD
	var thick := 0.005 if under_cap else 0.013
	if not woman:
		if dress == 1:
			thick = 0.004
		_shell(kit, table, func(turn: float) -> float: return lerpf(0.082, -0.012, smoothstep(0.5, 1.25, turn)) - 0.05 * smoothstep(1.7, 2.6, turn), _crown, thick, color)
		if dress == 2 and not under_cap:
			# Combed up in front.
			kit.box(Vector3(0.012, 0.128, -0.062), Vector3(0.13, 0.034, 0.07), color, CLOTH, Basis.from_euler(Vector3(0.35, 0.0, -0.1)), 0.014)
		return
	var long := -0.115 if dress == 1 else -0.03
	_shell(kit, table, func(turn: float) -> float: return lerpf(0.086, long if dress == 1 else -0.02, smoothstep(0.35 if dress == 1 else 0.5, 0.95 if dress == 1 else 1.2, turn)) - 0.045 * smoothstep(1.7, 2.6, turn), _crown, thick + (0.006 if dress == 1 else 0.0), color)
	var tie := Color("d05a4a")
	match dress:
		0:
			# A ponytail.
			var from := Vector3(0, 0.04 if under_cap else 0.07, 0.115)
			kit.box(from + Vector3(0, 0, 0.008), Vector3(0.036, 0.036, 0.026), tie, CLOTH, Basis.IDENTITY, 0.008)
			var tail: Array[PackedVector3Array] = []
			for step: Array in [[0.012, 0.018, 0.014], [0.0, 0.05, 0.028], [-0.07, 0.068, 0.034], [-0.15, 0.062, 0.028], [-0.21, 0.05, 0.012]]:
				tail.append(PilotBody.ring(from + Vector3(0, float(step[0]), float(step[1])), float(step[2]), float(step[2]) * 0.8, float(step[2]) * 0.8, 7))
			PilotBody.skin(kit, tail, PilotBody.all_in(color), CLOTH, 0.5)
		2:
			var at := Vector3(0, 0.03 if under_cap else 0.085, 0.13)
			var bun: Array[PackedVector3Array] = []
			for step: Array in [[-0.036, 0.016], [-0.02, 0.034], [0.008, 0.038], [0.03, 0.024], [0.038, 0.008]]:
				bun.append(PilotBody.ring(at + Vector3(0, float(step[0]), 0), float(step[1]), float(step[1]), float(step[1]), 8))
			PilotBody.skin(kit, bun, func(k: int, _i: int) -> Color: return color.darkened(0.08 * (k % 2)), CLOTH, 0.5)
		3:
			# A braid over the shoulder blades.
			for i in 7:
				var y := 0.02 - i * 0.036
				kit.box(Vector3(0.006 * (1 if i % 2 else -1), y, 0.118 - 0.004 * i + (0.02 if i < 2 else 0.0)), Vector3(0.042 - i * 0.003, 0.04, 0.034), color.darkened(0.1 * (i % 2)), CLOTH, Basis(Vector3.BACK, 0.35 if i % 2 else -0.35), 0.012)
			kit.box(Vector3(0, -0.225, 0.094), Vector3(0.022, 0.016, 0.022), tie, CLOTH)


static func _beard(kit: PlaceKit, color: Color, full: bool) -> void:
	var top := func(turn: float) -> float: return lerpf(-0.08, 0.0, smoothstep(0.6, 1.3, turn))
	var low := func(turn: float) -> float: return lerpf(-0.134, 0.0, smoothstep(1.0, 1.9, turn))
	_shell(kit, MAN_HEAD, low, top, 0.011 if full else 0.004, color)
	kit.box(_face(MAN_HEAD, 0.0, -0.051, 0.002), Vector3(0.052, 0.012, 0.012 if full else 0.007), color, CLOTH, Basis.IDENTITY, 0.003)


static func skin_of(woman: bool, number: int) -> Color:
	return SKINS[posmod(number * 5 + int(woman), SKINS.size())]


## Somebody of a crew, always the same one for the same seed. With `mask` they have the band of
## a welding mask on, otherwise some of them wear a cap in the crew's color.
static func crew_head(woman: bool, number: int, crew: Color, masked: bool) -> ArrayMesh:
	return _keep("crew %s %d %s %s" % [woman, number, crew.to_html(false), masked], func() -> PlaceKit:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(number * 7 + 3)
		var skin := skin_of(woman, number)
		var hair: Color = HAIRS[rng.randi() % HAIRS.size()]
		if skin.v < 0.6:
			hair = HAIRS[[0, 4, 0, 6][rng.randi() % 4]]
		var kit := PlaceKit.new()
		var eyes: Color = [Color("4a3020"), Color("3f6f8a"), Color("4f7a4a")][rng.randi() % 3]
		bald(kit, woman, skin, hair.darkened(0.15), eyes, Color("b2524e").lerp(skin, 0.25))
		var cap := not masked and posmod(number, 3) != 1
		_hair(kit, woman, hair, posmod(number, 4) if woman else posmod(number, 3), cap or masked)
		if not woman and posmod(number, 2) == 0:
			_beard(kit, hair, posmod(number, 4) == 0)
		if cap:
			_cap(kit, WOMAN_HEAD if woman else MAN_HEAD, crew)
		if masked:
			_band(kit, WOMAN_HEAD if woman else MAN_HEAD)
		return kit)


static func _cap(kit: PlaceKit, table: Array[Array], color: Color) -> void:
	_shell(kit, table, func(turn: float) -> float: return 0.056 - 0.02 * smoothstep(1.0, 2.4, turn), _crown, 0.015, color, false)
	var brim: Array[PackedVector3Array] = []
	for step: Array in [[-0.05, 0.078, 0.066], [-0.1, 0.076, 0.062], [-0.138, 0.062, 0.052], [-0.158, 0.036, 0.046]]:
		var z := float(step[0])
		var wide := float(step[1])
		var y := float(step[2])
		brim.append([Vector3(-wide, y - 0.006, z), Vector3(-wide * 0.6, y + 0.004, z), Vector3(wide * 0.6, y + 0.004, z), Vector3(wide, y - 0.006, z), Vector3(wide * 0.6, y - 0.006, z), Vector3(-wide * 0.6, y - 0.006, z)])
	PilotBody.skin(kit, brim, PilotBody.all_in(BLACK), CLOTH, 0.2)
	kit.box(_face(table, 0.0, 0.088, 0.016), Vector3(0.034, 0.026, 0.008), Color("dfe3e8"), CLOTH, Basis(Vector3.RIGHT, 0.3), 0.003)


static func _band(kit: PlaceKit, table: Array[Array]) -> void:
	var over: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0.036, 0.008), Vector2(0.038, 0.018), Vector2(0.062, 0.018), Vector2(0.064, 0.008)]:
		var size := _at(table, step.x, step.y)
		over.append(PilotBody.ring(Vector3(0, step.x, 0), size.x, size.y, size.z, SIDES, 0.0))
	PilotBody.skin(kit, over, PilotBody.all_in(BLACK), CLOTH, 0.3)
	for side: float in [-1.0, 1.0]:
		kit.box(HINGE + Vector3(side * 0.112, 0, 0), Vector3(0.018, 0.034, 0.034), IRON, PlaceKit.METAL, Basis.IDENTITY, 0.007)


## Only the band, for whoever has a head of their own and welds.
static func band() -> ArrayMesh:
	return _keep("band", func() -> PlaceKit:
		var kit := PlaceKit.new()
		_band(kit, MAN_HEAD)
		return kit)


## The mask itself, from its hinge, as it is over the face.
static func mask() -> ArrayMesh:
	return _keep("mask", func() -> PlaceKit:
		var kit := PlaceKit.new()
		kit.to = Transform3D(Basis.IDENTITY, -HINGE)
		var shell := Color("3d4552")
		var over: Array[PackedVector3Array] = []
		# From inside round the lower edge and up to the top.
		for step: Array in [[0.05, 0.06, 0.09, 0.0], [-0.15, 0.084, 0.118, 0.02], [-0.168, 0.09, 0.124, 0.03], [-0.09, 0.112, 0.15, 0.036], [0.02, 0.12, 0.152, 0.04], [0.075, 0.114, 0.136, 0.03], [0.108, 0.086, 0.098, 0.01]]:
			var ring := PackedVector3Array()
			var wide := float(step[1])
			var front := float(step[2])
			var back := float(step[3])
			for point: Vector2 in [Vector2(-1, 1), Vector2(-0.98, 0.0), Vector2(-0.72, -0.72), Vector2(-0.3, -1), Vector2(0.3, -1), Vector2(0.72, -0.72), Vector2(0.98, 0.0), Vector2(1, 1)]:
				ring.append(Vector3(point.x * wide, float(step[0]), point.y * front if point.y < 0.0 else point.y * back))
			over.append(ring)
		PilotBody.skin(kit, over, func(k: int, _i: int) -> Color: return Color("101114") if k == 0 else shell, PlaceKit.SATIN, 0.35)
		kit.box(Vector3(0, 0.006, -0.15), Vector3(0.108, 0.058, 0.016), Color("8a929c"), PlaceKit.METAL, Basis(Vector3.RIGHT, 0.0), 0.006)
		kit.box(Vector3(0, 0.006, -0.157), Vector3(0.09, 0.04, 0.012), Color("122a22"), Vector2(1.0, 0.9))
		kit.box(Vector3(0, -0.1, -0.142), Vector3(0.05, 0.014, 0.01), Color("d8a030"), CLOTH, Basis(Vector3.RIGHT, -0.32))
		return kit)


# --- For whoever has no head of their own yet ---

static func plain_head(woman: bool, skin: Color, hair: Color) -> ArrayMesh:
	return _keep("plain %s %s %s" % [woman, skin.to_html(false), hair.to_html(false)], func() -> PlaceKit:
		var kit := PlaceKit.new()
		bald(kit, woman, skin, hair.darkened(0.15), Color("4a3020"), Color("b2524e").lerp(skin, 0.25))
		_hair(kit, woman, hair, 0, false)
		return kit)


static func plain_helmet(shell: Color, stripe: Color) -> ArrayMesh:
	return _keep("helmet %s %s" % [shell.to_html(false), stripe.to_html(false)], func() -> PlaceKit:
		var kit := PlaceKit.new()
		var table: Array[Array] = [[-0.135, 0.08, 0.1, 0.08], [-0.125, 0.1, 0.125, 0.105], [-0.07, 0.117, 0.142, 0.13], [-0.045, 0.121, 0.143, 0.138], [0.04, 0.124, 0.138, 0.146], [0.09, 0.112, 0.118, 0.134], [0.13, 0.082, 0.08, 0.1], [0.15, 0.042, 0.04, 0.052], [0.156, 0.012, 0.012, 0.015]]
		PilotBody.skin(kit, PilotBody.rings(table, 16, 0.0), func(k: int, i: int) -> Color:
			var m := mini(i, 15 - i)
			if k in [3] and m < 4:
				return Color("14202a")
			return stripe if m == 0 and k > 3 or k == 0 else shell, Vector2(1.0, 0.7), 0.8)
		return kit)


# --- Tools ---

static func torch() -> ArrayMesh:
	return _keep("torch", func() -> PlaceKit:
		var kit := PlaceKit.new()
		# The grip stands in the fist, and the neck bends over it to the work.
		kit.tube(Vector3(0, 0.008, 0.075), Vector3(0, 0, -0.055), 0.015, 7, BLACK, PlaceKit.SATIN)
		kit.box(Vector3(0, -0.018, -0.03), Vector3(0.012, 0.02, 0.028), Color("d8a030"), PlaceKit.SATIN)
		kit.tube(Vector3(0, 0, -0.055), Vector3(0, -0.035, -0.096), 0.0125, 7, IRON, PlaceKit.METAL)
		kit.tube(Vector3(0, -0.035, -0.096), Vector3(0, -0.085, -0.094), 0.0125, 7, IRON, PlaceKit.METAL)
		kit.tube(Vector3(0, -0.085, -0.094), Vector3(0, -0.14, -0.071), 0.0175, 7, Color("c07a3a"), PlaceKit.METAL, 0.014)
		kit.tube(Vector3(0, -0.14, -0.071), TORCH_TIP, 0.007, 6, IRON, PlaceKit.METAL, 0.004)
		# Its hose hangs down.
		var hose: Array[Vector3] = [Vector3(0, 0.008, 0.075), Vector3(0, 0.03, 0.15), Vector3(0, 0.075, 0.23), Vector3(0, 0.15, 0.3)]
		for i in hose.size() - 1:
			kit.tube(hose[i], hose[i + 1], 0.0075, 5, BLACK)
		return kit)


## What burns at its end, at the origin, pointing along -y.
static func flame() -> ArrayMesh:
	return _keep("flame", func() -> PlaceKit:
		var kit := PlaceKit.new()
		var shape: Array[Vector2] = [Vector2(0.0, -0.03), Vector2(0.011, -0.012), Vector2(0.016, 0.0), Vector2(0.009, 0.012), Vector2(0.0, 0.022)]
		kit.turned(shape, Vector3.ZERO, 6, Color("cfe6ff"), PlaceKit.glow(7.0))
		return kit)


static func wrench() -> ArrayMesh:
	return _keep("wrench", func() -> PlaceKit:
		var kit := PlaceKit.new()
		kit.box(Vector3(0, 0, -0.03), Vector3(0.011, 0.024, 0.23), IRON, PlaceKit.METAL, Basis.IDENTITY, 0.004)
		kit.box(Vector3(0, 0, -0.15), Vector3(0.016, 0.046, 0.034), IRON, PlaceKit.METAL, Basis.IDENTITY, 0.007)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0, side * 0.021, -0.178), Vector3(0.016, 0.015, 0.042), IRON, PlaceKit.METAL, Basis(Vector3.RIGHT, side * 0.2), 0.004)
		kit.box(Vector3(0, 0, 0.09), Vector3(0.015, 0.034, 0.026), IRON, PlaceKit.METAL, Basis.IDENTITY, 0.008)
		return kit)


## Lies in the palm of a flat hand, which looks to -x.
static func rag() -> ArrayMesh:
	return _keep("rag", func() -> PlaceKit:
		var kit := PlaceKit.new()
		var color := Color("b8523c")
		var grid: Array[PackedVector3Array] = []
		for k in 5:
			var row := PackedVector3Array()
			for i in 5:
				var far := Vector2(i - 2, k - 2)
				var hangs := maxf(far.length() - 1.4, 0.0)
				row.append(Vector3(-0.008 + 0.005 * sin(i * 2.1 + k * 1.3) + 0.011 * hangs, 0.004 + (k - 2) * 0.034 + 0.005 * sin(i * 3.0), (i - 2) * 0.034 + 0.005 * cos(k * 2.2)))
			grid.append(row)
		for k in 4:
			for i in 4:
				var shade := color.darkened(0.08 * ((i * 3 + k * 2) % 3))
				for way: float in [-1.0, 1.0]:
					kit.face([grid[k][i], grid[k][i + 1], grid[k + 1][i + 1]], Vector3(way, 0, 0), shade, CLOTH)
					kit.face([grid[k][i], grid[k + 1][i + 1], grid[k + 1][i]], Vector3(way, 0, 0), shade, CLOTH)
		return kit)


## Its middle at the origin, the screen looks to +z.
static func tablet() -> ArrayMesh:
	return _keep("tablet", func() -> PlaceKit:
		var kit := PlaceKit.new()
		kit.box(Vector3.ZERO, Vector3(0.25, 0.175, 0.013), BLACK, PlaceKit.SATIN, Basis.IDENTITY, 0.005)
		kit.box(Vector3(0, 0, 0.0065), Vector3(0.222, 0.148, 0.002), Color("1d4a66"), PlaceKit.glow(0.9))
		for i in 4:
			kit.box(Vector3(-0.055 + 0.012 * (i % 2), 0.048 - i * 0.026, 0.008), Vector3(0.08 - 0.024 * (i % 2), 0.007, 0.001), Color("9adcff"), PlaceKit.glow(1.5))
		kit.box(Vector3(0.055, 0.0, 0.008), Vector3(0.07, 0.09, 0.001), Color("3f8fb8"), PlaceKit.glow(1.1))
		kit.box(Vector3(0.055, 0.012, 0.0085), Vector3(0.03, 0.05, 0.001), Color("ffcf5a"), PlaceKit.glow(1.3))
		return kit)
