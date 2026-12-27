class_name PilotCovers
## The helmets, masks and heads of the pilots, as they are in their portraits. Those who wear
## something over an open face have their own head from PilotHeads under it. See HeadKit for
## what the angles and heights are. A portrait shows their right side, which is +x here, on
## its left.

const HELMET: Array[Vector4] = [
	Vector4(-0.138, 0.078, 0.108, 0.066), Vector4(-0.122, 0.096, 0.132, 0.088), Vector4(-0.080, 0.112, 0.146, 0.114), Vector4(-0.030, 0.121, 0.148, 0.133),
	Vector4(0.020, 0.125, 0.144, 0.142), Vector4(0.065, 0.121, 0.132, 0.139), Vector4(0.103, 0.104, 0.109, 0.119), Vector4(0.132, 0.076, 0.076, 0.086), Vector4(0.149, 0.040, 0.036, 0.044)]
const GLOBE: Array[Vector4] = [
	Vector4(-0.142, 0.088, 0.104, 0.086), Vector4(-0.122, 0.116, 0.138, 0.114), Vector4(-0.075, 0.138, 0.162, 0.140), Vector4(-0.015, 0.149, 0.173, 0.154),
	Vector4(0.045, 0.147, 0.168, 0.153), Vector4(0.095, 0.127, 0.142, 0.133), Vector4(0.133, 0.090, 0.098, 0.096), Vector4(0.156, 0.044, 0.046, 0.046)]
const SMOOTH: Array[Vector4] = [
	Vector4(-0.136, 0.036, 0.080, 0.020), Vector4(-0.116, 0.062, 0.108, 0.060), Vector4(-0.076, 0.084, 0.122, 0.098), Vector4(-0.022, 0.098, 0.127, 0.120),
	Vector4(0.032, 0.105, 0.125, 0.129), Vector4(0.080, 0.098, 0.108, 0.119), Vector4(0.115, 0.074, 0.078, 0.090), Vector4(0.137, 0.038, 0.036, 0.046)]
const CRANIUM: Array[Vector4] = [
	Vector4(-0.092, 0.050, 0.112, -0.010), Vector4(-0.072, 0.078, 0.122, 0.050), Vector4(-0.035, 0.098, 0.125, 0.098), Vector4(0.010, 0.107, 0.124, 0.122),
	Vector4(0.055, 0.105, 0.115, 0.125), Vector4(0.095, 0.088, 0.093, 0.106), Vector4(0.125, 0.058, 0.058, 0.072), Vector4(0.142, 0.026, 0.024, 0.032)]
const JAW: Array[Vector4] = [
	Vector4(-0.138, 0.032, 0.104, -0.040), Vector4(-0.124, 0.044, 0.114, -0.010), Vector4(-0.100, 0.054, 0.113, 0.020), Vector4(-0.070, 0.070, 0.106, 0.045)]
const BUCKET: Array[Vector4] = [
	Vector4(-0.152, 0.094, 0.116, 0.098), Vector4(-0.060, 0.102, 0.127, 0.107), Vector4(0.020, 0.105, 0.124, 0.110), Vector4(0.112, 0.102, 0.115, 0.106), Vector4(0.124, 0.096, 0.108, 0.100), Vector4(0.136, 0.050, 0.056, 0.052)]
const HELM: Array[Vector4] = [
	Vector4(-0.150, 0.066, 0.124, 0.074), Vector4(-0.122, 0.086, 0.140, 0.092), Vector4(-0.065, 0.104, 0.144, 0.114), Vector4(-0.005, 0.113, 0.136, 0.126),
	Vector4(0.050, 0.113, 0.124, 0.128), Vector4(0.095, 0.096, 0.101, 0.112), Vector4(0.130, 0.064, 0.064, 0.077), Vector4(0.149, 0.028, 0.026, 0.034)]
const FOX: Array[Vector4] = [
	Vector4(-0.132, 0.020, 0.128, -0.060), Vector4(-0.112, 0.042, 0.136, -0.020), Vector4(-0.070, 0.070, 0.136, 0.020), Vector4(-0.020, 0.090, 0.130, 0.040),
	Vector4(0.025, 0.099, 0.123, 0.050), Vector4(0.065, 0.095, 0.110, 0.050), Vector4(0.098, 0.074, 0.080, 0.050), Vector4(0.115, 0.044, 0.050, 0.030)]
const HOOD: Array[Vector4] = [
	Vector4(-0.200, 0.112, 0.092, 0.104), Vector4(-0.155, 0.104, 0.104, 0.110), Vector4(-0.090, 0.112, 0.108, 0.128), Vector4(-0.010, 0.126, 0.104, 0.146),
	Vector4(0.055, 0.124, 0.092, 0.148), Vector4(0.105, 0.098, 0.066, 0.126), Vector4(0.140, 0.058, 0.030, 0.088), Vector4(0.155, 0.022, -0.010, 0.046)]
const BUG: Array[Vector4] = [
	Vector4(-0.136, 0.038, 0.090, 0.020), Vector4(-0.116, 0.066, 0.114, 0.060), Vector4(-0.070, 0.092, 0.130, 0.100), Vector4(-0.010, 0.112, 0.133, 0.125),
	Vector4(0.050, 0.116, 0.126, 0.131), Vector4(0.100, 0.096, 0.101, 0.112), Vector4(0.133, 0.060, 0.060, 0.074), Vector4(0.150, 0.026, 0.024, 0.034)]
const WRAPPED: Array[Vector4] = [
	Vector4(0.000, 0.100, 0.112, 0.122), Vector4(0.040, 0.108, 0.120, 0.130), Vector4(0.080, 0.104, 0.112, 0.122), Vector4(0.115, 0.082, 0.086, 0.098), Vector4(0.142, 0.046, 0.046, 0.058), Vector4(0.150, 0.022, 0.020, 0.028)]
const FELT: Array[Vector4] = [
	Vector4(0.066, 0.106, 0.124, 0.128), Vector4(0.092, 0.104, 0.120, 0.124), Vector4(0.150, 0.092, 0.104, 0.108), Vector4(0.198, 0.082, 0.092, 0.096), Vector4(0.212, 0.066, 0.076, 0.080)]
const BLACK := Color("0c0b12")
const STEEL := Color("6d7477")
const GOLD := Color("e2ae48")
const SHINY := Vector2(1.0, 0.95)
## Ice, which would look dark if it shone like metal.
const FROST := Vector2(1.0, 0.30)
## Gold, for the same reason.
const GILT := Vector2(1.0, 0.42)


## The whole thing by a pilot's id. Every version of somebody shares its pieces with the others.
## With `loose` it is only what comes off, without the head and hair they have it on.
static func make(pilot: String, who: Dictionary, loose := false) -> Mesh:
	var kit := HeadKit.new()
	match pilot:
		"pilot_scrap", "pilot_scrap_rusty":
			_scrap(kit, pilot == "pilot_scrap_rusty")
		"pilot_astronaut", "pilot_astronaut_gold":
			_astronaut(kit, pilot == "pilot_astronaut_gold")
		"pilot_screen":
			_screen(kit)
		"pilot_robot", "pilot_robot_antenna", "pilot_robot_scratched", "pilot_robot_smooth":
			_robot(kit, pilot.trim_prefix("pilot_robot").trim_prefix("_"))
		"pilot_desert":
			_desert(kit)
		"pilot_knight":
			_knight(kit)
		"pilot_knight_gold", "pilot_knight_dark":
			_helm(kit, pilot == "pilot_knight_gold")
		"pilot_fox", "pilot_fox_dark", "pilot_fox_gold":
			_fox(kit, pilot.trim_prefix("pilot_fox").trim_prefix("_"))
		"pilot_braid", "pilot_braid_white":
			_cat(kit, who, pilot == "pilot_braid_white", loose)
		"pilot_jet":
			_jet(kit, who, loose)
		"pilot_beetle", "pilot_beetle_small":
			_beetle(kit, pilot == "pilot_beetle_small")
		"pilot_gem", "pilot_gem_blue":
			_gem(kit, pilot == "pilot_gem_blue")
		"pilot_wrestler", "pilot_wrestler_masked":
			_wrestler(kit, who, pilot == "pilot_wrestler_masked")
		"pilot_doll":
			_doll(kit, who, loose)
		"pilot_masquerade":
			_masquerade(kit, who, loose)
		"pilot_moth":
			_moth(kit, who, loose)
		"pilot_valkyrie":
			_valkyrie(kit, who, loose)
		"pilot_neon":
			_neon(kit, who, loose)
		"pilot_outlaw":
			_outlaw(kit, who, loose)
		"pilot_sugar":
			_sugar(kit, who, loose)
		"pilot_queen":
			_queen(kit, who, loose)
		"pilot_popstar":
			_popstar(kit, who, loose)
		"pilot_ice", "pilot_ice_tiara":
			_ice(kit, who, pilot == "pilot_ice_tiara", loose)
		"pilot_widow":
			_widow(kit, who, loose)
		"pilot_siren", "pilot_siren_star":
			_siren(kit, who, pilot == "pilot_siren_star", loose)
		_:
			_white(kit)
	return kit.mesh()


# --- Shared pieces ---

## Their own head, for those who wear something over an open face. What is loose only gets the
## shape of their hair, to sit where it sits on them.
static func _under(kit: HeadKit, who: Dictionary, loose: bool, with_eyes := true) -> void:
	var head := HeadKit.new() if loose else kit
	PilotHeads.person(head, who, true, with_eyes)
	kit.shell = head.shell


## The same rows for their left side.
static func _left(rows: Array[Vector3]) -> Array[Vector3]:
	var made: Array[Vector3] = []
	for row in rows:
		made.append(Vector3(row.x, -row.z, -row.y))
	return made


## A patch on both sides.
static func _both(kit: HeadKit, rows: Array[Vector3], lift: float, color: Color, look := HeadKit.MATTE, deep := 0.0) -> void:
	kit.patch(rows, lift, color, look, deep)
	kit.patch(_left(rows), lift, color, look, deep)


## A racing helmet with its visor, the light running down that, and a dark rim underneath.
static func _racing(kit: HeadKit, color: Color, glass: Color, frame: Color, shine: Color, look := HeadKit.SATIN) -> void:
	kit.shell = HELMET
	kit.wrap(20, color, look)
	kit.patch([Vector3(-0.1385, -180, 180), Vector3(-0.126, -180, 180)], 0.002, Color("23242e"))
	kit.patch([Vector3(-0.066, -30, 30), Vector3(-0.054, -52, 52), Vector3(-0.030, -72, 72), Vector3(0.000, -86, 86), Vector3(0.030, -93, 93), Vector3(0.062, -92, 92)], 0.0025, frame, HeadKit.SATIN)
	kit.patch([Vector3(-0.058, -28, 28), Vector3(-0.047, -49, 49), Vector3(-0.024, -68, 68), Vector3(0.004, -82, 82), Vector3(0.030, -88, 88), Vector3(0.055, -87, 87)], 0.0065, glass, SHINY, 0.005)
	kit.patch([Vector3(-0.050, -34, -20), Vector3(0.052, -38, -22)], 0.0085, shine, SHINY)
	kit.patch([Vector3(-0.046, -42, -38), Vector3(0.050, -47, -42)], 0.0085, shine.lerp(glass, 0.45), SHINY)
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 84, 0.036, 0.012, 0.011, 0.006, frame, HeadKit.SATIN, 10)


## A ribbed tube along a path.
static func _hose(kit: HeadKit, path: PackedVector3Array, thick: float, color: Color) -> void:
	var line := HeadKit.smooth(path, 5)
	for i in line.size() - 1:
		kit.tube(line[i], line[i].lerp(line[i + 1], 0.72), thick, 8, color)
		kit.tube(line[i].lerp(line[i + 1], 0.66), line[i + 1], thick * 0.84, 8, color.darkened(0.3))


## A flower out of rings of petals, looking along z of `at`.
static func _flower(kit: HeadKit, at: Transform3D, size: float, color: Color, petals := 7) -> void:
	for i in 4:
		var part := 1.0 - i * 0.24
		kit.plate(HeadKit.star_shape(size * part, size * part * 0.74, petals), at.translated_local(Vector3(0, 0, size * (0.10 + i * 0.17))), color.darkened(0.22 - 0.08 * i) if i % 2 == 0 else color.lightened(0.05 * i), HeadKit.MATTE, size * 0.22, i * 25.0)


## A crown or tiara standing on the shell: at each angle how high its point is.
static func _crown(kit: HeadKit, points: Array[Vector3], base: float, band: float, color: Color, look: Vector2, lift: float, lean: float) -> void:
	for i in points.size():
		var row := points[i]
		var a := kit.on(row.x, base, lift)
		var b := kit.on(row.y, base, lift)
		var out := kit.out_of((row.x + row.y) * 0.5, base)
		out = Vector3(out.x, 0.0, out.z).normalized()
		var up := Vector3.UP * band + out * band * lean
		var tip := (a + b) * 0.5 + (Vector3.UP + out * lean) * row.z
		for way: float in [1.0, -1.0]:
			var shift := Vector3.ZERO if way > 0.0 else -out * 0.004
			var paint_it := color if way > 0.0 else color.darkened(0.3)
			kit.face([a + shift, b + shift, b + up + shift, a + up + shift], out * way, paint_it, look)
			kit.face([a + up + shift, b + up + shift, tip + shift], out * way, paint_it.lightened(0.12) if i % 2 == 0 else paint_it, look)


