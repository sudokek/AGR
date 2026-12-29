class_name RacerHeads
## The bare heads of the racers, matched to their pictures: PilotHeads' skulls and locks with
## faces that grin, roar, squint and frown. See RacerLooks.FACES for who has what, and HeadKit
## for angles and heights. A picture shows their right side, which is +x here, on its left.

## Where hair begins that leaves the ears free and goes down behind them.
const BEHIND_EARS: Array[Vector3] = [
	Vector3(-0.105, 130, 230), Vector3(-0.045, 121, 239), Vector3(-0.022, 112, 248), Vector3(0.012, 99, 261), Vector3(0.022, 78, 282),
	Vector3(0.040, 67, 293), Vector3(0.060, 56, 304), Vector3(0.076, 38, 322), Vector3(0.086, 0, 360)]
const TEETH := Color("f4f1e8")
const MOUTH := Color("241014")


static func make(who: Dictionary, woman: bool) -> Mesh:
	var kit := HeadKit.new()
	person(kit, who, woman)
	return kit.mesh()


## Somebody's whole head with what they wear on it.
static func person(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	kit.to = Transform3D(Basis.from_scale(Vector3(who.get("wide", 1.0), who.get("long", 1.0), 1.0)), Vector3.ZERO)
	var bald := skull(who, woman)
	kit.shell = bald
	var skin: Color = who.skin
	kit.wrap(16, skin)
	_nose(kit, who, woman)
	for side: float in [-1.0, 1.0]:
		kit.blob(Vector3(side * (0.086 if woman else 0.091), -0.004, 0.008), Vector3(0.008, 0.021, 0.014), skin, HeadKit.MATTE, Basis(Vector3.RIGHT, -0.2), 6)
		kit.blob(Vector3(side * (0.090 if woman else 0.095), -0.002, 0.004), Vector3(0.005, 0.012, 0.007), skin.darkened(0.22), HeadKit.MATTE, Basis(Vector3.RIGHT, -0.2), 5, 3)
		_earring(kit, who, side, woman)
	_marks(kit, who)
	_eyes(kit, who, woman)
	_brows(kit, who, woman)
	if who.has("freckles"):
		for spot: Vector2 in [Vector2(14, -0.012), Vector2(20, -0.020), Vector2(26, -0.012), Vector2(33, -0.018), Vector2(38, -0.008)]:
			for side: float in [-1.0, 1.0]:
				kit.knob(side * spot.x, spot.y, 0.0018, 0.0030, 0.0, skin.lerp(who.hair, 0.55), HeadKit.MATTE, 5)
	_beard(kit, who)
	_mouth(kit, who, woman)
	if who.has("mask"):
		RacerMore.mask(kit, bald)
	kit.shell = bald
	_hair(kit, who, woman)
	RacerHats.wear(kit, who, bald)


## The bones, wider or narrower at the heights "bones" names.
static func skull(who: Dictionary, woman: bool) -> Array[Vector4]:
	var made: Array[Vector4] = []
	var bones: Array = who.get("bones", [])
	for ring: Vector4 in PilotHeads.WOMAN if woman else PilotHeads.MAN:
		var wide := 1.0
		for i in bones.size():
			var here: Vector2 = bones[i]
			if ring.x <= here.x:
				var last: Vector2 = bones[maxi(i - 1, 0)]
				wide = lerpf(last.y, here.y, inverse_lerp(last.x, here.x, ring.x)) if here.x > last.x else here.y
				break
		# A wide chin is a deep one too.
		made.append(Vector4(ring.x, ring.y * wide, ring.z * lerpf(1.0, wide, 0.12), ring.w))
	return made


# --- The face ---

static func _eyes(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var kind := 1 if woman else 0
	var open := float(who.get("open", 1.0))
	var heavy := float(who.get("heavy", 0.0))
	var liner := float(who.get("liner", 1.0))
	for side: float in [-1.0, 1.0]:
		var at := kit.spot(side * 22.0, 0.001, 0.0040)
		if side > 0.0 and who.has("wink"):
			kit.plate([Vector2(-0.0190, -0.0010), Vector2(-0.0080, 0.0036), Vector2(0.0070, 0.0036), Vector2(0.0190, -0.0016), Vector2(0.0070, 0.0004), Vector2(-0.0080, 0.0004)], at.translated_local(Vector3(0, 0, 0.0006)), PilotHeads.DARK)
			continue
		var white := _sized(PilotHeads.EYES[kind], Vector2(1.22, 1.32 * open), side)
		var lid := _sized(PilotHeads.LIDS[kind], Vector2(1.24, 1.32 * open), side)
		kit.plate(white, at, TEETH)
		for disc: Array in [[0.0086, 0.0007, who.eyes], [0.0042, 0.0013, PilotHeads.DARK]]:
			var circle := HeadKit.round_shape(disc[0], disc[0], 10)
			for i in circle.size():
				circle[i] += Vector2(0.0, 0.0002)
			for piece in Geometry2D.intersect_polygons(circle, white):
				kit.plate(piece, at.translated_local(Vector3(0, 0, disc[1])), disc[2])
		if heavy > 0.0:
			# Lids that hang halfway down.
			var over: PackedVector2Array = [Vector2(-0.026, 0.0115), Vector2(0.026, 0.0115), Vector2(0.026, lerpf(0.0075, -0.004, heavy)), Vector2(-0.026, lerpf(0.0075, -0.004, heavy))]
			for piece in Geometry2D.intersect_polygons(over, _sized(PilotHeads.EYES[kind], Vector2(1.30, 1.50 * open), side)):
				kit.plate(piece, at.translated_local(Vector3(0, 0, 0.0019)), (who.skin as Color).darkened(0.24))
			kit.plate(PackedVector2Array([Vector2(-0.0185, lerpf(0.0075, -0.004, heavy) - 0.0006), Vector2(-0.0185, lerpf(0.0075, -0.004, heavy) + 0.0014), Vector2(0.0170, lerpf(0.0075, -0.004, heavy) + 0.0014), Vector2(0.0170, lerpf(0.0075, -0.004, heavy) - 0.0006)]), at.translated_local(Vector3(0, 0, 0.0023)), PilotHeads.DARK)
		else:
			kit.plate(HeadKit.round_shape(0.0016, 0.0016, 6), at.translated_local(Vector3(0.0022, 0.0028 * open, 0.0019)), Color.WHITE)
			if liner != 1.0:
				for i in 5:
					lid[i] = lid[i] + Vector2(0.0, 0.0016 * liner)
			kit.plate(lid, at.translated_local(Vector3(0, 0, 0.0021)), PilotHeads.DARK)


static func _sized(shape: PackedVector2Array, by: Vector2, side: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point in shape:
		made.append(point * by)
	return made if side > 0.0 else HeadKit.mirrored(made)


static func _brows(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var kind := 1 if woman else 0
	var angry := float(who.get("angry", 0.0))
	var bushy := float(who.get("bushy", 1.0))
	var split: bool = "split brow" in who.get("marks", [])
	for side: float in [-1.0, 1.0]:
		var shape := _sized(PilotHeads.BROWS[kind], Vector2(1.15, 1.15 * bushy), side)
		var at := kit.spot(side * 21.5, 0.027 if woman else 0.0240 - maxf(angry, 0.0) * 0.00012, 0.0045)
		var thick := 0.0032 * bushy
		if split and side > 0.0:
			# A scar runs through it where nothing grows.
			for cut: PackedVector2Array in [PackedVector2Array([Vector2(-0.040, -0.02), Vector2(-0.0095, -0.02), Vector2(-0.0055, 0.02), Vector2(-0.040, 0.02)]), PackedVector2Array([Vector2(-0.0055, -0.02), Vector2(0.040, -0.02), Vector2(0.040, 0.02), Vector2(-0.0015, 0.02)])]:
				for piece in Geometry2D.intersect_polygons(shape, cut):
					kit.plate(piece, at, who.brows, HeadKit.MATTE, thick, -side * angry)
			kit.decal([Vector2(-0.0014, -0.016), Vector2(0.0010, -0.016), Vector2(0.0018, 0.020), Vector2(-0.0004, 0.020)], side * 25.5, 0.027, 0.0036, (who.skin as Color).lerp(Color("a04a44"), 0.45), HeadKit.MATTE, 0.0, -8.0)
			continue
		kit.plate(shape, at, who.brows, HeadKit.MATTE, thick, -side * angry)


## PilotHeads.nose, stretched from where it begins between the eyes.
static func _nose(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var size: Vector3 = who.get("nose", Vector3.ONE)
	var from := Vector3(0.0, 0.016, kit.on(0.0, 0.016).z + 0.003)
	var whole := kit.to
	kit.to = whole * Transform3D(Basis.IDENTITY, from) * Transform3D(Basis.from_scale(size), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -from)
	PilotHeads.nose(kit, who.skin, woman)
	if "red nose" in who.get("marks", []):
		kit.blob(Vector3(0, -0.031, kit.on(0.0, -0.031).z - 0.012), Vector3(0.0165, 0.0125, 0.0125), (who.skin as Color).lerp(Color("e2504c"), 0.62), HeadKit.MATTE, Basis.IDENTITY, 8, 4)
	kit.to = whole


## Two rows of a mouth as patch() wants them, with the corners up by `bend`.
static func _strip(kit: HeadKit, low: float, high: float, half_low: float, half_high: float, lift: float, color: Color, bend := 0.0, look := HeadKit.MATTE) -> void:
	kit.patch([Vector3(low, -half_low, half_low), Vector3(high, -half_high, half_high)], lift, color, look, 0.0, bend)


static func _mouth(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var skin: Color = who.skin
	var lips: Color = who.get("lips", skin.lerp(Color("8a3a34"), 0.42))
	var dark := lips.darkened(0.55)
	var whole := kit.to
	var kind := str(who.get("mouth", "calm"))
	match kind:
		"grin", "gritted":
			# Closed rows of teeth, with a smile or without.
			var up := 0.0085 if kind == "grin" else -0.0025
			var half := 25.0 if kind == "grin" else 20.0
			_strip(kit, -0.0885, -0.0615, half - 5.0, half, 0.0062, dark, up)
			_strip(kit, -0.0845, -0.0650, half - 7.0, half - 2.0, 0.0072, TEETH, up)
			_strip(kit, -0.0756, -0.0742, half - 4.0, half - 4.0, 0.0080, TEETH.darkened(0.42), up)
			for i in 7:
				var a := (i - 3) * 4.6
				var bent := up * pow(a / half, 2.0)
				kit.patch([Vector3(-0.0840 + bent, a - 0.35, a + 0.35), Vector3(-0.0655 + bent, a - 0.35, a + 0.35)], 0.0080, TEETH.darkened(0.30))
			if kind == "grin":
				# What he bites with.
				for side: float in [-1.0, 1.0]:
					kit.decal([Vector2(-0.0036, 0.0040), Vector2(0.0036, 0.0040), Vector2(0.0, -0.0105)], side * 11.8, -0.0672, 0.0090, Color.WHITE)
		"laugh":
			_strip(kit, -0.0925, -0.0600, 10.0, 23.5, 0.0044, lips, 0.0085, HeadKit.SATIN)
			_strip(kit, -0.0865, -0.0645, 9.0, 20.0, 0.0054, MOUTH, 0.0085)
			_strip(kit, -0.0810, -0.0645, 12.0, 19.5, 0.0062, TEETH, 0.0085)
		"roar":
			_strip(kit, -0.1110, -0.0580, 12.0, 21.0, 0.0050, dark, 0.004)
			_strip(kit, -0.1070, -0.0610, 10.5, 18.5, 0.0060, MOUTH, 0.004)
			_strip(kit, -0.1050, -0.0870, 8.5, 10.0, 0.0068, Color("b0403f"), -0.003)
			_strip(kit, -0.0705, -0.0612, 16.0, 17.5, 0.0076, TEETH, 0.004)
			_strip(kit, -0.1070, -0.1010, 9.5, 10.5, 0.0076, TEETH.darkened(0.08), 0.004)
		"line", "sullen", "worried":
			var down := {"sullen": -0.0035, "worried": -0.0050}.get(kind, 0.0) as float
			_strip(kit, -0.0795, -0.0715, 8.0, 14.0, 0.0030, lips, down)
			_strip(kit, -0.0724, -0.0700, 16.0, 16.0, 0.0042, dark, down)
		_:
			var up := {"smile": 0.0055, "smirk": 0.0035, "calm": 0.0015}.get(kind, 0.0) as float
			if kind == "smirk":
				# One corner goes up, the one on their right.
				kit.to = whole * Transform3D(Basis.IDENTITY, Vector3(0, -0.070, 0)) * Transform3D(Basis(Vector3.BACK, 0.13), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0.070, 0))
			if woman:
				kit.patch([Vector3(-0.0695, -16, 16), Vector3(-0.0650, -12, 12), Vector3(-0.0612, -5, 5)], 0.0034, lips, HeadKit.SATIN, 0.0, up)
				kit.patch([Vector3(-0.0815, -6, 6), Vector3(-0.0780, -11, 11), Vector3(-0.0705, -15, 15)], 0.0044, lips.lightened(0.10), HeadKit.SATIN, 0.003, up)
			else:
				_strip(kit, -0.0790, -0.0710, 8.0, 14.0, 0.0030, lips, up)
			_strip(kit, -0.0714, -0.0692, 18.0, 18.0, 0.0052, dark, up)
	kit.to = whole


## Lines, spots and shadows that make a face somebody's own.
static func _marks(kit: HeadKit, who: Dictionary) -> void:
	var skin: Color = who.skin
	var line := skin.darkened(0.26)
	for mark: String in who.get("marks", []):
		match mark:
			"frown":
				for side: float in [-1.0, 1.0]:
					kit.decal([Vector2(-0.0011, -0.010), Vector2(0.0011, -0.010), Vector2(0.0007, 0.012), Vector2(-0.0007, 0.012)], side * 4.5, 0.031, 0.0022, line, HeadKit.MATTE, 0.0, side * 16.0)
			"folds":
				for side: float in [-1.0, 1.0]:
					kit.decal([Vector2(-0.0010, -0.017), Vector2(0.0010, -0.017), Vector2(0.0014, 0.015), Vector2(-0.0008, 0.015)], side * 21.5, -0.050, 0.0016, line, HeadKit.MATTE, 0.0, side * 24.0)
			"forehead":
				for high: float in [0.045, 0.054]:
					kit.patch([Vector3(high, -17, 17), Vector3(high + 0.0018, -16, 16)], 0.0014, line, HeadKit.MATTE, 0.0, -0.0025)
			"chin":
				kit.decal([Vector2(-0.0010, -0.008), Vector2(0.0010, -0.008), Vector2(0.0008, 0.006), Vector2(-0.0008, 0.006)], 0.0, -0.110, 0.0014, line)
			"cheeks":
				# The shadow under a sharp cheekbone.
				for side: float in [-1.0, 1.0]:
					var shape: PackedVector2Array = [Vector2(0.018, -0.026), Vector2(0.012, -0.018), Vector2(-0.018, 0.010), Vector2(-0.018, 0.001), Vector2(0.008, -0.030)]
					kit.decal(shape if side > 0.0 else HeadKit.mirrored(shape), side * 48.0, -0.046, 0.0018, skin.darkened(0.13))
			"wind":
				for side: float in [-1.0, 1.0]:
					kit.decal(HeadKit.round_shape(0.0150, 0.0080, 8), side * 36.0, -0.021, 0.0020, skin.lerp(Color("d0503c"), 0.30))
			"rosy":
				for side: float in [-1.0, 1.0]:
					kit.decal(HeadKit.round_shape(0.0145, 0.0110, 8), side * 34.0, -0.026, 0.0022, skin.lerp(Color("e2504c"), 0.48))
			"bags":
				for side: float in [-1.0, 1.0]:
					kit.decal(HeadKit.round_shape(0.0235, 0.0165, 10), side * 22.0, -0.0035, 0.0026, Color("a06e62"))
					kit.decal(HeadKit.round_shape(0.0175, 0.0060, 8), side * 22.0, -0.0135, 0.0032, Color("80514e"))
			"second chin":
				kit.strand([kit.on(-92, -0.096, -0.016), kit.on(-58, -0.124, -0.006), Vector3(0, -0.146, -0.076), kit.on(58, -0.124, -0.006), kit.on(92, -0.096, -0.016)], [0.014, 0.021, 0.022, 0.021, 0.014], 0.9, skin.darkened(0.08), HeadKit.MATTE, 7, 0.0, Vector3.ZERO, 3)
			"gold dots":
				for spot: Vector2 in [Vector2(8, -0.021), Vector2(15, -0.024), Vector2(22, -0.025), Vector2(29, -0.023), Vector2(36, -0.017), Vector2(10, 0.044), Vector2(17, 0.047), Vector2(24, 0.047), Vector2(31, 0.044), Vector2(38, 0.037)]:
					for side: float in [-1.0, 1.0]:
						kit.knob(side * spot.x, spot.y, 0.0024, 0.0032, 0.0, Color("ffc84a"), HeadKit.glow(0.35), 6)
				kit.knob(0, 0.034, 0.0036, 0.0036, 0.0, Color("ffc84a"), HeadKit.glow(0.35), 6)
			"straw":
				var stalk := Color("d9b45c")
				var from := kit.on(-14, -0.070, 0.004)
				kit.strand([from, from + Vector3(-0.026, 0.002, -0.034), from + Vector3(-0.060, -0.010, -0.050), from + Vector3(-0.082, -0.030, -0.052)], [0.0018, 0.0018, 0.0016, 0.0012], 1.0, stalk, HeadKit.MATTE, 5, 0.1, Vector3.UP)
				for i in 5:
					var t := i / 4.0
					kit.blob(from + Vector3(-0.072 - 0.020 * t, -0.020 - 0.022 * t, -0.052), Vector3(0.0032, 0.0075, 0.0032), stalk.darkened(0.12 * (i % 2)), HeadKit.MATTE, Basis(Vector3.BACK, -0.7 + (0.5 if i % 2 else -0.5)), 5, 3)
			_:
				RacerMore.mark(kit, who, mark)


static func _earring(kit: HeadKit, who: Dictionary, side: float, woman: bool) -> void:
	var at := Vector3(side * (0.090 if woman else 0.095), -0.026, 0.006)
	var color: Color = who.get("jewel", Color.WHITE)
	match str(who.get("earring", "")):
		"ring":
			if side > 0.0:
				PilotCovers._hoop(kit, at + Vector3(side * 0.001, -0.007, 0), 0.0085, color)
		"hoop":
			for thick: float in [0.0125, 0.0150]:
				PilotCovers._hoop(kit, at + Vector3(side * 0.004, -0.014, 0), thick, color)
		"bone":
			var bone: PackedVector2Array = [Vector2(-0.003, 0.0), Vector2(0.003, 0.0), Vector2(0.0095, -0.018), Vector2(0.0080, -0.036), Vector2(0.0, -0.056), Vector2(-0.0080, -0.036), Vector2(-0.0095, -0.018)]
			var hang := Transform3D(Basis(Vector3.UP, side * 0.75 + (0.0 if side > 0.0 else 0.0)) * Basis(Vector3.UP, PI), at + Vector3(side * 0.007, -0.010, 0.0))
			kit.plate(bone, hang.translated_local(Vector3(0, 0, 0.003)), color, HeadKit.SATIN, 0.006)
			kit.plate(bone, hang.translated_local(Vector3(0, 0, -0.003)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), color.darkened(0.08), HeadKit.SATIN)
			for high: float in [-0.018, -0.028, -0.038]:
				kit.plate([Vector2(-0.006, high - 0.001), Vector2(0.006, high - 0.001), Vector2(0.006, high + 0.001), Vector2(-0.006, high + 0.001)], hang.translated_local(Vector3(0, 0, 0.0036)), color.darkened(0.45))
			kit.blob(at + Vector3(side * 0.003, -0.004, 0), Vector3(0.004, 0.005, 0.004), Color("c98a4a"), HeadKit.METAL, Basis.IDENTITY, 6, 3)
		"sun":
			var hang := Transform3D(Basis(Vector3.UP, side * 0.7) * Basis(Vector3.UP, PI), at + Vector3(side * 0.007, -0.022, 0.0))
			for flip: float in [0.0, PI]:
				var there := hang * Transform3D(Basis(Vector3.UP, flip), Vector3.ZERO)
				kit.plate(HeadKit.star_shape(0.0200, 0.0105, 10), there.translated_local(Vector3(0, 0, 0.0015)), color, HeadKit.SATIN, 0.0015)
				kit.plate(HeadKit.round_shape(0.0085, 0.0085, 10), there.translated_local(Vector3(0, 0, 0.0035)), Color("e8821a"), HeadKit.SATIN, 0.002)
				kit.plate(HeadKit.round_shape(0.0045, 0.0045, 8), there.translated_local(Vector3(0, 0, 0.0042)), color, HeadKit.SATIN)
			for x: float in [-0.006, 0.0, 0.006]:
				kit.bar(hang * Vector3(x, -0.017, 0), hang * Vector3(x * 1.3, -0.031 - (0.005 if x == 0.0 else 0.0), 0), 0.0034, color, HeadKit.SATIN)
		"drop":
			kit.blob(at + Vector3(side * 0.003, -0.002, 0), Vector3(0.004, 0.004, 0.004), color, HeadKit.SATIN, Basis.IDENTITY, 6, 3)
			kit.bar(at + Vector3(side * 0.004, -0.004, 0), at + Vector3(side * 0.005, -0.014, 0), 0.002, color, HeadKit.SATIN)
			kit.blob(at + Vector3(side * 0.005, -0.021, 0), Vector3(0.0062, 0.0090, 0.0062), color.lightened(0.15), HeadKit.SATIN, Basis.IDENTITY, 7, 4)
		_:
			RacerMore.earring(kit, str(who.get("earring", "")), at, side, color)


# --- Beards ---

## Along the jaw from ear to ear, as thick as that.
static func _jawline(kit: HeadKit, thick: float, color: Color, up := 0.012) -> void:
	kit.patch([Vector3(-0.1305, -70, 70), Vector3(-0.118, -86, 86), Vector3(-0.0965, -92, 92)], thick, color, HeadKit.MATTE, thick + 0.002)
	var rows: Array[Vector3] = [Vector3(-0.0965, 24, 92), Vector3(-0.076, 29, 94), Vector3(-0.056, 40, 95), Vector3(-0.034, 62, 97), Vector3(up, 80, 98)]
	PilotCovers._both(kit, rows, thick * 0.85, color, HeadKit.MATTE, thick + 0.002)


## A lock on both sides of the face, given for their right one.
static func _twice(kit: HeadKit, path: PackedVector3Array, thick: PackedFloat32Array, flat: float, color: Color, sides := 6, parts := 3) -> void:
	for side: float in [1.0, -1.0]:
		var there := PackedVector3Array()
		for point in path:
			there.append(point * Vector3(side, 1, 1))
		kit.strand(there, thick, flat, color, HeadKit.MATTE, sides, 0.14, Vector3.ZERO, parts)


static func _beard(kit: HeadKit, who: Dictionary) -> void:
	var hair: Color = who.hair
	var light: Color = who.get("light", hair.lightened(0.08))
	var skin: Color = who.skin
	match str(who.get("beard", "")):
		"chops":
			var dark: Color = who.dark
			PilotCovers._both(kit, [Vector3(-0.108, 46, 88), Vector3(-0.090, 41, 93), Vector3(-0.060, 48, 95), Vector3(-0.030, 62, 96), Vector3(0.012, 72, 98)], 0.0090, dark, HeadKit.MATTE, 0.011)
			for i in 9:
				var a: float = [50.0, 63.0, 78.0, 54.0, 68.0, 84.0, 60.0, 73.0, 88.0][i]
				var h: float = [-0.072, -0.066, -0.060, -0.046, -0.040, -0.034, -0.020, -0.012, -0.006][i]
				var from := kit.on(a, h, 0.007)
				var out := kit.out_of(a, h)
				_twice(kit, [from, kit.on(a - 1.0, h - 0.022, 0.017), kit.on(a - 3.0, h - 0.040, 0.019) + out * 0.006 + Vector3(0, -0.006, 0)], [0.009, 0.011, 0.0], 0.55, hair if i % 2 == 0 else dark.lightened(0.05), 5, 2)
		"handlebar":
			for part: Array in [[0.0, hair], [0.0045, hair.lightened(0.10)]]:
				var up := float(part[0])
				_twice(kit, [kit.on(0, -0.056 + up, 0.010), kit.on(13, -0.060 + up, 0.017), kit.on(29, -0.072 + up, 0.020), kit.on(45, -0.070 + up, 0.022), kit.on(54, -0.054 + up * 0.5, 0.025), kit.on(52, -0.038, 0.024), kit.on(46, -0.036, 0.021)], [0.0120 - up * 0.8, 0.0185 - up * 1.3, 0.0170 - up * 1.3, 0.0125 - up, 0.0090 - up * 0.6, 0.0062 - up * 0.5, 0.0024], 0.75, part[1], 7, 3)
		"scruff":
			var shade := skin.lerp(who.dark.darkened(0.45), 0.55)
			kit.patch([Vector3(-0.1305, -52, 52), Vector3(-0.118, -44, 44), Vector3(-0.108, -24, 24), Vector3(-0.100, -10, 10)], 0.0016, shade)
			for i in 9:
				var a := (i - 4) * 9.5
				kit.strand([kit.on(a, -0.112 + absf(a) * 0.0001, 0.001), kit.on(a * 1.02, -0.127, 0.004), kit.on(a, -0.131, 0.006) + Vector3(0, -0.010 - 0.004 * (i % 2), 0)], [0.0045, 0.0050, 0.0], 0.5, (who.skin as Color).lerp((who.dark as Color).darkened(0.45), 0.72), HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 1)
			_twice(kit, [kit.on(2, -0.0565, 0.002), kit.on(12, -0.0585, 0.003), kit.on(22, -0.068, 0.002)], [0.0022, 0.0030, 0.0006], 0.5, skin.lerp((who.dark as Color).darkened(0.4), 0.70), 5, 2)
			kit.strand([kit.on(0, -0.086, 0.002), kit.on(0, -0.094, 0.004)], [0.0060, 0.0030], 0.4, (who.dark as Color).darkened(0.45), HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 1)
		"horseman":
			_twice(kit, [kit.on(1, -0.0555, 0.004), kit.on(10, -0.0570, 0.006), kit.on(20, -0.0640, 0.006), kit.on(24, -0.0790, 0.005), kit.on(25, -0.0900, 0.004)], [0.0030, 0.0048, 0.0042, 0.0032, 0.0], 0.7, hair, 6, 2)
			kit.strand([kit.on(0, -0.0865, 0.002), kit.on(0, -0.0940, 0.004)], [0.0070, 0.0035], 0.4, hair, HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 1)
			kit.strand([kit.on(0, -0.106, 0.002), kit.on(0, -0.122, 0.008), Vector3(0, -0.146, -0.098)], [0.0150, 0.0165, 0.0040], 0.6, hair, HeadKit.MATTE, 6, 0.14, Vector3(0, 0, -1), 2)
		"bristles":
			var shade := Color("453f40")
			_jawline(kit, 0.0024, shade)
			kit.patch([Vector3(-0.0965, -24, 24), Vector3(-0.0905, -9, 9)], 0.0024, shade)
			PilotCovers._both(kit, [Vector3(-0.0965, 23, 40), Vector3(-0.072, 25, 40), Vector3(-0.058, 22, 40)], 0.0022, shade)
			kit.patch([Vector3(-0.0610, -26, 26), Vector3(-0.0500, -17, 17)], 0.0026, shade, HeadKit.MATTE, 0.0, -0.004)
		"curly":
			_jawline(kit, 0.0130, hair, 0.020)
			kit.strand([Vector3(0, -0.100, -0.092), Vector3(0, -0.138, -0.100), Vector3(0, -0.172, -0.084)], [0.060, 0.054, 0.020], 0.55, hair, HeadKit.MATTE, 8, 0.0, Vector3(0, 0, -1), 2)
			kit.patch([Vector3(-0.0965, -26, 26), Vector3(-0.0880, -20, 20)], 0.0095, hair, HeadKit.MATTE, 0.009)
			for i in 44:
				var a := fmod(i * 61.8, 172.0) - 86.0
				var h := -0.132 + 0.062 * fmod(i * 0.37, 1.0) + maxf(absf(a) - 45.0, 0.0) * 0.0012
				if absf(a) < 24.0:
					h = minf(h, -0.098)
				kit.blob(kit.on(a, h, 0.0125), Vector3(1.0, 1.0, 0.8) * (0.0135 + 0.0030 * (i % 3)), [hair, light, hair.darkened(0.12)][i % 3], HeadKit.MATTE, Basis(Vector3.UP, i), 5, 3)
			for i in 13:
				var low := i >= 7
				var x := (i - 3) * 0.0190 if not low else (i - 9.5) * 0.0170
				kit.blob(Vector3(x, (-0.160 if low else -0.143) - 0.010 * (1.0 - absf(x) / 0.057), (-0.098 if low else -0.116) + absf(x) * 0.28), Vector3(0.0155, 0.0155, 0.0130), light if i % 2 == 0 else hair, HeadKit.MATTE, Basis(Vector3.UP, i), 6, 3)
			_twice(kit, [kit.on(0, -0.055, 0.008), kit.on(12, -0.057, 0.012), kit.on(26, -0.068, 0.013), kit.on(36, -0.082, 0.013)], [0.0075, 0.0115, 0.0100, 0.0030], 0.7, light, 6, 2)
		"three braids":
			var iron: Color = who.jewel
			var gold: Color = who.light
			_jawline(kit, 0.0110, hair, 0.004)
			kit.patch([Vector3(-0.1300, -26, 26), Vector3(-0.1160, -22, 22)], 0.0110, hair, HeadKit.MATTE, 0.010)
			for i in 5:
				var a := 34.0 + i * 13.0
				_twice(kit, [kit.on(a + 5.0, -0.004 - (4 - i) * 0.015, 0.006), kit.on(a, -0.070, 0.015), kit.on(a - 6.0, -0.108, 0.022), Vector3(sin(deg_to_rad(a - 6.0)) * 0.074, -0.150, -0.104 + i * 0.006)], [0.006, 0.0135, 0.0155, 0.010], 0.55, [gold, hair][i % 2], 5, 2)
			kit.strand([Vector3(0, -0.112, -0.100), Vector3(0, -0.145, -0.124), Vector3(0, -0.190, -0.146), Vector3(0, -0.215, -0.154)], [0.046, 0.054, 0.040, 0.020], 0.55, gold, HeadKit.MATTE, 8, 0.12, Vector3(0, 0, -1), 2)
			beard_braids(kit, who)
			_twice(kit, [kit.on(0, -0.050, 0.010), kit.on(13, -0.049, 0.017), kit.on(26, -0.060, 0.021), kit.on(33, -0.086, 0.022), kit.on(35, -0.112, 0.020)], [0.0080, 0.0135, 0.0145, 0.0120, 0.0040], 0.7, gold, 7, 2)
			for side: float in [-1.0, 1.0]:
				kit.blob(kit.on(side * 5, -0.0475, 0.012), Vector3(0.012, 0.008, 0.008), iron.lerp(gold, 1.0))
		"pointed":
			_twice(kit, [kit.on(0, -0.0545, 0.004), kit.on(11, -0.0565, 0.006), kit.on(21, -0.0660, 0.006), kit.on(25, -0.0860, 0.005), kit.on(20, -0.1080, 0.005)], [0.0040, 0.0056, 0.0050, 0.0044, 0.0050], 0.65, hair, 6, 2)
			kit.strand([kit.on(0, -0.090, 0.001), kit.on(0, -0.112, 0.008), Vector3(0, -0.145, -0.106), Vector3(0, -0.190, -0.112)], [0.008, 0.025, 0.017, 0.0], 0.55, who.light, HeadKit.MATTE, 8, 0.16, Vector3(0, 0, -1), 2)
		"":
			pass
		_:
			RacerMore.beard(kit, who)


## The three braids of mjolnir_01's beard with their iron rings, also under a helmet.
static func beard_braids(kit: HeadKit, who: Dictionary) -> void:
	var hair: Color = who.hair
	var gold: Color = who.light
	var iron: Color = who.jewel
	for one: Array in [[0.0, 0.029, -0.205, -0.262, -0.340], [1.0, 0.022, -0.140, -0.220, -0.285], [-1.0, 0.022, -0.140, -0.220, -0.285]]:
		var side := float(one[0])
		var thick := float(one[1])
		var x := side * 0.069
		var z := -0.152 if side == 0.0 else -0.112
		var top := Vector3(x, one[2], z)
		var end := Vector3(x * 1.08, one[3], -0.178 if side == 0.0 else -0.158)
		kit.braid([top, top.lerp(end, 0.5) + Vector3(0, 0, -0.006), end], thick, gold, 0.8)
		var down := (end - top).normalized()
		kit.tube(end + down * 0.002, end + down * 0.021, thick * 0.74, 9, iron, HeadKit.METAL)
		for edge: float in [0.002, 0.018]:
			kit.tube(end + down * edge, end + down * (edge + 0.004), thick * 0.84, 9, iron.darkened(0.25), HeadKit.METAL)
		var tip := Vector3(x * 1.10, one[4], end.z - 0.004)
		kit.strand([end + down * 0.018, end.lerp(tip, 0.6) + Vector3(0, 0, -0.004), tip], [thick * 0.55, thick * 0.88, 0.0], 0.85, hair, HeadKit.MATTE, 7, 0.16, Vector3(0, 0, -1), 2)


# --- Hair ---

## Everything painted since `first` in colors that go by where it is.
static func _repaint(kit: HeadKit, first: int, how: Callable) -> void:
	var back := kit.to.affine_inverse()
	for i in range(first, kit._colors.size()):
		kit._colors[i] = how.call(back * kit._points[i], kit._colors[i])


## Long hair by a list like PilotHeads.FALLS, with a color at the end of each lock.
static func _falls(kit: HeadKit, list: Array[Array], behind: Color) -> void:
	kit.strand([Vector3(0, 0.010, 0.080), Vector3(0, -0.090, 0.086), Vector3(0, -0.150, 0.100), Vector3(0, -0.205, 0.112)], [0.056, 0.062, 0.058, 0.034], 0.18, behind, HeadKit.MATTE, 6, 0.10, Vector3(0, 0, 1))
	for fall in list:
		PilotHeads._tress(kit, fall[0], fall[1], fall[2], fall[3], fall[4], fall[5])


## Short and shaved: a shadow on the skin.
static func _shaved(kit: HeadKit, head: Array[Vector4], color: Color) -> void:
	kit.shell = HeadKit.grown(head, 0.0020)
	PilotHeads._cap(kit, PilotHeads.CROP, color, 0.003)


static func _hair(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var head := kit.shell
	var color: Color = who.hair
	var light: Color = who.get("light", color.lightened(0.08))
	var dark: Color = who.get("dark", color.darkened(0.2))
	match str(who.hairdo):
		"mane":
			kit.shell = HeadKit.grown(head, 0.010, 0.010)
			PilotHeads._cap(kit, BEHIND_EARS, dark, 0.014)
			_mane(kit, color, light, dark)
		"streaks":
			_streaks(kit, head, color, light)
		"flames":
			kit.shell = HeadKit.grown(head, 0.006, 0.004)
			PilotHeads._cap(kit, PilotHeads.CROP, dark)
			_flames(kit, dark, color, light)
		"curtains":
			_curtains(kit, head, color, light, dark)
		"horsetail":
			_shaved(kit, head, (who.skin as Color).lerp(Color("4a3436"), 0.62))
			_horsetail(kit, head, color, light, who.jewel)
		"neck curls":
			kit.shell = HeadKit.grown(head, 0.006, 0.000)
			PilotHeads._cap(kit, BEHIND_EARS, color)
			for i in 34:
				var a := 104.0 + fmod(i * 47.0, 152.0)
				var h := 0.030 - 0.150 * fmod(i * 0.41, 1.0) * clampf(1.0 + (absf(a - 180.0) - 50.0) * -0.02, 0.45, 1.0)
				kit.blob(kit.on(a, h, 0.006), Vector3.ONE * (0.0115 + 0.003 * (i % 3)), color if i % 3 else light, HeadKit.MATTE, Basis(Vector3.UP, i), 6, 3)
		"curls":
			kit.shell = HeadKit.grown(head, 0.006, 0.000)
			PilotHeads._cap(kit, PilotHeads.CROP, color)
			for i in 34:
				var a := 70.0 + fmod(i * 61.0, 220.0)
				var h := 0.036 - 0.090 * fmod(i * 0.41, 1.0)
				if a < 112.0 or a > 248.0:
					h = 0.030 + 0.010 * (i % 2)
				kit.blob(kit.on(a, h, 0.004), Vector3.ONE * (0.0125 + 0.003 * (i % 3)), [color, light, color.darkened(0.12)][i % 3], HeadKit.MATTE, Basis(Vector3.UP, i), 6, 3)
			for i in 4:
				kit.blob(kit.on(-34.0 + i * 13.0, 0.046, 0.005), Vector3(0.013, 0.010, 0.009), light if i % 2 else color, HeadKit.MATTE, Basis(Vector3.UP, i), 6, 3)
		"undercut":
			_undercut(kit, head, who)
		"dancer":
			_dancer(kit, head, color, light)
		"top braid":
			_shaved(kit, head, (who.skin as Color).lerp(Color("9a5c4a"), 0.50))
			_top_braid(kit, head, who)
		"slick":
			_slick(kit, head, color, light)
		_:
			if not RacerMore.hair(kit, head, who):
				PilotHeads.hair(kit, str(who.hairdo), color, woman, who.skin)


## fenrir_01: like fur, back from the forehead and off to all sides.
static func _mane(kit: HeadKit, color: Color, light: Color, dark: Color) -> void:
	# The sides and the back in rows, the lowest first, each over the one below it.
	for row in 6:
		var h: float = [-0.086, -0.052, -0.012, 0.030, 0.066, 0.098][row]
		var count: int = [6, 7, 9, 10, 9, 7][row]
		var start: float = [132.0, 120.0, 108.0, 84.0, 66.0, 84.0][row]
		for i in count:
			var a := lerpf(start, 360.0 - start, i / (count - 1.0))
			var out := Vector3(sin(deg_to_rad(a)), 0.0, -cos(deg_to_rad(a)))
			var from := kit.on(a, h, -0.002)
			var much := 0.034 + 0.010 * ((i * 3 + row) % 3)
			var tip := from + out * much + Vector3(0, -0.052 + 0.020 * row * 0.5, 0.030 * clampf(1.0 + out.z, 0.0, 1.0))
			kit.strand([from, from + out * much * 0.62 + Vector3(0, -0.010, 0.006), tip], [0.0185, 0.0215, 0.0], 0.55, [color, light, dark.lightened(0.06)][(i + row) % 3], HeadKit.MATTE, 4, 0.16, Vector3.ZERO, 2)
	# From the forehead over the top, the ones in front the highest.
	for row in 4:
		for i in 7:
			var x := (i - 3) * 0.0240 + (0.012 if row % 2 else 0.0)
			if absf(x) > 0.080:
				continue
			var wild := (i * 5 + row * 3) % 4
			var from := kit.on(rad_to_deg(asin(clampf(x / 0.100, -0.9, 0.9))), 0.088 - absf(x) * 0.24, -0.004) if row == 0 else kit.above(x, -0.078 + row * 0.038, -0.002)
			var z: float = [-0.062, -0.012, 0.030, 0.070][row]
			var over := kit.above(x * 1.10, z + 0.014, 0.024 + 0.004 * wild)
			var tip := over + Vector3(x * 0.40 + 0.010 * (wild - 1.5), 0.012 - row * 0.010 + 0.005 * wild, 0.054 + 0.006 * wild)
			kit.strand([from, from.lerp(over, 0.5) + Vector3(0, 0.012, -0.004), over, tip], [0.0110, 0.0180, 0.0165, 0.0], 0.62, [light, color, dark.lightened(0.05), light.lightened(0.07), color][(i * 2 + row) % 5], HeadKit.MATTE, 5, 0.20, Vector3.UP, 2)


## roc_01: black and combed back, with streaks of white from the temples and over the top.
static func _streaks(kit: HeadKit, head: Array[Vector4], color: Color, light: Color) -> void:
	kit.shell = HeadKit.grown(head, 0.008, 0.009)
	PilotHeads._cap(kit, BEHIND_EARS, color, 0.016)
	for i in 9:
		var x := (i - 4) * 0.0150
		var way := signf(x)
		var from := kit.on(rad_to_deg(asin(clampf(x / 0.080, -0.88, 0.88))), 0.090 - absf(x) * 0.30, -0.004)
		var white := i in [2, 6]
		kit.strand([from, kit.above(x * 1.05, -0.058, 0.004), kit.above(x * 1.08, 0.015, 0.006), kit.on(180.0 - way * absf(x) * 900.0, 0.072, 0.005), kit.on(180.0 - way * absf(x) * 760.0, 0.010, 0.004)], [0.0090, 0.0110, 0.0125, 0.0130, 0.0110], 0.36, light if white else color.lightened(0.07 * (i % 2)), HeadKit.MATTE, 6, 0.10 if white else 0.14)
	for side: float in [-1.0, 1.0]:
		kit.strand([kit.on(side * 54, 0.066, -0.001), kit.on(side * 78, 0.068, 0.004), kit.on(side * 108, 0.058, 0.005), kit.on(side * 138, 0.030, 0.005)], [0.010, 0.0145, 0.0160, 0.0140], 0.36, color.lightened(0.04), HeadKit.MATTE, 6, 0.14)
		# Over the ear.
		kit.strand([kit.on(side * 62, 0.050, 0.000), kit.on(side * 86, 0.044, 0.005), kit.on(side * 112, 0.026, 0.006), kit.on(side * 134, -0.010, 0.006)], [0.010, 0.0135, 0.0140, 0.0120], 0.40, light, HeadKit.MATTE, 6, 0.10)
	_falls(kit, [[116.0, 0.010, Vector3(0.108, -0.330, 0.146), 0.024, 0.0, light], [-116.0, 0.010, Vector3(-0.108, -0.330, 0.146), 0.024, 0.0, light],
		[134.0, 0.020, Vector3(0.078, -0.370, 0.156), 0.030, 0.0, color], [-134.0, 0.020, Vector3(-0.078, -0.370, 0.156), 0.030, 0.0, color],
		[157.0, 0.030, Vector3(0.038, -0.390, 0.160), 0.030, 0.0, color.lightened(0.07)], [-157.0, 0.030, Vector3(-0.038, -0.390, 0.160), 0.030, 0.0, color.lightened(0.07)], [180.0, 0.030, Vector3(0.0, -0.400, 0.163), 0.030, 0.0, color]], color)


## seraph_01: red at the roots, yellow at the tips, and straight up.
static func _flames(kit: HeadKit, dark: Color, color: Color, light: Color) -> void:
	var first := kit._colors.size()
	for row in 6:
		var h: float = [-0.040, -0.004, 0.032, 0.064, 0.092, 0.120][row]
		var count: int = [6, 8, 10, 11, 11, 6][row]
		var start: float = [128.0, 114.0, 96.0, 74.0, 0.0, 0.0][row]
		var high := row / 5.0
		for i in count:
			var a := lerpf(start, 360.0 - start, i / (count - 1.0)) if start > 0.0 else 360.0 * (i + 0.5 * (row % 2)) / count
			var wild := (i * 5 + row * 3) % 4
			var from := kit.on(a, h, -0.006)
			var out := (kit.out_of(a, h) + Vector3.UP * lerpf(0.45, 1.15, high)).normalized()
			var long := lerpf(0.044, 0.100, pow(high, 0.8)) + 0.010 * wild
			var bend := Vector3(cos(i * 2.4 + row), 0.0, sin(i * 1.9 + row)) * 0.016 * (0.4 + high)
			var flat := Vector3(sin(deg_to_rad(a)), 0.3, -cos(deg_to_rad(a)))
			kit.strand([from, from + out * long * 0.40 + bend, from + (out + Vector3.UP * 0.20).normalized() * long * 0.74 - bend * 0.2, from + (out + Vector3.UP * 0.55).normalized() * long + bend * 0.7], [0.0190, 0.0215, 0.0120, 0.0], 0.62, color, HeadKit.MATTE, 5, 0.0, flat, 2)
	var orange := Color("fc6607")
	_repaint(kit, first, func(at: Vector3, _was: Color) -> Color:
		var far := (at / Vector3(0.100, 0.140, 0.118)).length() - 0.95
		var red := dark.lerp(Color("e01a14"), clampf(far / 0.12, 0.0, 1.0))
		return red.lerp(orange, clampf((far - 0.16) / 0.18, 0.0, 1.0)).lerp(light, clampf((far - 0.44) / 0.30, 0.0, 1.0)))


## azathoth_01: parted in the middle, to the shoulders, and not combed.
static func _curtains(kit: HeadKit, head: Array[Vector4], color: Color, light: Color, dark: Color) -> void:
	kit.shell = HeadKit.grown(head, 0.009, 0.012)
	PilotHeads._cap(kit, BEHIND_EARS, dark, 0.018)
	kit.stripe(0.006, 0.088, 0.070, 0.0010, Color("2a1420"))
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var z: float = [-0.090, -0.062, -0.026, 0.016, 0.056][i]
			var a: float = [42.0, 64.0, 90.0, 116.0, 142.0][i]
			var low: float = [0.030, 0.006, 0.020, -0.020, -0.030][i]
			kit.strand([kit.above(side * 0.006, z, -0.001), kit.above(side * 0.040, z - 0.004, 0.016), kit.on(side * a, 0.070, 0.014), kit.on(side * (a + 7.0), low, 0.006)], [0.0095, 0.0210, 0.0215, 0.0110], 0.42, [light, color, light, color, dark][i], HeadKit.MATTE, 6, 0.15)
		# Down the face, in front of the ear on their left and behind it on the right.
		var ahead := -58.0 if side < 0.0 else 72.0
		kit.strand([kit.on(ahead if side < 0.0 else ahead - 10.0, 0.070, 0.010), kit.on(ahead - 4.0 if side < 0.0 else ahead, 0.030, 0.013), kit.on(ahead - 8.0 if side < 0.0 else ahead + 3.0, -0.020 if side < 0.0 else 0.010, 0.012), kit.on(ahead - 6.0 if side < 0.0 else ahead - 2.0, -0.075 if side < 0.0 else -0.020, 0.018)], [0.013, 0.017, 0.013, 0.0], 0.45, light if side < 0.0 else color, HeadKit.MATTE, 6, 0.15)
	_falls(kit, [[-86.0, 0.030, Vector3(-0.112, -0.135, -0.020), 0.022, 0.012, light], [110.0, 0.020, Vector3(0.108, -0.140, 0.052), 0.024, 0.012, color], [-108.0, 0.030, Vector3(-0.118, -0.150, 0.050), 0.026, 0.012, color],
		[130.0, 0.030, Vector3(0.092, -0.180, 0.112), 0.029, 0.013, light], [-130.0, 0.030, Vector3(-0.094, -0.175, 0.112), 0.029, 0.013, color], [154.0, 0.030, Vector3(0.046, -0.190, 0.130), 0.030, 0.012, color], [-154.0, 0.030, Vector3(-0.044, -0.200, 0.130), 0.030, 0.012, light], [180.0, 0.030, Vector3(0.0, -0.205, 0.134), 0.030, 0.012, dark.lightened(0.05)]], dark)
	for side: float in [-1.0, 1.0]:
		# Ends that stick out.
		kit.strand([kit.on(side * 118, 0.050, 0.006), kit.on(side * 124, 0.030, 0.022), kit.on(side * 122, 0.018, 0.052)], [0.010, 0.011, 0.0], 0.5, color, HeadKit.MATTE, 5, 0.15, Vector3.ZERO, 2)
		kit.strand([Vector3(side * 0.106, -0.090, 0.050), Vector3(side * 0.116, -0.118, 0.055), Vector3(side * 0.140, -0.128, 0.052)], [0.012, 0.012, 0.0], 0.5, light, HeadKit.MATTE, 5, 0.15, Vector3.ZERO, 2)


## sleipnir_01: all that is left on top goes up through three gold rings.
static func _horsetail(kit: HeadKit, head: Array[Vector4], color: Color, light: Color, gold: Color) -> void:
	kit.shell = HeadKit.grown(head, 0.0045, 0.006)
	kit.patch([Vector3(0.080, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, color, HeadKit.MATTE, 0.010)
	for i in 11:
		var a := i * 360.0 / 11.0
		var from := kit.on(a, 0.078, -0.002)
		var up := Vector3(0.0, 0.146, 0.040)
		kit.strand([from, kit.on(a, 0.106, 0.003), Vector3(from.x * 0.42, 0.140, lerpf(from.z, 0.040, 0.62)), up], [0.0100, 0.0200, 0.0170, 0.0090], 0.30, light if i % 2 else color, HeadKit.MATTE, 6, 0.14)
	var root := Vector3(0.0, 0.140, 0.040)
	var way := Vector3(0.0, 0.92, 0.38).normalized()
	for i in 3:
		var at := root + way * (0.004 + i * 0.0165)
		kit.tube(at, at + way * 0.0135, 0.0205 - i * 0.0012, 10, gold, HeadKit.SATIN)
	kit.tube(root, root + way * 0.056, 0.0160, 8, color)
	for i in 5:
		var x := (i - 2) * 0.0115
		var z := 0.010 * (i % 2)
		kit.strand([root + way * 0.050, Vector3(x * 0.8, 0.238, 0.092 + z), Vector3(x * 1.5, 0.206, 0.158 + z), Vector3(x * 1.9, 0.080, 0.186 + z), Vector3(x * 1.8 - 0.004, -0.060, 0.178 + z), Vector3(x * 1.6 - 0.034, -0.160 - 0.012 * (i % 3), 0.166 + z), Vector3(x - 0.100, -0.205 + 0.020 * (i % 3), 0.176 + z)], [0.012, 0.020, 0.023, 0.022, 0.018, 0.012, 0.0], 0.8, light if i % 2 else color, HeadKit.MATTE, 6, 0.14, Vector3.ZERO, 2)


## shoggoth_01: shaved on their right, and all of it over to the left.
static func _undercut(kit: HeadKit, head: Array[Vector4], who: Dictionary) -> void:
	var color: Color = who.hair
	var light: Color = who.light
	var dark: Color = who.dark
	_shaved(kit, head, (who.skin as Color).lerp(Color("5a2c36"), 0.72))
	kit.shell = HeadKit.grown(head, 0.010, 0.010)
	kit.patch([Vector3(-0.105, 178, 232), Vector3(-0.050, 168, 250), Vector3(-0.010, 160, 266), Vector3(0.012, 152, 280), Vector3(0.040, 140, 294), Vector3(0.062, 122, 306), Vector3(0.074, 96, 322), Vector3(0.082, 40, 380), Vector3(0.088, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, dark, HeadKit.MATTE, 0.012)
	for i in 5:
		var z := -0.082 + i * 0.036
		kit.strand([kit.above(0.066 - absf(i - 1.5) * 0.004, z + 0.006, -0.003), kit.above(0.026, z, 0.010), kit.above(-0.030, z - 0.002, 0.015), kit.on(-60.0 - i * 21.0, 0.078, 0.013), kit.on(-72.0 - i * 20.0, 0.020, 0.008)], [0.0125, 0.0210, 0.0240, 0.0240, 0.0150], 0.42, light if i % 2 == 0 else color, HeadKit.MATTE, 6, 0.15)
	_falls(kit, [[-66.0, 0.050, Vector3(-0.108, -0.330, -0.146), 0.027, 0.010, color], [-80.0, 0.050, Vector3(-0.132, -0.235, -0.100), 0.027, 0.010, light], [-98.0, 0.045, Vector3(-0.128, -0.190, 0.020), 0.028, 0.008, dark], [-122.0, 0.040, Vector3(-0.108, -0.260, 0.136), 0.032, 0.008, color],
		[-148.0, 0.040, Vector3(-0.060, -0.300, 0.150), 0.032, 0.008, light], [-173.0, 0.040, Vector3(-0.014, -0.300, 0.154), 0.030, 0.008, color], [164.0, 0.030, Vector3(0.028, -0.270, 0.150), 0.024, 0.008, dark]], dark)


## kanthaka_01: smooth from the parting to a thick braid over her left shoulder, and a ribbon.
static func _dancer(kit: HeadKit, head: Array[Vector4], color: Color, light: Color) -> void:
	kit.shell = HeadKit.grown(head, 0.010, 0.009)
	PilotHeads._cap(kit, BEHIND_EARS, color, 0.016)
	PilotHeads._parted(kit, color, 0.0, 0.026)
	for side: float in [-1.0, 1.0]:
		kit.strand([kit.on(side * 80, 0.034, 0.002), kit.on(side * 108, 0.022, 0.007), kit.on(side * 134, -0.018, 0.010), kit.on(side * 158, -0.058, 0.012)], [0.012, 0.020, 0.024, 0.020], 0.45, light, HeadKit.MATTE, 6, 0.14)
	kit.blob(Vector3(-0.012, -0.066, 0.096), Vector3(0.062, 0.040, 0.030), color, HeadKit.MATTE, Basis.IDENTITY, 8, 4)
	PilotHeads.shoulder_braid(kit, -1.0, light, 0.033, Vector3(0.046, -0.080, 0.096))
	for one: Array in [[0.0165, 0.0050, Color("2b418c")], [0.0095, 0.0085, Color("f2f7fb")]]:
		var lift := float(one[1])
		var path := PackedVector3Array()
		for a: float in [-86.0, -62.0, -34.0, 0.0, 34.0, 62.0, 86.0]:
			# An arch over the head from ear to ear, a little ahead of the middle.
			var x := sin(deg_to_rad(a)) * 0.100
			var z := -0.030 + 0.030 * absf(a) / 86.0
			path.append(kit.above(x, z, lift + 0.010) if absf(a) < 60.0 else kit.on(signf(a) * (72.0 if absf(a) < 80.0 else 88.0), 0.074 if absf(a) < 80.0 else 0.024, lift + 0.007))
		kit.strand(path, [one[0], one[0], one[0], one[0]], 0.20, one[2], HeadKit.SATIN, 6, 0.04, Vector3.ZERO, 3)


## mjolnir_01: a braid from the forehead over the top and down the back.
static func _top_braid(kit: HeadKit, head: Array[Vector4], who: Dictionary) -> void:
	var color: Color = who.hair
	var gold: Color = who.light
	kit.shell = HeadKit.grown(head, 0.009, 0.010)
	kit.patch([Vector3(0.070, 150, 210), Vector3(0.084, 122, 238), Vector3(0.092, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, color, HeadKit.MATTE, 0.012)
	for i in 7:
		var x := (i - 3) * 0.0185
		var from := kit.on(rad_to_deg(asin(clampf(x / 0.086, -0.9, 0.9))), 0.086, 0.000)
		kit.strand([from, kit.above(x * 1.05, -0.048, 0.008), kit.above(x * 0.95, 0.020, 0.010), kit.on(180.0 - x * 480.0, 0.094, 0.010), kit.on(180.0 - x * 160.0, 0.062, 0.010)], [0.0115, 0.0140, 0.0145, 0.0130, 0.0090], 0.45, gold if i % 2 == 0 else color, HeadKit.MATTE, 6, 0.16)
	var end := Vector3(0.020, -0.150, 0.156)
	kit.braid([Vector3(0, 0.066, 0.124), Vector3(0.004, 0.010, 0.142), Vector3(0.012, -0.070, 0.146), end], 0.028, gold, 0.8)
	kit.tube(end + Vector3(0, 0.004, 0), end + Vector3(0.002, -0.018, 0.002), 0.0195, 9, who.jewel, HeadKit.METAL)
	kit.strand([end + Vector3(0.002, -0.014, 0.002), end + Vector3(0.004, -0.045, 0.004), end + Vector3(0.006, -0.082, 0.004)], [0.014, 0.022, 0.0], 0.85, color, HeadKit.MATTE, 7, 0.16, Vector3(0, 0, 1), 2)


## gungnir_01: flat on the head, back from a sharp point in the middle.
static func _slick(kit: HeadKit, head: Array[Vector4], color: Color, light: Color) -> void:
	kit.shell = HeadKit.grown(head, 0.005, 0.005)
	var line: Array[Vector3] = [Vector3(-0.078, 140, 220), Vector3(-0.045, 122, 238), Vector3(-0.015, 112, 248), Vector3(0.006, 100, 260), Vector3(0.010, 80, 280), Vector3(0.050, 70, 290), Vector3(0.074, 62, 298), Vector3(0.094, 46, 314), Vector3(0.106, 0, 360)]
	PilotHeads._cap(kit, line, color, 0.010)
	kit.patch([Vector3(0.071, -1, 1), Vector3(0.088, -13, 13), Vector3(0.1075, -36, 36)], 0.0004, light, HeadKit.MATTE, 0.008)
	for i in 7:
		var x := (i - 3) * 0.0180
		var way := signf(x)
		var a := rad_to_deg(asin(clampf(x / 0.080, -0.86, 0.86)))
		var from := kit.on(a, 0.098 if i == 3 else 0.106 - maxf(absf(x) - 0.030, 0.0) * 0.55, -0.002)
		kit.strand([from, kit.above(x * 1.02, -0.026, 0.002), kit.above(x * 1.02, 0.030, 0.003), kit.on(180.0 - way * absf(x) * 780.0, 0.064, 0.003), kit.on(180.0 - way * absf(x) * 560.0, 0.000, 0.001)], [0.0090, 0.0125, 0.0130, 0.0125, 0.0080], 0.26, light if i % 2 else color, HeadKit.MATTE, 6, 0.14)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.strand([kit.on(side * (70.0 - i * 2.0), 0.074 - i * 0.022, 0.000), kit.on(side * 96, 0.068 - i * 0.021, 0.003), kit.on(side * 124, 0.050 - i * 0.022, 0.003), kit.on(side * 150, 0.026 - i * 0.022, 0.001)], [0.0080, 0.0120, 0.0120, 0.0070], 0.26, color if i % 2 else light, HeadKit.MATTE, 6, 0.14)