## A mask over the upper half of the face with holes for the eyes, which are drawn here.
static func _half_mask(kit: HeadKit, who: Dictionary, rows: Array[Vector3], color: Color, rim: Color, look: Vector2, loose: bool) -> void:
	kit.shell = PilotHeads.skull(who, true)
	kit.patch(rows, 0.0065, color, look, 0.007, 0.011)
	# The flat front of a shiny nose would throw the light back as a white square.
	PilotHeads.nose(kit, color, true, 0.004, HeadKit.MATTE)
	for side: float in [-1.0, 1.0]:
		var hole := PackedVector2Array([Vector2(0.021, -0.003), Vector2(0.010, 0.0105), Vector2(-0.006, 0.0135), Vector2(-0.022, 0.0115), Vector2(-0.027, 0.0065), Vector2(-0.015, -0.0085), Vector2(0.002, -0.0110), Vector2(0.014, -0.0090)])
		var at := kit.spot(side * 22.0, 0.001, 0.0085)
		kit.plate(_grown(hole if side > 0.0 else HeadKit.mirrored(hole), 1.22), at, rim, HeadKit.METAL, 0.003)
		kit.plate(hole if side > 0.0 else HeadKit.mirrored(hole), at.translated_local(Vector3(0, 0, 0.0008)), Color("1c1a22") if loose else (who.skin as Color).darkened(0.12))
	if not loose:
		PilotHeads.eyes(kit, who, true, 0.0105)


static func _grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point in shape:
		made.append(point * by)
	return made


## Twigs, for antennae and coral: a stem with short branches to both sides.
static func _twig(kit: HeadKit, path: PackedVector3Array, thick: float, count: int, long: float, color: Color) -> void:
	kit.strand(path, [thick, thick * 0.85, thick * 0.3], 1.0, color, HeadKit.MATTE, 5)
	var line := HeadKit.smooth(path, 8)
	for i in count:
		var k := int(lerpf(line.size() * 0.22, line.size() - 3.0, float(i) / maxf(1.0, count - 1.0)))
		var way := (line[k + 1] - line[k]).normalized()
		var side := way.cross(Vector3(0, 0, 1)).normalized() * (1.0 if i % 2 == 0 else -1.0)
		kit.strand([line[k], line[k] + (way * 0.6 + side) * long * 0.55, line[k] + (way * 1.3 + side * 1.1) * long], [thick * 0.6, thick * 0.5, thick * 0.15], 1.0, color, HeadKit.MATTE, 4, 0.14, Vector3.ZERO, 1)


# --- Helmets ---

static func _white(kit: HeadKit) -> void:
	_racing(kit, Color("eef4f8"), Color("23232f"), Color("556068"), Color("87c6c8"))
	kit.stripe(0.026, 0.066, -0.060, 0.0025, Color("5b6970"), HeadKit.SATIN)
	kit.patch([Vector3(-0.112, -26, 26), Vector3(-0.106, -28, 28)], 0.0025, Color("aeb6cd"))


static func _scrap(kit: HeadKit, rusty: bool) -> void:
	var iron := Color("643e34") if rusty else Color("7c8297")
	var one := Color("b14135") if rusty else Color("396ea2")
	var pale := Color("848d8d") if rusty else Color("9aa3a5")
	var yellow := Color("e7bf2f") if rusty else Color("eec933")
	var rim := Color("777d81") if rusty else Color("8f98ab")
	kit.shell = HELMET
	kit.wrap(20, iron)
	kit.patch([Vector3(-0.052, -70, 70), Vector3(0.056, -76, 76)], 0.0012, Color("3c2626") if rusty else Color("363b4a"))
	# Whatever was at hand, riveted together.
	kit.patch([Vector3(0.068, -32, 26), Vector3(0.128, -42, 34)], 0.0065, yellow, HeadKit.SATIN, 0.006)
	for place: Vector2 in [Vector2(-28, 0.074), Vector2(22, 0.074), Vector2(-35, 0.120), Vector2(28, 0.120)]:
		kit.knob(place.x, place.y, 0.0045, 0.0095, 0.003, Color("6b4a1c"), HeadKit.METAL, 6)
	kit.patch([Vector3(0.069, 34, 82), Vector3(0.122, 44, 98)], 0.0045, one, HeadKit.SATIN, 0.004)
	kit.patch([Vector3(0.069, -86, -40), Vector3(0.122, -98, -50)], 0.0045, one, HeadKit.SATIN, 0.004)
	kit.patch([Vector3(-0.030, 104, 160), Vector3(0.090, 108, 168)], 0.0045, pale, HeadKit.SATIN, 0.004)
	kit.patch([Vector3(-0.030, -160, -104), Vector3(0.090, -168, -108)], 0.0045, yellow if not rusty else one, HeadKit.SATIN, 0.004)
	kit.patch([Vector3(0.132, 0, 360), Vector3(0.149, 0, 360)], 0.003, pale, HeadKit.SATIN, 0.003)
	kit.patch([Vector3(-0.124, 26, 66), Vector3(-0.064, 24, 70)], 0.0055, one if not rusty else pale, HeadKit.SATIN, 0.005)
	kit.patch([Vector3(-0.128, -12, 23), Vector3(-0.066, -13, 21)], 0.0065, pale, HeadKit.SATIN, 0.006)
	kit.patch([Vector3(-0.124, -60, -15), Vector3(-0.064, -66, -16)], 0.0055, yellow if not rusty else one, HeadKit.SATIN, 0.005)
	for place: Vector2 in [Vector2(-8, -0.075), Vector2(17, -0.075), Vector2(-8, -0.118), Vector2(18, -0.118)]:
		kit.knob(place.x, place.y, 0.0038, 0.0092, 0.003, Color("3b3b47"), HeadKit.METAL, 6)
	# The window with two eyes that don't match.
	for bar: Array in [[0.055, 0.067, 78.0], [-0.063, -0.051, 74.0]]:
		kit.patch([Vector3(bar[0], -bar[2], bar[2]), Vector3(bar[1], -bar[2], bar[2])], 0.013, rim, HeadKit.METAL, 0.012)
	_both(kit, [Vector3(-0.055, 67, 76), Vector3(0.060, 71, 81)], 0.011, rim, HeadKit.METAL, 0.010)
	var glass := Color("2f3340") if rusty else Color("a9bcc6")
	kit.knob(26, 0.002, 0.034, 0.022, 0.022, rim, HeadKit.METAL, 14)
	kit.knob(26, 0.002, 0.026, 0.0225, 0.0, glass, SHINY, 14)
	kit.plate(HeadKit.round_shape(0.007, 0.007, 7), kit.spot(26, 0.002, 0.0232).translated_local(Vector3(0.008, 0.009, 0)), Color.WHITE)
	for size: float in [0.026, 0.017]:
		kit.decal([Vector2(-size, -size), Vector2(size, -size), Vector2(size, size), Vector2(-size, size)], -29, 0.002, 0.020 if size > 0.02 else 0.0205, rim if size > 0.02 else glass.darkened(0.15), HeadKit.METAL if size > 0.02 else SHINY, 0.020 if size > 0.02 else 0.0)
	# An ear with its antenna.
	kit.knob(94, -0.004, 0.036, 0.016, 0.016, Color("7d4a38") if rusty else Color("95632a"), HeadKit.SATIN, 12)
	kit.knob(94, -0.004, 0.022, 0.022, 0.006, rim, HeadKit.METAL, 10)
	kit.knob(-94, -0.004, 0.034, 0.014, 0.014, rim, HeadKit.METAL, 12)
	kit.tube(Vector3(0.143, -0.004, 0.010), Vector3(0.176, 0.170, 0.036), 0.0045, 6, rim, HeadKit.METAL)
	kit.tube(Vector3(0.175, 0.166, 0.0355), Vector3(0.179, 0.188, 0.039), 0.0075, 6, yellow if not rusty else Color("81552f"))
	if not rusty:
		kit.turned([Vector2(0.092, -0.196), Vector2(0.098, -0.186), Vector2(0.092, -0.140), Vector2(0.084, -0.132)], Vector3(0, 0, -0.012), 14, Color("6d7877"), HeadKit.METAL)
		kit.turned([Vector2(0.099, -0.172), Vector2(0.099, -0.162)], Vector3(0, 0, -0.012), 14, Color("4f5a5c"), HeadKit.METAL)


static func _astronaut(kit: HeadKit, gold: bool) -> void:
	var white := Color("f4f5f8")
	var orange := Color("f3711c")
	var brass := Color("d8a63c")
	kit.shell = GLOBE
	kit.wrap(22, white, HeadKit.SATIN)
	kit.turned([Vector2(0.098, -0.196), Vector2(0.104, -0.186), Vector2(0.096, -0.178), Vector2(0.104, -0.168), Vector2(0.096, -0.160), Vector2(0.104, -0.150), Vector2(0.092, -0.138)], Vector3(0, 0, -0.006), 16, Color("9da1b2"), HeadKit.SATIN)
	var window: Array[Vector3] = [Vector3(-0.082, -30, 30), Vector3(-0.066, -48, 48), Vector3(-0.030, -63, 63), Vector3(0.015, -67, 67), Vector3(0.055, -62, 62), Vector3(0.085, -47, 47), Vector3(0.098, -28, 28)]
	for ring: Array in [[1.24, 0.0100, 0.004, white if gold else orange], [1.12, 0.0100, 0.0080, brass]]:
		var rows: Array[Vector3] = []
		for row in window:
			rows.append(Vector3(0.008 + (row.x - 0.008) * float(ring[0]), row.y * float(ring[0]) * 0.99, row.z * float(ring[0]) * 0.99))
		kit.patch(rows, float(ring[2]), ring[3], GILT if ring[3] == brass else HeadKit.SATIN, float(ring[1]))
	# Space in the glass, and a planet.
	kit.patch(window, 0.0130, BLACK, SHINY, 0.004)
	kit.patch([Vector3(-0.076, -30, 30), Vector3(-0.064, -46, 46), Vector3(-0.030, -52, 52)], 0.0158, Color("2b4f86"), HeadKit.glow(0.55), 0.0, -0.016)
	kit.patch([Vector3(-0.031, -52, 52), Vector3(-0.024, -52, 52)], 0.0166, Color("6fb4e8"), HeadKit.glow(0.8), 0.0, -0.016)
	kit.patch([Vector3(-0.020, -64, -50), Vector3(0.020, -65, -40), Vector3(0.055, -60, -14), Vector3(0.084, -44, 20)], 0.0162, Color("f2c342"), SHINY)
	kit.patch([Vector3(0.010, -56, -52), Vector3(0.050, -50, -40), Vector3(0.074, -38, -10)], 0.0182, Color("fff0a0"), SHINY)
	kit.knob(28, 0.030, 0.010, 0.0170, 0.0, Color("5b9fdc"), HeadKit.glow(0.8), 8)
	if gold:
		_both(kit, [Vector3(-0.040, 58, 66), Vector3(0.030, 60, 67), Vector3(0.070, 50, 60)], 0.0164, brass, SHINY)
		for place: Vector3 in [Vector3(20, 0.044, 0.016), Vector3(-26, -0.004, 0.024)]:
			kit.decal(HeadKit.star_shape(place.z, place.z * 0.18, 4), place.x, place.y, 0.0195, Color("fff6d8"), HeadKit.glow(1.6))
		_both(kit, [Vector3(0.112, 10, 32), Vector3(0.140, 14, 48)], 0.0025, orange, HeadKit.SATIN)
		_both(kit, [Vector3(0.100, 52, 82), Vector3(0.138, 60, 100)], 0.0025, orange, HeadKit.SATIN)
		kit.patch([Vector3(-0.126, -58, 58), Vector3(-0.106, -62, 62)], 0.0035, orange, HeadKit.SATIN)
	else:
		_both(kit, [Vector3(0.050, 82, 112), Vector3(0.080, 76, 116), Vector3(0.106, 74, 118)], 0.0025, orange, HeadKit.SATIN)
		_both(kit, [Vector3(-0.112, 66, 84), Vector3(-0.076, 72, 88)], 0.0025, orange, HeadKit.SATIN)
		for i in 3:
			kit.patch([Vector3(-0.122 + i * 0.009, -34, -20), Vector3(-0.118 + i * 0.009, -34, -20)], 0.0045, Color("3e4555"))
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 92, -0.012, 0.046, 0.016, 0.018, white if gold else orange, HeadKit.SATIN, 12)
		kit.knob(side * 92, -0.012, 0.026, 0.0205, 0.005, Color("787f8c"), HeadKit.METAL, 10)
		if side > 0.0 and not gold:
			continue
		var box := kit.spot(side * 74, 0.092, 0.018)
		kit.box(Vector3(side * 0.150, 0.082, -0.075), Vector3(0.036, 0.052, 0.040), Color("8f98a6"), HeadKit.SATIN, Basis.IDENTITY, 0.004)
		kit.bar(box.origin * 0.85, Vector3(side * 0.150, 0.082, -0.060), 0.014, Color("6b717f"))
		for up: float in [0.013, -0.013]:
			kit.tube(Vector3(side * 0.150, 0.082 + up, -0.092), Vector3(side * 0.150, 0.082 + up, -0.099), 0.0095, 8, Color("fff3b8"), HeadKit.glow(1.7))
	if gold:
		_hose(kit, [Vector3(0.165, -0.020, 0.030), Vector3(0.196, -0.070, 0.060), Vector3(0.176, -0.150, 0.070), Vector3(0.120, -0.205, 0.075)], 0.016, Color("9c8a70"))
	else:
		_hose(kit, [Vector3(0.165, -0.016, 0.030), Vector3(0.200, -0.050, 0.060), Vector3(0.196, -0.125, 0.030), Vector3(0.150, -0.195, -0.070), Vector3(0.060, -0.232, -0.160), Vector3(-0.050, -0.232, -0.165), Vector3(-0.125, -0.190, -0.105), Vector3(-0.125, -0.120, -0.060)], 0.018, Color("bba584"))
		kit.tube(Vector3(0.036, -0.234, -0.167), Vector3(-0.028, -0.234, -0.170), 0.021, 8, Color("e8dcc4"), HeadKit.SATIN)


static func _screen(kit: HeadKit) -> void:
	var cyan := Color("55f3eb")
	kit.shell = SMOOTH
	kit.wrap(20, Color("394149"), HeadKit.SATIN)
	kit.patch([Vector3(-0.130, -34, 34), Vector3(-0.104, -52, 52), Vector3(-0.040, -64, 64), Vector3(0.030, -66, 66), Vector3(0.062, -60, 60), Vector3(0.076, -46, 46)], 0.0022, Color("0b0b10"), SHINY)
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 24, 0.008, 0.0125, 0.0045, 0.0, cyan, HeadKit.glow(1.9), 8)
		kit.knob(side * 96, 0.000, 0.034, 0.012, 0.014, Color("22262f"), HeadKit.SATIN, 12)
		kit.knob(side * 96, 0.000, 0.020, 0.018, 0.006, Color("424c56"), HeadKit.METAL, 10)
		for up: float in [0.030, -0.026, -0.060]:
			kit.knob(side * 88, up, 0.005, 0.014, 0.006, cyan, HeadKit.glow(1.4), 6)
	kit.patch([Vector3(-0.062, -11, 11), Vector3(-0.054, -11, 11)], 0.0045, cyan, HeadKit.glow(1.9))
	kit.turned([Vector2(0.062, -0.180), Vector2(0.066, -0.170), Vector2(0.060, -0.162), Vector2(0.066, -0.152), Vector2(0.060, -0.144), Vector2(0.064, -0.120)], Vector3(0, 0, 0.004), 12, Color("22202c"), HeadKit.SATIN)


## Four of a kind. `kind` is antenna, scratched, smooth or nothing.
static func _robot(kit: HeadKit, kind: String) -> void:
	var cream := {"scratched": Color("ddd8ba"), "smooth": Color("f6f5e2")}.get(kind, Color("f0efd2")) as Color
	var shade := Color("cac1a7")
	var look := SHINY if kind in ["smooth", "antenna"] else HeadKit.SATIN
	var dark := Color("3b3b47")
	kit.shell = JAW
	kit.wrap(16, shade.lightened(0.15 if kind == "smooth" else 0.0), look)
	if kind == "smooth":
		kit.patch([Vector3(-0.134, -20, 20), Vector3(-0.112, -26, 26)], 0.004, Color("4a4c58"), HeadKit.METAL, 0.003)
	else:
		kit.patch([Vector3(-0.136, -26, 26), Vector3(-0.106, -30, 30)], 0.004, cream, look, 0.003)
		for x: float in [-15.0, -5.0, 5.0, 15.0]:
			kit.patch([Vector3(-0.131, x - 2.6, x + 2.6), Vector3(-0.112, x - 2.6, x + 2.6)], 0.0055, Color("16161e"))
	for x: float in [58.0, 68.0, 78.0]:
		_both(kit, [Vector3(-0.114, x - 2.6, x + 2.6), Vector3(-0.095, x - 2.6, x + 2.6)], 0.002, Color("16161e"))
	kit.shell = CRANIUM
	kit.wrap(20, cream, look)
	kit.stripe(0.024, 0.030, -0.050, 0.002, Color("3981ba") if kind == "antenna" else Color("316b9f"), look)
	# The eye.
	kit.knob(0, 0.004, 0.043, 0.010, 0.014, STEEL, HeadKit.METAL, 16)
	kit.knob(0, 0.004, 0.035, 0.012, 0.004, Color("2a1016"), HeadKit.SATIN, 16)
	kit.knob(0, 0.004, 0.029, 0.0128, 0.0, Color("d0202c") if kind != "antenna" else Color("a81a2a"), HeadKit.glow(1.1), 14)
	if kind == "smooth":
		kit.knob(0, 0.004, 0.018, 0.0136, 0.0, Color("3a0c16"), HeadKit.SATIN, 12)
	elif kind == "antenna":
		kit.knob(0, 0.004, 0.020, 0.0136, 0.0, Color("6a0f1c"), HeadKit.SATIN, 12)
		kit.knob(0, 0.004, 0.013, 0.0142, 0.0, Color("e8404a"), HeadKit.glow(1.5), 10)
	else:
		kit.knob(0, 0.004, 0.017, 0.0136, 0.0, Color("ff5a4c"), HeadKit.glow(2.0), 12)
	kit.plate(HeadKit.round_shape(0.0045, 0.0045, 6), kit.spot(0, 0.004, 0.015).translated_local(Vector3(0.010, 0.013, 0)), Color("ffd8d8"), HeadKit.glow(1.6))
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 95, 0.000, 0.038, 0.012, 0.016, cream, look, 12)
		kit.knob(side * 95, 0.000, 0.023, 0.0125, 0.0, dark if kind in ["", "scratched"] else shade, HeadKit.SATIN, 10)
	if kind == "antenna":
		kit.tube(Vector3(0.118, 0.006, 0.010), Vector3(0.158, 0.108, 0.034), 0.0095, 8, cream, look, 0.007)
		kit.tube(Vector3(0.158, 0.108, 0.034), Vector3(0.172, 0.146, 0.042), 0.0105, 8, Color("316b9f"), HeadKit.SATIN)
	elif kind == "smooth":
		kit.tube(Vector3(0.118, 0.006, 0.010), Vector3(0.164, 0.142, 0.040), 0.0095, 8, cream, look, 0.004)
		kit.tube(Vector3(0.164, 0.142, 0.040), Vector3(0.172, 0.166, 0.045), 0.0062, 8, Color("2a3a5a"), HeadKit.SATIN)
	var lines: Array[Vector4] = []
	if kind == "":
		lines = [Vector4(34, 0.082, 42, 0.050), Vector4(8, 0.110, 3, 0.080)]
	elif kind == "scratched":
		lines = [Vector4(30, 0.090, 54, 0.062), Vector4(50, 0.094, 34, 0.056), Vector4(42, 0.076, 78, 0.082), Vector4(62, 0.030, 76, 0.016), Vector4(-34, 0.084, -48, 0.050), Vector4(-30, -0.030, -44, -0.052), Vector4(-40, -0.030, -30, -0.056), Vector4(24, -0.066, 38, -0.050)]
	for line in lines:
		var middle := kit.on((line.x + line.z) * 0.5 + 2.0, (line.y + line.w) * 0.5, 0.0016)
		kit.strand([kit.on(line.x, line.y, 0.0012), middle, kit.on(line.z, line.w, 0.0012)], [0.0008, 0.0026, 0.0008], 0.4, Color("7b726f"), HeadKit.MATTE, 4, 0.0)
	# What holds it up.
	kit.tube(Vector3(0, -0.185, 0.010), Vector3(0, -0.060, 0.022), 0.038, 10, dark, HeadKit.METAL)
	for x: float in [-1.0, 1.0]:
		kit.tube(Vector3(x * 0.050, -0.180, 0.000), Vector3(x * 0.056, -0.050, 0.040), 0.009, 6, STEEL, HeadKit.METAL)
		kit.strand([Vector3(x * 0.040, -0.180, -0.036), Vector3(x * 0.050, -0.140, -0.040), Vector3(x * 0.036, -0.100, -0.020)], [0.007, 0.007, 0.007], 1.0, Color("22202c"), HeadKit.SATIN)
	if kind == "scratched":
		kit.strand([Vector3(0.062, -0.175, 0.010), Vector3(0.084, -0.130, 0.036), Vector3(0.060, -0.070, 0.060)], [0.006, 0.006, 0.006], 1.0, Color("a02c30"), HeadKit.SATIN)
		kit.strand([Vector3(0.050, -0.178, 0.040), Vector3(0.096, -0.110, 0.066), Vector3(0.066, -0.040, 0.074)], [0.007, 0.007, 0.007], 1.0, Color("22202c"), HeadKit.SATIN)


static func _desert(kit: HeadKit) -> void:
	var cloth: Array[Color] = [Color("c9b282"), Color("ae9262"), Color("937554")]
	kit.shell = HeadKit.grown(PilotHeads.MAN, 0.005)
	kit.wrap(16, Color("937554"))
	kit.patch([Vector3(-0.128, 58, 302), Vector3(-0.060, 72, 288), Vector3(0.010, 80, 280)], 0.006, cloth[1], HeadKit.MATTE, 0.006)
	# Leather over nose and mouth, with the filters in it.
	kit.patch([Vector3(-0.132, -46, 46), Vector3(-0.110, -62, 62), Vector3(-0.060, -74, 74), Vector3(-0.022, -70, 70)], 0.010, Color("4e2f26"), HeadKit.SATIN, 0.010)
	kit.strand([kit.on(0, 0.000, 0.006), kit.on(0, -0.034, 0.026), kit.on(0, -0.070, 0.030), kit.on(0, -0.105, 0.016)], [0.014, 0.022, 0.030, 0.026], 0.75, Color("5c392d"), HeadKit.SATIN, 8, 0.12, Vector3(0, 0, -1))
	for filter: Vector3 in [Vector3(44, -0.074, 0.032), Vector3(-44, -0.074, 0.030), Vector3(0, -0.092, 0.019)]:
		var lift := 0.036 if filter.x != 0.0 else 0.046
		kit.knob(filter.x, filter.y, filter.z, lift, 0.032, Color("836349"), HeadKit.METAL, 12)
		kit.knob(filter.x, filter.y, filter.z * 0.76, lift + 0.0008, 0.0, Color("4b2d29"), HeadKit.SATIN, 12)
		for i in 3:
			kit.plate([Vector2(-filter.z * 0.6, -0.0018), Vector2(filter.z * 0.6, -0.0018), Vector2(filter.z * 0.6, 0.0018), Vector2(-filter.z * 0.6, 0.0018)], kit.spot(filter.x, filter.y, lift + 0.0016).translated_local(Vector3(0, (i - 1) * filter.z * 0.42, 0)), Color("9f7f5c"))
	# Goggles.
	kit.patch([Vector3(-0.012, -180, 180), Vector3(0.026, -180, 180)], 0.0095, Color("4d3125"), HeadKit.MATTE, 0.006)
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 23.5, 0.008, 0.034, 0.028, 0.026, Color("c08c3c"), GILT, 14)
		kit.knob(side * 23.5, 0.008, 0.027, 0.0285, 0.0, Color("1f5a30"), HeadKit.glow(0.45), 14)
		kit.plate(HeadKit.round_shape(0.007, 0.005, 7), kit.spot(side * 23.5, 0.008, 0.0292).translated_local(Vector3(0.008, 0.011, 0)), Color("9adca0"), HeadKit.glow(0.9))
	kit.bar(kit.on(9, 0.010, 0.020), kit.on(-9, 0.010, 0.020), 0.012, Color("c08c3c"), GILT)
	# The turban, wound round and round.
	kit.shell = WRAPPED
	kit.patch([Vector3(0.030, 0, 360), Vector3(0.150, 0, 360)], 0.000, cloth[1], HeadKit.MATTE, 0.004)
	for i in 7:
		var low := 0.026 + i * 0.0165
		kit.to = Transform3D(Basis.from_euler(Vector3(0.05 if i % 2 == 0 else -0.02, 0, 0.13 if i % 2 == 0 else -0.06)), Vector3.ZERO)
		kit.patch([Vector3(low, -180, 180), Vector3(low + 0.010, -180, 180), Vector3(low + 0.021, -180, 180)], 0.007 - i * 0.0004, cloth[i % 3], HeadKit.MATTE, 0.007)
	kit.to = Transform3D.IDENTITY
	for i in 3:
		kit.turned([Vector2(0.080 + i * 0.006, -0.200 + i * 0.002), Vector2(0.096 - i * 0.003, -0.186 + i * 0.022), Vector2(0.074, -0.156 + i * 0.020)], Vector3(0.002 * i, 0, -0.012), 12, cloth[(i + 1) % 3])
	kit.strand([Vector3(0.060, 0.010, 0.100), Vector3(0.130, -0.020, 0.130), Vector3(0.172, -0.090, 0.120), Vector3(0.140, -0.160, 0.110), Vector3(0.150, -0.215, 0.125)], [0.014, 0.022, 0.024, 0.022, 0.010], 0.22, cloth[0], HeadKit.MATTE, 6, 0.2, Vector3(0.3, 0, 1))
	kit.strand([Vector3(-0.070, -0.150, 0.050), Vector3(-0.130, -0.135, 0.090), Vector3(-0.190, -0.150, 0.100), Vector3(-0.250, -0.140, 0.120)], [0.014, 0.018, 0.022, 0.020], 0.22, cloth[2], HeadKit.MATTE, 6, 0.2, Vector3(0, 0.4, 1))


static func _knight(kit: HeadKit) -> void:
	kit.shell = BUCKET
	kit.wrap(18, Color("4f697f"), HeadKit.METAL, func(angle: float, _high: float) -> Color: return Color("4f697f") if absf(angle) < 62.0 else Color("3c5268") if absf(angle) < 118.0 else Color("334157"))
	kit.patch([Vector3(0.096, -180, 180), Vector3(0.118, -180, 180)], 0.005, GOLD, GILT, 0.005)
	kit.patch([Vector3(-0.151, -7, 7), Vector3(0.100, -7, 7)], 0.008, GOLD, GILT, 0.008)
	kit.patch([Vector3(-0.012, -62, 62), Vector3(0.040, -62, 62)], 0.007, GOLD, GILT, 0.007)
	kit.patch([Vector3(0.002, -54, 54), Vector3(0.027, -54, 54)], 0.0095, BLACK)
	kit.patch([Vector3(0.010, -48, 48), Vector3(0.019, -48, 48)], 0.0105, Color("a045ff"), HeadKit.glow(1.8))
	_both(kit, [Vector3(-0.150, 74, 80), Vector3(0.096, 74, 80)], 0.004, Color("5f7c94"), HeadKit.METAL, 0.004)
	for row in 4:
		for i in 4:
			for side: float in [-1.0, 1.0]:
				kit.knob(side * (18.0 + i * 11.0 + (row % 2) * 4.0), -0.040 - row * 0.022, 0.0036, 0.0012, 0.0, BLACK, HeadKit.MATTE, 6)
	kit.strand([Vector3(0.000, 0.130, -0.010), Vector3(0.000, 0.190, -0.024), Vector3(0.008, 0.232, 0.020), Vector3(0.020, 0.232, 0.090), Vector3(0.034, 0.196, 0.150), Vector3(0.044, 0.140, 0.178)], [0.006, 0.022, 0.038, 0.042, 0.032, 0.0], 0.30, Color("a359ce"), HeadKit.MATTE, 6, 0.28, Vector3(0.4, 0.6, 0.0))
	kit.strand([Vector3(0.000, 0.130, -0.010), Vector3(0.000, 0.196, -0.026), Vector3(0.010, 0.246, 0.020), Vector3(0.024, 0.246, 0.092), Vector3(0.040, 0.206, 0.158)], [0.004, 0.005, 0.005, 0.004, 0.0], 1.0, Color("e2b0f4"))


## The two with a round helm and a plume that flows.
static func _helm(kit: HeadKit, gold: bool) -> void:
	var steel := Color("4f697f") if gold else Color("466079")
	var purple: Array[Color] = [Color("6e3b9f"), Color("a359ce"), Color("5c2f8a"), Color("8a4ab8")]
	kit.shell = HELM
	kit.wrap(18, steel, HeadKit.METAL, func(angle: float, high: float) -> Color: return Color("334157") if absf(angle) > 96.0 and high < 0.0 else steel)
	if gold:
		kit.stripe(0.0095, 0.040, -0.040, 0.009, GOLD, GILT)
		_both(kit, [Vector3(0.018, 0, 62), Vector3(0.044, 0, 66)], 0.007, BLACK)
		# The brow, low in the middle and rising to the temples.
		kit.patch([Vector3(0.026, -84, 84), Vector3(0.044, -86, 86)], 0.013, GOLD, GILT, 0.012, 0.022)
		kit.patch([Vector3(-0.012, -66, 66), Vector3(-0.001, -68, 68)], 0.011, GOLD, GILT, 0.010, 0.014)
		_both(kit, [Vector3(0.006, 10, 44), Vector3(0.016, 9, 50), Vector3(0.024, 26, 52)], 0.0090, Color("b24dff"), HeadKit.glow(1.7))
		kit.patch([Vector3(-0.150, -5, 5), Vector3(-0.060, -7, 7), Vector3(0.034, -6, 6)], 0.015, GOLD, GILT, 0.014)
		_both(kit, [Vector3(-0.142, 30, 35), Vector3(-0.044, 38, 43), Vector3(-0.034, 38, 74), Vector3(-0.026, 38, 76)], 0.006, GOLD, GILT, 0.006)
		_both(kit, [Vector3(-0.118, 74, 80), Vector3(-0.010, 78, 84)], 0.006, GOLD, GILT, 0.006)
	else:
		kit.stripe(0.007, 0.050, -0.040, 0.009, Color("8fa9bd"), HeadKit.METAL)
		kit.patch([Vector3(-0.148, -56, 56), Vector3(-0.060, -72, 72), Vector3(0.000, -76, 76)], 0.007, Color("587187"), HeadKit.METAL, 0.007)
		kit.patch([Vector3(0.000, -78, 78), Vector3(0.046, -80, 80)], 0.004, Color("28364c"), HeadKit.METAL)
		kit.patch([Vector3(0.008, -70, 70), Vector3(0.034, -72, 72)], 0.0065, Color("d050ff"), HeadKit.glow(1.7))
		kit.patch([Vector3(0.018, -26, 10), Vector3(0.028, -34, 16)], 0.0075, Color("ffb8ff"), HeadKit.glow(1.9))
		kit.patch([Vector3(0.036, -82, 82), Vector3(0.052, -84, 84)], 0.012, Color("7494ab"), HeadKit.METAL, 0.010, 0.006)
		kit.patch([Vector3(-0.150, -4, 4), Vector3(0.004, -5, 5)], 0.013, Color("9a62d0"), HeadKit.METAL, 0.010)
		for row in 4:
			for i in 3:
				for side: float in [-1.0, 1.0]:
					kit.knob(side * (20.0 + i * 12.0 + (row % 2) * 5.0), -0.030 - row * 0.022, 0.0036, 0.0085, 0.0, BLACK, HeadKit.MATTE, 6)
	kit.tube(Vector3(0, 0.140, 0.010), Vector3(0, 0.166, 0.014), 0.016, 8, GOLD if gold else Color("28364c"), GILT)
	for i in 9:
		var x := (i - 4) * 0.022
		var late := absf(i - 4.0)
		var path: PackedVector3Array = [Vector3(0, 0.150, 0.012), Vector3(x * 0.35, 0.218 - late * 0.004, 0.026), Vector3(x * 0.9, 0.218 - late * 0.010, 0.110), Vector3(x * 1.2, 0.140 - late * 0.014, 0.176), Vector3(x * 1.3, 0.010 + late * 0.008, 0.196)]
		if not gold:
			path = [Vector3(0, 0.150, 0.012), Vector3(x * 0.30, 0.206 - late * 0.004, 0.034), Vector3(x * 0.7, 0.214 - late * 0.010, 0.110), Vector3(x * 1.1, 0.178 - late * 0.012, 0.190), Vector3(x * 1.5, 0.130 - late * 0.010 + 0.02 * (i % 2), 0.265)]
		kit.strand(path, [0.010, 0.022, 0.026, 0.020, 0.0], 0.6, purple[i % 4])


static func _fox(kit: HeadKit, kind: String) -> void:
	var red := {"dark": Color("ae232b"), "gold": Color("ee2329")}.get(kind, Color("c5252a")) as Color
	var deep := Color("7f1422") if kind != "gold" else Color("a01622")
	var line := Color("f3ca74") if kind != "" else Color("e6ae5a")
	var look := SHINY if kind == "gold" else HeadKit.SATIN
	# The hood behind it, closed under the chin.
	kit.shell = HOOD
	var cloth := Color("2a2d37") if kind != "dark" else Color("23252e")
	var opening: Array[Vector3] = [Vector3(-0.200, 0, 360), Vector3(-0.150, 0, 360), Vector3(-0.1495, 26, 334), Vector3(-0.120, 58, 302), Vector3(-0.060, 74, 286), Vector3(0.020, 78, 282), Vector3(0.080, 78, 282), Vector3(0.110, 70, 290), Vector3(0.130, 50, 310), Vector3(0.140, 0, 360), Vector3(0.155, 0, 360)]
	kit.patch(opening, 0.0, cloth, HeadKit.MATTE, 0.012)
	kit.inside_out = true
	kit.patch(opening, -0.012, Color("121218"))
	kit.inside_out = false
	kit.shell = PilotHeads.MAN
	kit.wrap(12, Color("121218"))
	kit.shell = HOOD
	for side: float in [-1.0, 1.0]:
		if kind == "gold":
			kit.strand([kit.on(side * 26, -0.150, 0.002), kit.on(side * 58, -0.120, 0.002), kit.on(side * 74, -0.060, 0.002), kit.on(side * 78, 0.020, 0.002), kit.on(side * 77, 0.080, 0.002), kit.on(side * 56, 0.126, 0.002), kit.on(0, 0.140, 0.002)], [0.005, 0.005], 1.0, line, GILT, 5)
		kit.strand([kit.on(side * 100, -0.150, 0.003), kit.on(side * 50, -0.166, 0.003), kit.on(side * 16, -0.186, 0.003), kit.on(side * 12, -0.200, 0.003)], [0.0042, 0.0042], 1.0, line, GILT, 5)
		if kind != "gold":
			kit.strand([kit.on(side * 34, -0.190, 0.004), kit.on(side * 6, -0.200, 0.014)], [0.005, 0.006], 1.0, Color("e6e8ee"), HeadKit.MATTE, 5)
			kit.strand([Vector3(0, -0.200, -0.108), Vector3(side * 0.014, -0.225, -0.128), Vector3(side * 0.018, -0.285, -0.135)], [0.006, 0.006, 0.005], 1.0, Color("e6e8ee"), HeadKit.MATTE, 5)
	# The mask itself.
	kit.shell = FOX
	kit.wrap(18, red, look, func(angle: float, high: float) -> Color: return deep if high < -0.045 and absf(angle) > 20.0 or absf(angle) > 78.0 else red.darkened(0.12) if absf(angle) > 46.0 and high < 0.03 else red)
	kit.strand([kit.on(0, 0.030, -0.006), kit.on(0, -0.010, 0.012), Vector3(0, -0.044, -0.170), Vector3(0, -0.062, -0.176)], [0.014, 0.020, 0.018, 0.010], 0.8, red.lightened(0.10), look, 6, 0.10, Vector3(0, 0, -1))
	kit.blob(Vector3(0, -0.074, -0.132), Vector3(0.040, 0.030, 0.036), deep.lightened(0.08), look, Basis.IDENTITY, 8, 4)
	kit.blob(Vector3(0, -0.050, -0.178), Vector3(0.012, 0.009, 0.009), BLACK, SHINY, Basis.IDENTITY, 7, 3)
	if kind == "gold":
		kit.patch([Vector3(0.048, -12, 12), Vector3(0.062, -26, 20), Vector3(0.082, -24, 16)], 0.0025, Color("ff9c94"), SHINY)
		kit.patch([Vector3(0.066, -18, 2), Vector3(0.078, -16, 0)], 0.0035, Color.WHITE, SHINY)
	for side: float in [-1.0, 1.0]:
		var eye := PackedVector2Array([Vector2(0.026, -0.012), Vector2(0.010, 0.004), Vector2(-0.014, 0.013), Vector2(-0.032, 0.017), Vector2(-0.022, 0.001), Vector2(0.000, -0.010)])
		var at := kit.spot(side * 27.0, 0.006, 0.0025)
		kit.plate(_grown(eye if side > 0.0 else HeadKit.mirrored(eye), 1.30), at, line, GILT)
		kit.plate(eye if side > 0.0 else HeadKit.mirrored(eye), at.translated_local(Vector3(0, 0, 0.0014)), BLACK)
		kit.strand([Vector3(side * 0.004, -0.092, -0.166), Vector3(side * 0.032, -0.090, -0.150), Vector3(side * 0.056, -0.066, -0.116)], [0.0034, 0.0040, 0.0008], 0.7, BLACK)
		# Fox ears, black inside.
		var ear := PackedVector3Array([Vector3(side * 0.016, 0.088, -0.064), Vector3(side * 0.094, 0.052, -0.044), Vector3(side * 0.058, 0.078, 0.000), Vector3(side * 0.078, 0.206, -0.020)])
		for corners: Array in [[0, 1, 3], [1, 2, 3], [2, 0, 3]]:
			kit.face([ear[corners[0]], ear[corners[1]], ear[corners[2]]], ear[corners[0]] + ear[corners[1]] - ear[2] - ear[0] + Vector3(0, 0, -0.02) if corners[0] == 0 else ear[corners[0]] + ear[corners[1]] - ear[0] - ear[1] + (Vector3(side * 0.05, 0, 0) if corners[0] == 1 else Vector3(-side * 0.05, 0, 0.02)), red if corners[0] == 0 else deep, look)
		var middle := (ear[0] + ear[1] + ear[3]) / 3.0 + Vector3(0, -0.012, 0)
		kit.face([middle + (ear[0] - middle) * 0.66 + Vector3(0, 0, -0.003), middle + (ear[1] - middle) * 0.66 + Vector3(0, 0, -0.003), middle + (ear[3] - middle) * 0.66 + Vector3(0, 0, -0.003)], Vector3(0, 0, -1), Color("191922"))
		match kind:
			"":
				kit.strand([kit.on(side * 7, 0.040, 0.002), kit.on(side * 9, 0.070, 0.002), kit.on(side * 16, 0.100, 0.002)], [0.0028, 0.0028, 0.0008], 0.6, line, GILT, 4)
				kit.decal([Vector2(-0.012, -0.004), Vector2(0.008, 0.002), Vector2(0.012, 0.012), Vector2(-0.006, 0.006)], side * 22, 0.046, 0.0025, line, GILT, 0.0, side * -8.0)
				for i in 3:
					kit.strand([kit.on(side * 76, 0.000 - i * 0.017, 0.002), kit.on(side * 58, -0.016 - i * 0.014, 0.003), kit.on(side * (42 - i * 2), -0.024 - i * 0.012, 0.002)], [0.0062, 0.0050, 0.0008], 0.35, Color("f6f5f7"), HeadKit.MATTE, 4, 0.05)
			"dark":
				kit.strand([kit.on(side * 6, 0.034, 0.002), kit.on(side * 6, 0.060, 0.002), kit.on(side * 15, 0.084, 0.002), kit.on(side * 23, 0.074, 0.002), kit.on(side * 19, 0.062, 0.002)], [0.0024, 0.0030, 0.0030, 0.0026, 0.0010], 0.6, line, GILT, 4)
				kit.strand([kit.on(side * 34, 0.034, 0.002), kit.on(side * 38, 0.058, 0.002), kit.on(side * 48, 0.068, 0.002)], [0.0026, 0.0028, 0.0008], 0.6, line, GILT, 4)
				for i in 3:
					kit.strand([kit.on(side * 74, 0.004 - i * 0.017, 0.002), kit.on(side * 62, -0.018 - i * 0.012, 0.002), kit.on(side * 50, -0.014 - i * 0.014, 0.002), kit.on(side * (38 - i * 2), -0.028 - i * 0.012, 0.002)], [0.0010, 0.0028, 0.0030, 0.0008], 0.6, line, GILT, 4)
			"gold":
				kit.strand([kit.on(side * 8, 0.030, 0.002), kit.on(side * 26, 0.040, 0.002), kit.on(side * 52, 0.056, 0.002)], [0.0034, 0.0034, 0.0008], 0.6, line, GILT, 4)
				for i in 2:
					kit.strand([kit.on(side * 76, 0.000 - i * 0.018, 0.002), kit.on(side * 62, -0.024 - i * 0.012, 0.003), kit.on(side * 44, -0.030 - i * 0.012, 0.002)], [0.0050, 0.0040, 0.0008], 0.35, Color("f6e0dc") if i == 0 else line, SHINY, 4, 0.05)


static func _cat(kit: HeadKit, who: Dictionary, white: bool, loose: bool) -> void:
	var pink := Color("fd96ca") if white else Color("ee6aa6")
	_racing(kit, pink, Color("321a5c"), Color("942d64"), Color("8a5cf0"), SHINY if white else HeadKit.SATIN)
	kit.patch([Vector3(-0.122, -180, 180), Vector3(-0.106, -180, 180), Vector3(-0.084, -180, 180)], 0.0025, pink.darkened(0.22), HeadKit.SATIN)
	kit.patch([Vector3(-0.124, -34, 34), Vector3(-0.076, -30, 30)], 0.0045, pink.lightened(0.10), HeadKit.SATIN, 0.004)
	for i in 1 if white else 4:
		kit.patch([Vector3(-0.112 + i * 0.008, -16, 16), Vector3(-0.108 + i * 0.008, -16, 16)], 0.0058, Color("681649"))
	kit.patch([Vector3(0.076, -30, 30), Vector3(0.140, -62, 62)], 0.003, pink.lightened(0.22), SHINY, 0.002)
	for side: float in [-1.0, 1.0]:
		kit.strand([Vector3(side * 0.074, 0.098, -0.030), Vector3(side * 0.092, 0.142, -0.024), Vector3(side * 0.108, 0.188, 0.004)], [0.034, 0.024, 0.0], 0.62, pink, HeadKit.SATIN, 6, 0.20, Vector3(side * 0.3, 0, -1))
	if loose:
		return
	var braid_side := -1.0 if white else 1.0
	PilotHeads.shoulder_braid(kit, braid_side, who.hair, 0.032, Vector3(0.050, -0.120, 0.074))
	for at: Vector3 in [Vector3(0.094, -0.140, 0.052), Vector3(0.086, -0.366, -0.158)]:
		for way: float in [-1.0, 1.0]:
			kit.blob(Vector3(at.x * braid_side + way * 0.022, at.y + 0.004, at.z - 0.030), Vector3(0.018, 0.012, 0.007), Color("f06aa4"), HeadKit.MATTE, Basis(Vector3.BACK, way * 0.5), 6, 2)
		kit.blob(Vector3(at.x * braid_side, at.y, at.z - 0.034), Vector3(0.008, 0.008, 0.007), Color("d23c80"), HeadKit.MATTE, Basis.IDENTITY, 6, 2)


static func _jet(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	kit.shell = HeadKit.grown(PilotHeads.skull(who, false), 0.002)
	if not loose:
		kit.wrap(16, who.skin)
	kit.shell = HELMET
	var olive := Color("66764e")
	kit.patch([Vector3(-0.136, 78, 282), Vector3(-0.090, 70, 290), Vector3(-0.020, 62, 298), Vector3(0.040, 62, 298), Vector3(0.056, 52, 308), Vector3(0.062, 0, 360), Vector3(0.149, 0, 360)], 0.0, olive, HeadKit.MATTE, 0.020)
	_both(kit, [Vector3(-0.128, 72, 82), Vector3(-0.020, 60, 72), Vector3(0.044, 60, 70)], 0.005, Color("393c2c"), HeadKit.MATTE, 0.005)
	kit.patch([Vector3(0.054, -66, 66), Vector3(0.068, -66, 66)], 0.006, Color("2a2c26"), HeadKit.MATTE, 0.006)
	_both(kit, [Vector3(0.070, 0, 13), Vector3(0.100, 16, 34), Vector3(0.136, 50, 88)], 0.003, Color("d9e0dc"))
	_both(kit, [Vector3(-0.100, 110, 114), Vector3(0.080, 116, 121)], 0.003, Color("414732"))
	kit.patch([Vector3(-0.030, -62, 62), Vector3(-0.010, -66, 66), Vector3(0.056, -66, 66)], 0.0005, Color("1c1e2a"), SHINY, 0.022)
	kit.patch([Vector3(-0.016, 0, 16), Vector3(0.050, -40, -22)], 0.0022, Color("7d92a2"), SHINY)
	kit.patch([Vector3(-0.016, 21, 25), Vector3(0.050, -17, -13)], 0.0022, Color("667b8c"), SHINY)
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 88, -0.068, 0.018, 0.008, 0.010, Color("9da6ab"), HeadKit.METAL, 10)
		kit.strand([kit.on(side * 74, -0.040, 0.004), kit.on(side * 44, -0.062, 0.006), Vector3(side * 0.030, -0.074, -0.150)], [0.008, 0.008, 0.008], 0.5, Color("1a1a22"))
	# The oxygen mask.
	var rubber := Color("2b2e38")
	kit.shell = PilotHeads.skull(who, false)
	kit.patch([Vector3(-0.131, -40, 40), Vector3(-0.118, -52, 52), Vector3(-0.060, -58, 58), Vector3(-0.020, -58, 58)], 0.010, rubber.darkened(0.2), HeadKit.SATIN, 0.010)
	kit.blob(Vector3(0, -0.078, -0.122), Vector3(0.056, 0.058, 0.050), rubber, HeadKit.SATIN, Basis.IDENTITY, 10, 5)
	kit.strand([Vector3(0, -0.006, -0.156), Vector3(0, -0.044, -0.178), Vector3(0, -0.092, -0.176)], [0.012, 0.026, 0.026], 0.6, Color("46545c"), HeadKit.SATIN, 6, 0.12, Vector3(0, 0, -1))
	for side: float in [-1.0, 1.0]:
		kit.tube(Vector3(side * 0.036, -0.092, -0.150), Vector3(side * 0.052, -0.096, -0.170), 0.017, 8, Color("3f4d54"), HeadKit.SATIN)
	kit.tube(Vector3(0, -0.086, -0.176), Vector3(0, -0.092, -0.192), 0.018, 10, Color("4c5a62"), HeadKit.METAL)
	_hose(kit, [Vector3(0, -0.108, -0.168), Vector3(-0.004, -0.150, -0.186), Vector3(-0.016, -0.220, -0.186), Vector3(-0.034, -0.300, -0.182), Vector3(-0.050, -0.390, -0.170)], 0.0175, Color("343c44"))


static func _beetle(kit: HeadKit, small: bool) -> void:
	var bright := Color("1fc268") if not small else Color("27cc70")
	kit.shell = BUG
	kit.wrap(20, bright, SHINY, func(angle: float, high: float) -> Color: return bright if high > 0.045 and absf(angle) < 120.0 else Color("098f44") if high > -0.03 and absf(angle) < 70.0 else Color("075b46"))
	kit.stripe(0.0032, -0.060, -0.060, 0.002, Color("06554a"))
	_both(kit, [Vector3(0.062, 6, 26), Vector3(0.090, 5, 34)], 0.002, Color("9df0c0"), SHINY)
	for side: float in [-1.0, 1.0]:
		var at := kit.spot(side * 38, 0.000, 0.0)
		kit.blob(at.origin - at.basis.z * 0.004, Vector3(0.050, 0.060, 0.018), Color("06403a"), HeadKit.SATIN, at.basis.rotated(at.basis.z, side * 0.30), 14, 4)
		kit.blob(at.origin + at.basis.z * 0.004, Vector3(0.042, 0.052, 0.021), Color("ee8c22"), SHINY, at.basis.rotated(at.basis.z, side * 0.30), 14, 6)
		kit.plate(HeadKit.round_shape(0.012, 0.009, 7), at.translated_local(Vector3(0.006, 0.022, 0.0250)), Color("ffdf86"), HeadKit.glow(1.0))
		kit.strand([kit.on(side * 6, -0.052, 0.004), kit.on(side * 34, -0.066, 0.006), kit.on(side * 74, -0.030, 0.004)], [0.007, 0.007, 0.002], 0.7, bright, SHINY)
		# The mouth and what's beside it.
		kit.strand([Vector3(side * 0.024, -0.082, -0.126), Vector3(side * 0.054, -0.092, -0.140), Vector3(side * 0.056, -0.122, -0.140), Vector3(side * 0.030, -0.142, -0.136)], [0.012, 0.013, 0.010, 0.0], 0.9, Color("252934"), HeadKit.SATIN)
		if small:
			kit.strand([Vector3(side * 0.064, 0.094, -0.046), Vector3(side * 0.094, 0.126, -0.056), Vector3(side * 0.100, 0.166, -0.056), Vector3(side * 0.080, 0.206, -0.060)], [0.026, 0.022, 0.014, 0.0], 0.95, Color("119a50"), SHINY, 7, 0.10)
		else:
			kit.strand([Vector3(side * 0.066, 0.090, -0.044), Vector3(side * 0.116, 0.120, -0.054), Vector3(side * 0.140, 0.178, -0.054), Vector3(side * 0.124, 0.234, -0.060), Vector3(side * 0.082, 0.268, -0.068)], [0.032, 0.029, 0.023, 0.014, 0.0], 0.95, Color("0c7a48"), SHINY, 7, 0.10)
			kit.strand([Vector3(side * 0.134, 0.196, -0.056), Vector3(side * 0.106, 0.206, -0.062), Vector3(side * 0.088, 0.224, -0.068)], [0.012, 0.009, 0.0], 0.95, Color("0c7a48"), SHINY, 5)
	kit.box(Vector3(0, -0.096, -0.130), Vector3(0.048, 0.048, 0.034), Color("2c303c"), HeadKit.SATIN, Basis(Vector3.RIGHT, 0.12), 0.010)
	for x: float in [-0.013, 0.0, 0.013]:
		kit.box(Vector3(x, -0.096, -0.147), Vector3(0.006, 0.034, 0.006), BLACK)


## A cut stone. Its rings of facets are turned half a step from one to the next, and no two
## of them are quite alike.
static func _gem(kit: HeadKit, blue: bool) -> void:
	var shades: Array[Color] = [Color("bcf5f9"), Color("8fdcf6"), Color("b9a0e7"), Color("a4dff7"), Color("7cc4ee"), Color("c8bcf6")]
	if blue:
		shades = [Color("5fb8ea"), Color("4690dc"), Color("9a80dc"), Color("9deaf7"), Color("4f7ecc"), Color("7a90e6")]
	kit.shell = [Vector4(-0.146, 0.012, 0.074, -0.044), Vector4(-0.092, 0.056, 0.110, 0.030), Vector4(-0.028, 0.095, 0.129, 0.104), Vector4(0.040, 0.110, 0.125, 0.131), Vector4(0.100, 0.088, 0.096, 0.110), Vector4(0.137, 0.050, 0.048, 0.062), Vector4(0.149, 0.010, 0.008, 0.014)]
	var edge := Color("35588f") if blue else Color("5f94c8")
	var sides := 7
	var step := 360.0 / sides
	var rings: Array[PackedVector3Array] = []
	for k in kit.shell.size():
		var ring := PackedVector3Array()
		for i in sides:
			var off := sin(k * 5.3 + i * 2.9) * (0.0 if k == 0 or k == kit.shell.size() - 1 else 1.0)
			ring.append(kit.on(step * (i + 0.5 * (k % 2)) + off * 9.0, kit.shell[k].x + off * 0.010))
		rings.append(ring)
	var count := 0
	for k in rings.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var other := i if k % 2 == 0 else j
			var a := rings[k][i]
			var b := rings[k][j]
			var c := rings[k + 1][other]
			var d := rings[k + 1][(i + 1) % sides if k % 2 == 0 else (i + 2) % sides]
			for three: PackedVector3Array in [PackedVector3Array([a, b, c]), PackedVector3Array([b, d, c])]:
				count += 1
				kit.face(three, three[0] + three[1] + three[2], shades[(count * 7 + k * 5 + i * 3) % shades.size()], HeadKit.glow(0.62) if count % 5 == 0 else SHINY)
			for line: PackedVector3Array in [PackedVector3Array([a, b]), PackedVector3Array([a, c]), PackedVector3Array([b, c])]:
				if line[0].distance_to(line[1]) > 0.014:
					kit.bar(line[0], line[1], 0.0026, edge, HeadKit.SATIN)
	if not blue:
		# The long facet in front, and the bright one over it.
		var long: Array[Vector3] = [Vector3(-0.140, 0, 1), Vector3(-0.092, 0, 7), Vector3(-0.028, 0, 14), Vector3(0.010, 0, 17), Vector3(0.050, 0, 1)]
		var rim: Array[Vector3] = [Vector3(-0.146, -2, 2), Vector3(-0.092, -11, 11), Vector3(-0.028, -17, 17), Vector3(0.010, -20, 20), Vector3(0.056, -2, 2)]
		kit.patch(rim, 0.008, Color("ffffff"), HeadKit.glow(0.95), 0.012)
		kit.patch(long, 0.0098, Color("d4fbff"), HeadKit.glow(0.75))
		kit.patch(_left(long), 0.0098, Color("9fe6f6"), HeadKit.glow(0.7))
		kit.patch([Vector3(0.056, -1, 1), Vector3(0.096, -18, 18)], 0.008, Color.WHITE, HeadKit.glow(0.85), 0.010)
	kit.tube(Vector3(0, -0.185, 0.006), Vector3(0, -0.090, 0.014), 0.048, 10, Color("465279"))


static func _wrestler(kit: HeadKit, who: Dictionary, full: bool) -> void:
	var blue := Color("1e55c4")
	var silver := Color("ccd2da")
	kit.shell = HeadKit.grown(PilotHeads.skull(who, false), 0.0055, 0.002)
	kit.wrap(18, blue, HeadKit.SATIN, func(angle: float, _high: float) -> Color: return blue if absf(angle) < 80.0 else Color("153f98"))
	PilotHeads.nose(kit, blue, false)
	kit.stripe(0.0028, 0.030, -0.080, 0.003, silver, HeadKit.SATIN)
	for side: float in [-1.0, 1.0]:
		# Flames round the eyes.
		var flame := PackedVector2Array([Vector2(0.026, -0.014), Vector2(0.026, 0.012), Vector2(0.018, 0.024), Vector2(0.022, 0.044), Vector2(0.008, 0.028), Vector2(0.002, 0.034), Vector2(0.002, 0.066), Vector2(-0.012, 0.040), Vector2(-0.016, 0.026), Vector2(-0.026, 0.034), Vector2(-0.030, 0.052),
			Vector2(-0.036, 0.024), Vector2(-0.034, 0.008), Vector2(-0.042, -0.002), Vector2(-0.030, -0.016), Vector2(-0.010, -0.022), Vector2(0.012, -0.022)])
		var rows := flame if side > 0.0 else HeadKit.mirrored(flame)
		_laid(kit, _grown(rows, 1.14), side * 24.0, 0.004, 0.0028, silver, HeadKit.SATIN)
		var eye := PackedVector2Array([Vector2(0.019, -0.004), Vector2(0.008, 0.012), Vector2(-0.012, 0.013), Vector2(-0.024, 0.006), Vector2(-0.018, -0.009), Vector2(0.004, -0.013)])
		_laid(kit, _grown(eye if side > 0.0 else HeadKit.mirrored(eye), 1.16), side * 24.0, 0.003, 0.0042, BLACK, HeadKit.MATTE)
		_laid(kit, eye if side > 0.0 else HeadKit.mirrored(eye), side * 24.0, 0.003, 0.0054, Color("eceef2"), HeadKit.MATTE)
		if full:
			for i in 4:
				kit.strand([kit.on(side * 12, -0.046 - i * 0.006, 0.002), kit.on(side * (30 + i * 2), -0.040 - i * 0.017, 0.003), kit.on(side * (62 - i * 3), -0.018 - i * 0.026, 0.001)], [0.0008, 0.0030, 0.0008], 0.6, Color("0d2c78"), HeadKit.MATTE, 4)
		else:
			for i in 3:
				kit.strand([kit.on(side * (66 - i * 4), -0.006 - i * 0.022, 0.002), kit.on(side * (50 - i * 4), -0.040 - i * 0.020, 0.003), kit.on(side * (30 - i * 4), -0.052 - i * 0.026, 0.002)], [0.0010, 0.0070, 0.0010], 0.4, silver, HeadKit.SATIN, 4, 0.05)
	if full:
		kit.patch([Vector3(-0.134, -2.5, 2.5), Vector3(-0.052, -2.0, 2.0)], 0.003, silver, HeadKit.SATIN)
	else:
		kit.patch([Vector3(-0.096, -13, 13), Vector3(-0.084, -23, 23), Vector3(-0.062, -23, 23), Vector3(-0.053, -14, 14)], 0.004, silver, HeadKit.SATIN, 0.003)
		kit.patch([Vector3(-0.089, -10, 10), Vector3(-0.081, -18, 18), Vector3(-0.064, -18, 18), Vector3(-0.058, -10, 10)], 0.0052, who.skin)
		kit.to = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.0075))
		PilotHeads.mouth(kit, who, false)
		kit.to = Transform3D.IDENTITY


## A flat shape that follows the shell, cut into a few pieces for that.
static func _laid(kit: HeadKit, shape: PackedVector2Array, angle: float, high: float, lift: float, color: Color, look: Vector2) -> void:
	var ring := kit.on(angle, high)
	var wide := absf(rad_to_deg(1.0 / maxf(0.05, Vector2(ring.x, ring.z).length())))
	var order := Geometry2D.triangulate_polygon(shape)
	for i in range(0, order.size(), 3):
		var pieces: Array[PackedVector2Array] = [PackedVector2Array([shape[order[i]], shape[order[i + 1]], shape[order[i + 2]]])]
		for cut_again in 2:
			var finer: Array[PackedVector2Array] = []
			for three in pieces:
				var ab := (three[0] + three[1]) * 0.5
				var bc := (three[1] + three[2]) * 0.5
				var ca := (three[2] + three[0]) * 0.5
				finer.append_array([PackedVector2Array([three[0], ab, ca]), PackedVector2Array([ab, three[1], bc]), PackedVector2Array([ca, bc, three[2]]), PackedVector2Array([ab, bc, ca])])
			pieces = finer
		for three in pieces:
			var corners := PackedVector3Array()
			for point in three:
				corners.append(kit.on(angle - point.x * wide, high + point.y, lift))
			kit.face(corners, kit.out_of(angle, high), color, look)


# --- Masks ---

static func _doll(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	var white := Color("f8f8fa")
	kit.shell = PilotHeads.skull(who, true)
	kit.patch([Vector3(-0.1305, -70, 70), Vector3(-0.118, -78, 78), Vector3(-0.060, -76, 76), Vector3(0.050, -70, 70)], 0.0075, white, SHINY, 0.008)
	kit.to = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.0070))
	PilotHeads.nose(kit, white, true, 0.0, SHINY)
	kit.to = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		var hole := PackedVector2Array([Vector2(0.018, -0.005), Vector2(0.008, 0.008), Vector2(-0.006, 0.010), Vector2(-0.018, 0.006), Vector2(-0.027, 0.010), Vector2(-0.019, -0.004), Vector2(-0.006, -0.010), Vector2(0.010, -0.010)])
		_laid(kit, hole if side > 0.0 else HeadKit.mirrored(hole), side * 23.0, 0.001, 0.0090, Color("15131a"), HeadKit.MATTE)
		kit.strand([kit.on(side * 9, 0.022, 0.009), kit.on(side * 22, 0.029, 0.009), kit.on(side * 38, 0.021, 0.009)], [0.0010, 0.0024, 0.0006], 0.5, Color("33303a"), HeadKit.MATTE, 4)
		kit.knob(side * 38, -0.034, 0.014, 0.0088, 0.0, Color("f59a96"), HeadKit.MATTE, 10)
	kit.patch([Vector3(-0.0700, -9, 9), Vector3(-0.0630, -6, 6)], 0.0095, Color("d02029"), SHINY)
	kit.patch([Vector3(-0.0810, -5, 5), Vector3(-0.0710, -9, 9)], 0.0100, Color("d02029"), SHINY)
	kit.strand([kit.on(-26, -0.010, 0.009), kit.on(-30, -0.026, 0.009), kit.on(-26, -0.036, 0.009), kit.on(-32, -0.052, 0.009)], [0.0016, 0.0012, 0.0014, 0.0004], 0.4, Color("33303a"), HeadKit.MATTE, 4)
	for i in 4:
		var at: Vector3 = [Vector3(-0.088, 0.122, -0.030), Vector3(-0.106, 0.092, -0.026), Vector3(-0.116, 0.054, -0.020), Vector3(-0.114, 0.022, -0.012)][i]
		_flower(kit, Transform3D(Basis.looking_at(-(at + Vector3(0, 0, -0.06)), Vector3.UP), at), [0.026, 0.034, 0.028, 0.020][i], Color("d02029") if i != 1 else Color("bd2a30"), 6)


static func _masquerade(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	_half_mask(kit, who, [Vector3(-0.022, -72, 72), Vector3(-0.010, -80, 80), Vector3(0.030, -82, 82), Vector3(0.042, -76, 76)], GOLD, Color("8a5a1e"), GILT, loose)
	for side: float in [-1.0, 1.0]:
		kit.strand([kit.on(side * 6, 0.030, 0.008), kit.on(side * 24, 0.042, 0.010), kit.on(side * 50, 0.038, 0.009), kit.on(side * 72, 0.052, 0.008)], [0.004, 0.005, 0.004, 0.001], 0.7, Color("ffe08a"), GILT, 5)
		kit.strand([kit.on(side * 48, -0.018, 0.008), kit.on(side * 60, -0.004, 0.009), kit.on(side * 74, -0.012, 0.008)], [0.001, 0.005, 0.001], 0.6, Color("a37020"), GILT, 5)
		kit.strand([kit.on(side * 54, 0.026, 0.008), kit.on(side * 64, 0.012, 0.009), kit.on(side * 76, 0.022, 0.008)], [0.001, 0.005, 0.001], 0.6, Color("a37020"), GILT, 5)
	kit.decal([Vector2(0, -0.012), Vector2(0.010, 0.006), Vector2(0, 0.034), Vector2(-0.010, 0.006)], 0, 0.040, 0.012, Color("ffe08a"), GILT, 0.004)
	for i in 5:
		var t := i - 2.0
		kit.strand([Vector3(0.088, 0.036, -0.040), Vector3(0.116 + t * 0.006, 0.086 + t * 0.010, -0.036), Vector3(0.138 - t * 0.012, 0.128 + t * 0.026, -0.030 + i * 0.004), Vector3(0.158 - t * 0.026, 0.150 + t * 0.040, -0.020 + i * 0.006)], [0.004, 0.017, 0.017, 0.0], 0.25, Color("9a1c3a") if i % 2 == 0 else Color("6a0f28"), HeadKit.MATTE, 6, 0.22, Vector3(0.2, 0, -1))


static func _moth(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	var cream := Color("f8f3d7")
	kit.shell = PilotHeads.skull(who, true)
	kit.patch([Vector3(-0.034, -72, -18), Vector3(-0.020, -80, 0), Vector3(-0.0195, -80, 0)], 0.0065, cream, HeadKit.SATIN, 0.006)
	kit.patch(_left([Vector3(-0.034, -72, -18), Vector3(-0.020, -80, 0), Vector3(-0.0195, -80, 0)]), 0.0065, cream, HeadKit.SATIN, 0.006)
	kit.patch([Vector3(-0.020, -80, 80), Vector3(0.040, -78, 78), Vector3(0.074, -50, 50), Vector3(0.086, -26, 26)], 0.0065, cream, HeadKit.SATIN, 0.006)
	PilotHeads.nose(kit, cream, true, 0.005, HeadKit.SATIN)
	for side: float in [-1.0, 1.0]:
		var hole := PackedVector2Array([Vector2(0.024, -0.010), Vector2(0.014, 0.006), Vector2(-0.004, 0.014), Vector2(-0.024, 0.016), Vector2(-0.034, 0.014), Vector2(-0.022, -0.004), Vector2(-0.006, -0.014), Vector2(0.010, -0.014)])
		_laid(kit, hole if side > 0.0 else HeadKit.mirrored(hole), side * 25.0, 0.003, 0.0085, Color("5b3f89"), HeadKit.MATTE)
		_laid(kit, _grown(hole if side > 0.0 else HeadKit.mirrored(hole), 0.68), side * 25.0, 0.002, 0.0098, Color("d9b8ff"), HeadKit.glow(1.5))
		_twig(kit, [Vector3(side * 0.030, 0.074, -0.098), Vector3(side * 0.052, 0.140, -0.080), Vector3(side * 0.110, 0.200, -0.050), Vector3(side * 0.176, 0.226, -0.030)], 0.0085, 9, 0.032, Color("e8dcc0"))


static func _valkyrie(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	var steel := Color("bdc6d5")
	kit.shell = HeadKit.grown(PilotHeads.skull(who, true), 0.027, 0.022)
	kit.patch([Vector3(-0.050, 104, 256), Vector3(-0.020, 82, 278), Vector3(0.008, 72, 288), Vector3(0.026, 66, 294), Vector3(0.034, 0, 360), Vector3(0.185, 0, 360)], 0.0, steel, HeadKit.METAL, 0.014)
	_both(kit, [Vector3(-0.112, 58, 76), Vector3(-0.080, 54, 90), Vector3(-0.030, 56, 104), Vector3(0.010, 60, 104)], 0.003, Color("a4afc2"), HeadKit.METAL, 0.012)
	kit.stripe(0.016, 0.046, -0.010, 0.003, Color("c8e8f4"), HeadKit.METAL)
	kit.patch([Vector3(-0.012, -64, 64), Vector3(0.034, -68, 68)], 0.0005, Color("2c4256"), SHINY, 0.014, 0.010)
	kit.patch([Vector3(-0.008, -40, -10), Vector3(0.034, -40, -8)], 0.0020, Color("c3e0ec"), SHINY, 0.0, 0.006)
	kit.patch([Vector3(0.032, -72, 72), Vector3(0.050, -74, 74)], 0.006, Color("e5f1f8"), HeadKit.METAL, 0.008, 0.012)
	kit.decal([Vector2(-0.009, 0.030), Vector2(0.009, 0.030), Vector2(0.007, -0.024), Vector2(0, -0.040), Vector2(-0.007, -0.024)], 0, 0.014, 0.010, Color("d6e2ee"), HeadKit.METAL, 0.010)
	for side: float in [-1.0, 1.0]:
		kit.knob(side * 92, 0.004, 0.026, 0.016, 0.016, Color("8a95a8"), HeadKit.METAL, 10)
		kit.knob(side * 92, 0.004, 0.014, 0.019, 0.004, Color("dfe8f2"), HeadKit.METAL, 8)
		for i in 5:
			var tip: Vector3 = [Vector3(0.162, 0.262, 0.000), Vector3(0.176, 0.206, 0.040), Vector3(0.184, 0.150, 0.072), Vector3(0.180, 0.092, 0.092), Vector3(0.168, 0.036, 0.096)][i]
			var from := Vector3(0.112 + i * 0.002, 0.020 - i * 0.006, 0.000 + i * 0.006)
			var flip := Vector3(side, 1, 1)
			kit.strand([from * flip, (from.lerp(tip, 0.40) + Vector3(0.010, 0.006, -0.004)) * flip, (from.lerp(tip, 0.75) + Vector3(0.006, 0.004, 0)) * flip, tip * flip], [0.010, 0.021, 0.018, 0.0], 0.22, Color("c6d0de") if i % 2 == 0 else Color("94a0b4"), HeadKit.METAL, 6, 0.20, Vector3(side, 0.1, 0.1))


static func _neon(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	kit.shell = PilotHeads.skull(who, true)
	kit.patch([Vector3(-0.032, -62, -8), Vector3(-0.014, -70, 0)], 0.016, Color("ff18f4"), HeadKit.glow(1.2), 0.012)
	kit.patch([Vector3(-0.032, 8, 62), Vector3(-0.014, 0, 70)], 0.016, Color("ff18f4"), HeadKit.glow(1.2), 0.012)
	kit.patch([Vector3(-0.014, -70, 70), Vector3(0.012, -74, 74)], 0.016, Color("fb01f2"), HeadKit.glow(1.35), 0.014)
	kit.patch([Vector3(0.010, -76, 76), Vector3(0.021, -78, 78)], 0.0175, Color("8a1aa0"), HeadKit.SATIN, 0.016)
	kit.patch([Vector3(-0.012, -46, -30), Vector3(0.008, -48, -30)], 0.0172, Color("ffb0ff"), HeadKit.glow(1.8))
	# Headphones over the hair.
	var line := PackedVector3Array()
	for i in 13:
		var a := PI * i / 12.0
		line.append(Vector3(cos(a) * 0.116, 0.006 + sin(a) * 0.150, 0.012))
	kit.strand(line, [0.013, 0.013], 0.55, Color("33333e"), HeadKit.SATIN, 6, 0.10, Vector3.ZERO, 1)
	for side: float in [-1.0, 1.0]:
		kit.tube(Vector3(side * 0.092, -0.006, 0.010), Vector3(side * 0.124, -0.006, 0.010), 0.042, 12, Color("27272f"), HeadKit.SATIN)
		kit.tube(Vector3(side * 0.122, -0.006, 0.010), Vector3(side * 0.134, -0.006, 0.010), 0.031, 12, Color("4a4a56"), HeadKit.SATIN)
		kit.tube(Vector3(side * 0.133, -0.006, 0.010), Vector3(side * 0.136, -0.006, 0.010), 0.012, 10, Color("fb01f2"), HeadKit.glow(1.2))


static func _outlaw(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose)
	# The scarf over nose and mouth, down to a tip on the chest.
	var navy := Color("314764")
	kit.shell = PilotHeads.skull(who, true)
	var top := PackedVector3Array()
	var middle := PackedVector3Array()
	var low := PackedVector3Array()
	for i in 13:
		var angle := (i - 6) * 15.0
		var t := absf(i - 6.0) / 6.0
		var bump := maxf(0.0, 1.0 - absf(angle) / 24.0)
		top.append(kit.on(angle, -0.014 - t * 0.010, 0.006 + bump * 0.020))
		middle.append(kit.on(angle, -0.066, 0.010 + (1.0 - t) * 0.010))
		low.append(Vector3(sin(deg_to_rad(angle)) * 0.062, lerpf(-0.232, -0.112, pow(t, 0.8)), lerpf(-0.150, 0.030, t * t)))
	for i in 12:
		var out := top[i] + top[i + 1] + Vector3(0, 0.03, 0)
		var shade := navy if i % 2 == 0 else navy.darkened(0.16)
		kit.face([top[i], top[i + 1], middle[i + 1], middle[i]], out, shade.lightened(0.05))
		kit.face([middle[i], middle[i + 1], low[i + 1], low[i]], out, shade)
		kit.face([middle[i], middle[i + 1], low[i + 1], low[i]], -out, navy.darkened(0.4))
	for side: float in [-1.0, 1.0]:
		kit.strand([kit.on(side * 86, -0.026, 0.006), Vector3(side * 0.080, -0.040, 0.066), Vector3(side * 0.020, -0.050, 0.112)], [0.014, 0.012, 0.010], 0.4, navy)
	kit.blob(Vector3(0.094, -0.046, 0.040), Vector3(0.016, 0.014, 0.014), navy.darkened(0.15), HeadKit.MATTE, Basis.IDENTITY, 6, 3)
	kit.strand([Vector3(0.096, -0.050, 0.044), Vector3(0.118, -0.078, 0.054), Vector3(0.124, -0.112, 0.056)], [0.008, 0.014, 0.0], 0.4, navy)
	# The hat.
	var brown := Color("7f5a41")
	kit.to = Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, -0.004, 0.004))
	kit.shell = FELT
	kit.wrap(16, brown, HeadKit.MATTE, func(angle: float, high: float) -> Color: return Color("583930") if high < 0.092 else brown if absf(angle) < 60.0 else brown.darkened(0.14))
	kit.box(Vector3(0, 0.211, 0.0), Vector3(0.034, 0.008, 0.130), Color("4a2e24"), HeadKit.MATTE, Basis.IDENTITY, 0.003)
	var inside := PackedVector3Array()
	var outside := PackedVector3Array()
	for i in 25:
		var a := TAU * i / 24.0
		var side := absf(sin(a))
		inside.append(Vector3(sin(a) * 0.100, 0.070, -cos(a) * 0.118 + 0.002))
		outside.append(Vector3(sin(a) * (0.196 - 0.010 * side), 0.066 + pow(side, 2.5) * 0.050 - 0.012 * (1.0 - side), -cos(a) * 0.206 + 0.002))
	for i in 24:
		var shade := brown.lightened(0.06) if i % 2 == 0 else brown
		var thick := Vector3(0, 0.007, 0)
		kit.face([inside[i] + thick, inside[i + 1] + thick, outside[i + 1] + thick, outside[i] + thick], Vector3.UP, shade)
		kit.face([inside[i], inside[i + 1], outside[i + 1], outside[i]], Vector3.DOWN, brown.darkened(0.35))
		kit.face([outside[i], outside[i + 1], outside[i + 1] + thick, outside[i] + thick], outside[i] * Vector3(1, 0, 1), brown.darkened(0.2))
	kit.to = Transform3D.IDENTITY


static func _sugar(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	var white := Color("f8f5f8")
	var orange := Color("f3701e")
	var ink := Color("191722")
	kit.shell = PilotHeads.skull(who, true)
	kit.patch([Vector3(-0.1305, -70, 70), Vector3(-0.118, -78, 78), Vector3(-0.060, -76, 76), Vector3(0.050, -68, 68), Vector3(0.082, -40, 40)], 0.0070, white, HeadKit.SATIN, 0.0075)
	for side: float in [-1.0, 1.0]:
		_laid(kit, HeadKit.star_shape(0.0330, 0.0265, 9), side * 23.5, 0.002, 0.0082, orange, HeadKit.MATTE)
		_laid(kit, HeadKit.round_shape(0.0230, 0.0215, 12), side * 23.5, 0.002, 0.0094, ink, HeadKit.MATTE)
		kit.strand([kit.on(side * 8, 0.044, 0.0085), kit.on(side * 24, 0.054, 0.0085), kit.on(side * 42, 0.046, 0.0085)], [0.0008, 0.0022, 0.0006], 0.5, ink, HeadKit.MATTE, 4)
		_laid(kit, [Vector2(-0.001 * side, 0.0), Vector2(0.009 * side, -0.014), Vector2(0.002 * side, -0.018)], side * 3.0, -0.030, 0.0095, ink, HeadKit.MATTE)
		kit.strand([kit.on(side * 13, -0.070, 0.009), kit.on(side * 32, -0.066, 0.009), kit.on(side * 58, -0.046, 0.009)], [0.0016, 0.0020, 0.0004], 0.5, ink, HeadKit.MATTE, 4)
		for i in 3:
			kit.strand([kit.on(side * (22 + i * 9), -0.060 + i * 0.004, 0.0088), kit.on(side * (22 + i * 9), -0.078 + i * 0.005, 0.0088)], [0.0012, 0.0012], 0.6, ink, HeadKit.MATTE, 4)
		_laid(kit, [Vector2(0, -0.009), Vector2(0.006, 0.002), Vector2(0, 0.012), Vector2(-0.006, 0.002)], side * 50.0, -0.034, 0.0085, orange, HeadKit.MATTE)
	_laid(kit, HeadKit.star_shape(0.017, 0.007, 5), 0.0, 0.060, 0.0085, orange, HeadKit.MATTE)
	_laid(kit, [Vector2(0, -0.010), Vector2(0.008, 0.002), Vector2(0, 0.010), Vector2(-0.008, 0.002)], 0.0, 0.032, 0.0085, Color("ee5f95"), HeadKit.MATTE)
	_laid(kit, HeadKit.star_shape(0.010, 0.005, 5), 0.0, -0.108, 0.0088, orange, HeadKit.MATTE)
	kit.to = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.0068))
	PilotHeads.mouth(kit, who, true)
	kit.to = Transform3D.IDENTITY
	if not loose:
		PilotHeads.eyes(kit, who, true, 0.0108)
	# Flowers all along the hairline.
	for bloom: Array in [[Vector3(0.0, 0.128, -0.078), 0.046, Color("f9891d"), 9], [Vector3(0.066, 0.118, -0.058), 0.036, Color("ee5f95"), 6], [Vector3(-0.066, 0.118, -0.058), 0.036, Color("ee5f95"), 6], [Vector3(0.102, 0.078, -0.034), 0.032, Color("e04c84"), 6], [Vector3(-0.102, 0.076, -0.034), 0.034, Color("f9891d"), 9]]:
		var at: Vector3 = bloom[0]
		_flower(kit, Transform3D(Basis.looking_at(-(at * Vector3(1.0, 0.55, 1.0) + Vector3(0, 0, -0.02)), Vector3.UP), at), float(bloom[1]), bloom[2], int(bloom[3]))
	for side: float in [-1.0, 1.0]:
		kit.blob(Vector3(side * 0.086, 0.052, -0.058), Vector3(0.012, 0.018, 0.006), Color("4a9a3a"), HeadKit.MATTE, Basis(Vector3.BACK, side * 0.6), 5, 2)
		if not loose:
			_hoop(kit, Vector3(side * 0.094, -0.052, 0.004), 0.021, GOLD)


static func _hoop(kit: HeadKit, at: Vector3, radius: float, color: Color) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		kit.bar(at + Vector3(0, sin(a), cos(a)) * radius, at + Vector3(0, sin(b), cos(b)) * radius, 0.004, color, HeadKit.METAL)


static func _queen(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose, false)
	var hair := kit.shell
	kit.shell = PilotHeads.skull(who, true)
	var rose := Color("e8a38f")
	kit.patch([Vector3(-0.026, -76, 76), Vector3(-0.012, -80, 80), Vector3(0.044, -74, 74), Vector3(0.078, -44, 44)], 0.0065, rose, HeadKit.METAL, 0.006)
	PilotHeads.nose(kit, rose, true, 0.004, HeadKit.METAL)
	for side: float in [-1.0, 1.0]:
		kit.patch([Vector3(0.030, side * 23.0 - 4.0, side * 23.0 + 4.0), Vector3(0.074, side * 25.0 - 4.0, side * 25.0 + 4.0)], 0.0082, Color("fef2dd"), HeadKit.METAL)
		kit.patch([Vector3(-0.024, side * 24.0 - 3.0, side * 24.0 + 3.0), Vector3(-0.012, side * 23.0 - 3.0, side * 23.0 + 3.0)], 0.0082, Color("fef2dd"), HeadKit.METAL)
		var hole := PackedVector2Array([Vector2(0.019, -0.005), Vector2(0.008, 0.008), Vector2(-0.008, 0.010), Vector2(-0.025, 0.007), Vector2(-0.015, -0.007), Vector2(0.004, -0.010)])
		_laid(kit, _grown(hole if side > 0.0 else HeadKit.mirrored(hole), 1.25), side * 23.0, 0.002, 0.0080, Color("a35853"), HeadKit.SATIN)
		_laid(kit, hole if side > 0.0 else HeadKit.mirrored(hole), side * 23.0, 0.002, 0.0092, Color("24252c"), HeadKit.MATTE)
		if not loose:
			kit.tube(Vector3(side * 0.091, -0.036, 0.004), Vector3(side * 0.091, -0.094, 0.002), 0.0035, 6, GOLD, GILT)
	if not loose:
		PilotHeads.eyes(kit, who, true, 0.0100)
	kit.shell = HeadKit.grown(hair, 0.004)
	var gold := Color("f0bc4e")
	var points: Array[Vector3] = []
	for i in 14:
		var angle := i * 360.0 / 14.0 - 180.0 / 14.0
		var ahead := 1.0 - minf(1.0, minf(absf(angle + 180.0 / 14.0 - 0.0), 360.0 - absf(angle + 180.0 / 14.0)) / 60.0)
		points.append(Vector3(angle, angle + 360.0 / 14.0, 0.062 + 0.050 * ahead))
	_crown(kit, points, 0.082, 0.026, gold, GILT, 0.006, 0.22)
	kit.patch([Vector3(0.080, -180, 180), Vector3(0.088, -180, 180)], 0.009, Color("ffe08a"), GILT, 0.006)
	kit.blob(kit.on(0, 0.100, 0.020), Vector3(0.012, 0.018, 0.008), Color("c0182c"), HeadKit.glow(0.9), Basis.IDENTITY, 8, 4)


static func _popstar(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose)
	kit.shell = PilotHeads.skull(who, true)
	for side: float in [-1.0, 1.0]:
		kit.decal(HeadKit.star_shape(0.042, 0.021), side * 24, -0.002, 0.020, Color("e2dcec"), HeadKit.METAL, 0.005)
		kit.decal(HeadKit.star_shape(0.033, 0.0165), side * 24, -0.002, 0.0212, Color("e63ca8"), SHINY)
		kit.plate([Vector2(-0.012, -0.012), Vector2(-0.006, -0.012), Vector2(0.012, 0.012), Vector2(0.004, 0.012)], kit.spot(side * 24, -0.002, 0.0222), Color("ff9ad8"), HeadKit.glow(0.9))
		kit.bar(kit.on(side * 46, 0.004, 0.018), kit.on(side * 86, 0.002, 0.006), 0.005, Color("c8c4d4"), HeadKit.METAL)
		if loose:
			continue
		kit.knob(side * 36, -0.040, 0.014, 0.0016, 0.0, Color("f59a86"), HeadKit.MATTE, 9)
		kit.plate(HeadKit.star_shape(0.015, 0.007), Transform3D(Basis.looking_at(Vector3(-side, 0, 0.6), Vector3.UP), Vector3(side * 0.096, -0.048, -0.004)), Color("fbdc5a"), HeadKit.METAL, 0.005)
	kit.bar(kit.on(9, 0.004, 0.022), kit.on(-9, 0.004, 0.022), 0.006, Color("e2dcec"), HeadKit.METAL)
	if loose:
		return
	# Bubble gum.
	kit.blob(Vector3(0, -0.078, -0.134), Vector3(0.031, 0.031, 0.031), Color("f878b0"), SHINY, Basis.IDENTITY, 12, 7)
	kit.blob(Vector3(0.010, -0.066, -0.158), Vector3(0.007, 0.006, 0.004), Color("ffe0f0"), SHINY, Basis.IDENTITY, 6, 3)


static func _ice(kit: HeadKit, who: Dictionary, tall: bool, loose: bool) -> void:
	_under(kit, who, loose, false)
	var hair := kit.shell
	var ice := Color("a2e2fa")
	var pale := Color("d8f9fe")
	if tall:
		_half_mask(kit, who, [Vector3(-0.022, -68, 68), Vector3(-0.008, -76, 76), Vector3(0.030, -74, 74), Vector3(0.040, -62, 62)], ice, pale, FROST, loose)
		kit.strand([kit.on(-70, 0.052, 0.008), kit.on(-30, 0.041, 0.009), kit.on(0, 0.028, 0.013), kit.on(30, 0.041, 0.009), kit.on(70, 0.052, 0.008)], [0.003, 0.004, 0.005, 0.004, 0.003], 0.8, pale, FROST, 5)
	else:
		_half_mask(kit, who, [Vector3(-0.026, -66, 66), Vector3(-0.010, -76, 76), Vector3(0.034, -76, 76), Vector3(0.046, -58, 58)], ice, pale, FROST, loose)
		for side: float in [-1.0, 1.0]:
			# Wings of ice at the temples, and icicles below.
			for i in 4:
				kit.strand([kit.on(side * 58, 0.020 - i * 0.012, 0.008), kit.on(side * 74, 0.034 - i * 0.012, 0.016), Vector3(side * (0.132 - i * 0.008), 0.084 - i * 0.026, -0.050 + i * 0.006)], [0.008, 0.012, 0.0], 0.35, pale if i % 2 == 0 else ice.darkened(0.12), FROST, 5, 0.16, Vector3(side * 0.6, 0, -1))
			for i in 4:
				kit.strand([kit.on(side * (26 + i * 13), -0.018, 0.008), kit.on(side * (26 + i * 13), -0.030, 0.008), kit.on(side * (26 + i * 13), -0.042 - 0.007 * (i % 2), 0.006)], [0.007, 0.005, 0.0], 0.6, pale, FROST, 4)
	kit.decal([Vector2(0, -0.012), Vector2(0.007, 0.002), Vector2(0, 0.018), Vector2(-0.007, 0.002)], 0, 0.040, 0.014, Color("e8fdff"), HeadKit.glow(1.0), 0.004)
	kit.shell = HeadKit.grown(hair, 0.003)
	var points: Array[Vector3] = []
	var steps := 13
	for i in steps:
		var angle := (i - steps * 0.5) * 11.0
		var ahead := 1.0 - absf(i - (steps - 1) * 0.5) / (steps * 0.5)
		points.append(Vector3(angle, angle + 11.0, (0.016 if i % 2 == 1 else 0.028) + (0.070 if tall else 0.040) * ahead * (1.0 if i % 2 == 0 else 0.55)))
	_crown(kit, points, 0.106, 0.009, Color("a8e4f8"), FROST, 0.006, 0.05)
	kit.blob(kit.on(0, 0.106, 0.010) + Vector3(0, 0.026, 0), Vector3(0.007, 0.011, 0.005), Color("f0feff"), HeadKit.glow(1.0), Basis.IDENTITY, 6, 3)
	for side: float in [-1.0, 1.0]:
		for i in 0 if loose else 1 if tall else 3:
			kit.blob(Vector3(side * 0.092, -0.056 - i * 0.022, 0.004), Vector3(0.007, 0.018 if tall else 0.010, 0.007), Color("86d5f5"), FROST, Basis.IDENTITY, 6, 2)


static func _widow(kit: HeadKit, who: Dictionary, loose: bool) -> void:
	_under(kit, who, loose)
	var black := Color("26262f")
	# The little hat on one side, with its rose.
	kit.to = Transform3D(Basis.from_euler(Vector3(-0.20, 0, 0.42)), Vector3(0.040, 0.136, -0.030))
	kit.turned([Vector2(0.090, -0.028), Vector2(0.092, 0.010), Vector2(0.086, 0.036), Vector2(0.070, 0.044), Vector2(0.0, 0.046)], Vector3.ZERO, 14, black, HeadKit.SATIN)
	kit.turned([Vector2(0.093, -0.022), Vector2(0.095, -0.004)], Vector3.ZERO, 14, Color("3e3f4a"), HeadKit.SATIN)
	kit.to = Transform3D.IDENTITY
	_flower(kit, Transform3D(Basis.looking_at(Vector3(-0.55, -0.15, 0.8), Vector3.UP), Vector3(0.092, 0.112, -0.078)), 0.042, Color("33343f"), 7)
	# The net over that half of the face.
	kit.shell = HeadKit.grown(PilotHeads.skull(who, true), 0.012)
	for i in 14:
		for way: float in [-1.0, 1.0]:
			var last := Vector3.ZERO
			for k in 13:
				var high := 0.090 - k * 0.0105
				var angle := -26.0 + i * 11.0 + way * k * 5.2
				# It ends in a curve from the hat down to the cheek and back to the ear.
				var low := -0.040 + pow(absf(angle - 48.0) / 74.0, 2.0) * 0.075
				if angle < -22.0 or angle > 116.0 or high < low:
					last = Vector3.ZERO
					continue
				var now := kit.on(angle, high, 0.0)
				if last != Vector3.ZERO:
					kit.bar(last, now, 0.0017, Color("121219"))
				last = now
	var hem := PackedVector3Array()
	for i in 15:
		var angle := -22.0 + i * 9.8
		hem.append(kit.on(angle, -0.040 + pow(absf(angle - 48.0) / 74.0, 2.0) * 0.075, 0.0))
	kit.strand(hem, [0.0028, 0.0028], 0.6, Color("16151d"), HeadKit.MATTE, 4, 0.14, Vector3.ZERO, 1)


static func _siren(kit: HeadKit, who: Dictionary, star: bool, loose: bool) -> void:
	_under(kit, who, loose, false)
	var hair := kit.shell
	var shine := Color("c6d2f2")
	_half_mask(kit, who, [Vector3(-0.028, -62, 62), Vector3(-0.012, -76, 76), Vector3(0.030, -78, 78), Vector3(0.044, -66, 66)], shine, Color("8f98c8"), FROST, loose)
	kit.patch([Vector3(0.018, -8, 8), Vector3(0.036, -16, 16)], 0.0082, Color("c8fbff"), FROST)
	_both(kit, [Vector3(-0.022, 44, 60), Vector3(0.000, 52, 70)], 0.0080, Color("d8b8ee"), FROST)
	_both(kit, [Vector3(0.026, 36, 56), Vector3(0.038, 38, 60)], 0.0080, Color("a8e8f4"), FROST)
	for i in 15:
		var angle := (i - 7) * 11.0
		kit.blob(kit.on(angle, 0.044 + 0.013 * pow((i - 7.0) / 7.0, 2.0) - (0.006 if i == 7 else 0.0), 0.009), Vector3.ONE * (0.0085 if i != 7 else 0.011), Color("f6eef4"), SHINY, Basis.IDENTITY, 7, 4)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.blob(kit.on(side * 80, 0.034 - i * 0.017, 0.008), Vector3.ONE * 0.0075, Color("e8e2f2"), SHINY, Basis.IDENTITY, 6, 3)
	var coral := Color("f08a80")
	for twig: Vector3 in [Vector3(66, 0.050, 0.040), Vector3(48, 0.054, 0.056), Vector3(30, 0.056, 0.048), Vector3(-60, 0.052, 0.036)]:
		var from := kit.on(twig.x, twig.y, 0.010)
		var out := kit.out_of(twig.x, twig.y)
		_twig(kit, [from, from + Vector3(0, twig.z * 0.5, 0) + out * 0.012, from + Vector3(signf(twig.x) * 0.010, twig.z, 0) + out * 0.014], 0.0056, 4, 0.016, coral)
	kit.shell = hair
	var shell_at := Transform3D(Basis.looking_at(Vector3(-0.75, -0.25, 0.6), Vector3.UP), Vector3(0.100, 0.066 if not star else 0.100, -0.040))
	for i in 5:
		kit.blob(shell_at * Vector3((i - 2) * 0.0085, -0.004 * absf(i - 2.0), 0.010), Vector3(0.006, 0.017 - 0.002 * absf(i - 2.0), 0.008), Color("fbeaf0") if i % 2 == 0 else Color("e4c4d4"), SHINY, shell_at.basis * Basis(Vector3.BACK, (2 - i) * 0.24), 6, 3)
	var star_at := Transform3D(Basis.looking_at(Vector3(-0.55, -0.45, 0.7), Vector3.UP), Vector3(0.088, 0.114, -0.052))
	if star:
		star_at = Transform3D(Basis.looking_at(Vector3(0.45, 0.0, 0.9), Vector3.UP), Vector3(-0.112, -0.258, -0.160))
	kit.plate(HeadKit.star_shape(0.032, 0.013), star_at.translated_local(Vector3(0, 0, 0.012)), Color("ee8a44"), HeadKit.MATTE, 0.010, 10.0)
	kit.plate(HeadKit.star_shape(0.017, 0.006), star_at.translated_local(Vector3(0, 0, 0.0135)), Color("ffc07a"), HeadKit.MATTE, 0.0, 10.0)
