class_name PilotHeads
## The bare heads of the pilots: skull, face, beard and hair, each on its own, so that any of
## them can be swapped. See PilotLooks for who has what, and HeadKit for angles and heights.

## Shells for HeadKit. A man's jaw is wide, a woman's narrow with a small chin.
const MAN: Array[Vector4] = [
	Vector4(-0.131, 0.030, 0.088, -0.030), Vector4(-0.120, 0.053, 0.100, 0.000), Vector4(-0.098, 0.070, 0.103, 0.040),
	Vector4(-0.066, 0.080, 0.101, 0.078), Vector4(-0.030, 0.086, 0.101, 0.098), Vector4(0.002, 0.089, 0.098, 0.108),
	Vector4(0.028, 0.091, 0.105, 0.113), Vector4(0.060, 0.092, 0.103, 0.114), Vector4(0.090, 0.083, 0.088, 0.103),
	Vector4(0.114, 0.060, 0.060, 0.076), Vector4(0.129, 0.026, 0.020, 0.036)]
const WOMAN: Array[Vector4] = [
	Vector4(-0.130, 0.018, 0.086, -0.036), Vector4(-0.120, 0.035, 0.096, -0.006), Vector4(-0.098, 0.055, 0.099, 0.034),
	Vector4(-0.066, 0.070, 0.098, 0.072), Vector4(-0.030, 0.080, 0.098, 0.094), Vector4(0.002, 0.084, 0.096, 0.104),
	Vector4(0.028, 0.087, 0.101, 0.110), Vector4(0.060, 0.088, 0.100, 0.112), Vector4(0.090, 0.080, 0.087, 0.101),
	Vector4(0.114, 0.057, 0.060, 0.074), Vector4(0.129, 0.024, 0.020, 0.034)]
## Where hair begins, for patch(): cut short round the ears, or going down behind them.
const CROP: Array[Vector3] = [
	Vector3(-0.080, 142, 218), Vector3(-0.045, 122, 238), Vector3(-0.015, 112, 248), Vector3(0.006, 100, 260), Vector3(0.010, 78, 282),
	Vector3(0.034, 66, 294), Vector3(0.056, 58, 302), Vector3(0.070, 46, 314), Vector3(0.079, 28, 332), Vector3(0.084, 0, 360)]
const LONG: Array[Vector3] = [
	Vector3(-0.105, 128, 232), Vector3(-0.050, 108, 252), Vector3(-0.010, 94, 266), Vector3(0.010, 78, 282), Vector3(0.040, 65, 295),
	Vector3(0.062, 52, 308), Vector3(0.076, 34, 326), Vector3(0.086, 0, 360)]
const FRINGE: Array[Vector3] = [
	Vector3(-0.105, 128, 232), Vector3(-0.050, 104, 256), Vector3(-0.010, 88, 272), Vector3(0.020, 72, 288), Vector3(0.034, 58, 302), Vector3(0.0345, 0, 360)]
## Eyes, lids and brows of a man and a woman, for their right side.
const EYES: Array[PackedVector2Array] = [
	[Vector2(0.0140, -0.0020), Vector2(0.0070, 0.0042), Vector2(-0.0025, 0.0056), Vector2(-0.0110, 0.0038), Vector2(-0.0152, 0.0002), Vector2(-0.0095, -0.0040), Vector2(0.0005, -0.0052), Vector2(0.0090, -0.0042)],
	[Vector2(0.0150, -0.0030), Vector2(0.0075, 0.0050), Vector2(-0.0020, 0.0074), Vector2(-0.0110, 0.0056), Vector2(-0.0172, 0.0018), Vector2(-0.0110, -0.0042), Vector2(0.0000, -0.0062), Vector2(0.0095, -0.0054)]]
const LIDS: Array[PackedVector2Array] = [
	[Vector2(0.0152, -0.0014), Vector2(0.0074, 0.0066), Vector2(-0.0027, 0.0081), Vector2(-0.0120, 0.0060), Vector2(-0.0172, 0.0010), Vector2(-0.0152, 0.0000), Vector2(-0.0110, 0.0036), Vector2(-0.0025, 0.0053), Vector2(0.0070, 0.0039), Vector2(0.0140, -0.0022)],
	[Vector2(0.0164, -0.0024), Vector2(0.0082, 0.0082), Vector2(-0.0025, 0.0110), Vector2(-0.0125, 0.0092), Vector2(-0.0240, 0.0082), Vector2(-0.0172, 0.0012), Vector2(-0.0110, 0.0052), Vector2(-0.0020, 0.0070), Vector2(0.0075, 0.0046), Vector2(0.0150, -0.0032)]]
const BROWS: Array[PackedVector2Array] = [
	[Vector2(0.0165, -0.0034), Vector2(0.0165, 0.0026), Vector2(-0.0040, 0.0056), Vector2(-0.0190, 0.0004), Vector2(-0.0182, -0.0020), Vector2(-0.0040, 0.0004)],
	[Vector2(0.0140, -0.0022), Vector2(0.0140, 0.0012), Vector2(-0.0060, 0.0062), Vector2(-0.0190, 0.0004), Vector2(-0.0060, 0.0034)]]
## Hair that hangs down: the angle and height where each lock comes out of the rest, where it
## ends, half its width and how much it waves.
const FALLS := {
	"long": [[100, 0.03, Vector3(0.088, -0.175, 0.045), 0.026, 0.0], [-100, 0.03, Vector3(-0.088, -0.175, 0.045), 0.026, 0.0], [125, 0.03, Vector3(0.080, -0.200, 0.090), 0.030, 0.0],
		[-125, 0.03, Vector3(-0.080, -0.200, 0.090), 0.030, 0.0], [153, 0.03, Vector3(0.042, -0.210, 0.112), 0.032, 0.0], [-153, 0.03, Vector3(-0.042, -0.210, 0.112), 0.032, 0.0], [180, 0.03, Vector3(0.0, -0.215, 0.118), 0.032, 0.0]],
	"doll": [[76, 0.03, Vector3(0.094, -0.330, -0.140), 0.027, 0.0], [-76, 0.03, Vector3(-0.094, -0.330, -0.140), 0.027, 0.0], [97, 0.03, Vector3(0.118, -0.215, 0.020), 0.028, 0.0], [-97, 0.03, Vector3(-0.118, -0.215, 0.020), 0.028, 0.0],
		[122, 0.03, Vector3(0.100, -0.330, 0.135), 0.032, 0.0], [-122, 0.03, Vector3(-0.100, -0.330, 0.135), 0.032, 0.0], [150, 0.03, Vector3(0.052, -0.360, 0.150), 0.034, 0.0], [-150, 0.03, Vector3(-0.052, -0.360, 0.150), 0.034, 0.0], [180, 0.03, Vector3(0.0, -0.365, 0.155), 0.034, 0.0]],
	"waves_left": [[-72, 0.045, Vector3(-0.100, -0.330, -0.150), 0.034, 0.016], [-92, 0.045, Vector3(-0.128, -0.235, -0.050), 0.032, 0.014], [-115, 0.04, Vector3(-0.115, -0.260, 0.125), 0.034, 0.014], [112, 0.02, Vector3(0.105, -0.200, 0.075), 0.030, 0.010],
		[-145, 0.04, Vector3(-0.060, -0.320, 0.150), 0.036, 0.014], [145, 0.04, Vector3(0.065, -0.290, 0.150), 0.036, 0.014], [180, 0.04, Vector3(0.0, -0.330, 0.158), 0.036, 0.014]],
	"lavender": [[84, 0.03, Vector3(0.150, -0.215, -0.030), 0.020, 0.016], [-74, 0.04, Vector3(-0.105, -0.345, -0.150), 0.030, 0.016], [-95, 0.04, Vector3(-0.140, -0.225, -0.010), 0.028, 0.014], [104, 0.04, Vector3(0.125, -0.200, 0.070), 0.030, 0.014],
		[-122, 0.04, Vector3(-0.105, -0.290, 0.140), 0.034, 0.014], [128, 0.04, Vector3(0.100, -0.290, 0.140), 0.034, 0.014], [155, 0.04, Vector3(0.045, -0.330, 0.150), 0.034, 0.014], [-155, 0.04, Vector3(-0.045, -0.330, 0.150), 0.034, 0.014], [180, 0.04, Vector3(0.0, -0.340, 0.158), 0.034, 0.014]],
	"wind": [[86, 0.00, Vector3(0.112, -0.330, -0.140), 0.020, 0.010], [-82, 0.00, Vector3(-0.100, -0.250, -0.120), 0.020, 0.008], [105, 0.01, Vector3(0.150, -0.215, 0.075), 0.028, 0.012], [-105, 0.01, Vector3(-0.165, -0.205, 0.090), 0.028, 0.012],
		[-118, 0.01, Vector3(-0.215, -0.170, 0.130), 0.016, 0.014], [128, 0.01, Vector3(0.110, -0.290, 0.150), 0.032, 0.012], [-128, 0.01, Vector3(-0.115, -0.290, 0.150), 0.032, 0.012], [155, 0.01, Vector3(0.048, -0.330, 0.155), 0.034, 0.012], [-155, 0.01, Vector3(-0.048, -0.330, 0.155), 0.034, 0.012], [180, 0.01, Vector3(0.0, -0.340, 0.160), 0.034, 0.012]],
	"red_curls": [[-74, 0.03, Vector3(-0.105, -0.320, -0.145), 0.030, 0.020], [-90, 0.03, Vector3(-0.135, -0.225, -0.040), 0.030, 0.018], [96, 0.02, Vector3(0.118, -0.205, 0.040), 0.030, 0.016], [-118, 0.03, Vector3(-0.115, -0.260, 0.125), 0.034, 0.018],
		[122, 0.03, Vector3(0.110, -0.235, 0.120), 0.034, 0.018], [148, 0.03, Vector3(0.055, -0.290, 0.148), 0.036, 0.018], [-148, 0.03, Vector3(-0.055, -0.300, 0.148), 0.036, 0.018], [180, 0.03, Vector3(0.0, -0.310, 0.155), 0.036, 0.018]],
	"black_waves": [[82, 0.05, Vector3(0.112, -0.340, -0.140), 0.030, 0.018], [-76, 0.05, Vector3(-0.110, -0.350, -0.145), 0.032, 0.018], [98, 0.05, Vector3(0.155, -0.220, 0.000), 0.032, 0.016], [-96, 0.05, Vector3(-0.150, -0.225, 0.000), 0.032, 0.016],
		[122, 0.05, Vector3(0.120, -0.290, 0.140), 0.036, 0.018], [-122, 0.05, Vector3(-0.120, -0.290, 0.140), 0.036, 0.018], [150, 0.05, Vector3(0.056, -0.350, 0.155), 0.038, 0.016], [-150, 0.05, Vector3(-0.056, -0.350, 0.155), 0.038, 0.016], [180, 0.05, Vector3(0.0, -0.360, 0.160), 0.038, 0.016]],
	"half_braid": [[92, 0.03, Vector3(0.125, -0.215, 0.030), 0.022, 0.010], [112, 0.04, Vector3(0.115, -0.230, 0.110), 0.030, 0.008], [-112, 0.04, Vector3(-0.115, -0.230, 0.110), 0.030, 0.008], [138, 0.04, Vector3(0.075, -0.300, 0.145), 0.034, 0.008],
		[-138, 0.04, Vector3(-0.075, -0.300, 0.145), 0.034, 0.008], [160, 0.04, Vector3(0.030, -0.330, 0.152), 0.034, 0.008], [-160, 0.04, Vector3(-0.030, -0.330, 0.152), 0.034, 0.008]],
	"silver_side": [[-68, 0.055, Vector3(-0.105, -0.315, -0.145), 0.034, 0.022], [-88, 0.055, Vector3(-0.135, -0.220, -0.050), 0.034, 0.020], [-112, 0.05, Vector3(-0.120, -0.240, 0.110), 0.036, 0.018], [-142, 0.05, Vector3(-0.068, -0.280, 0.145), 0.036, 0.016],
		[108, 0.02, Vector3(0.094, -0.125, 0.070), 0.026, 0.006], [135, 0.03, Vector3(0.070, -0.170, 0.110), 0.032, 0.008], [165, 0.04, Vector3(0.020, -0.250, 0.142), 0.036, 0.012]],
	"sea_waves": [[78, 0.05, Vector3(0.125, -0.330, -0.145), 0.032, 0.018], [-76, 0.05, Vector3(-0.118, -0.360, -0.145), 0.034, 0.020], [96, 0.05, Vector3(0.160, -0.215, -0.010), 0.034, 0.018], [-95, 0.05, Vector3(-0.155, -0.220, -0.010), 0.034, 0.018],
		[120, 0.05, Vector3(0.125, -0.290, 0.140), 0.038, 0.018], [-120, 0.05, Vector3(-0.125, -0.290, 0.140), 0.038, 0.018], [150, 0.05, Vector3(0.058, -0.350, 0.155), 0.038, 0.016], [-150, 0.05, Vector3(-0.058, -0.350, 0.155), 0.038, 0.016], [180, 0.05, Vector3(0.0, -0.360, 0.162), 0.038, 0.016]],
	"sea_left": [[-70, 0.055, Vector3(-0.100, -0.370, -0.150), 0.036, 0.020], [-88, 0.055, Vector3(-0.140, -0.260, -0.090), 0.036, 0.020], [-108, 0.05, Vector3(-0.150, -0.215, 0.030), 0.034, 0.016], [112, 0.03, Vector3(0.100, -0.190, 0.080), 0.030, 0.008],
		[-135, 0.05, Vector3(-0.090, -0.300, 0.145), 0.038, 0.016], [138, 0.04, Vector3(0.070, -0.240, 0.135), 0.034, 0.010], [180, 0.05, Vector3(-0.005, -0.310, 0.155), 0.038, 0.014]],
}
const DARK := Color("1c1418")


static func make(who: Dictionary, woman: bool) -> Mesh:
	var kit := HeadKit.new()
	person(kit, who, woman)
	return kit.mesh()


## Somebody's whole head. One who gets a mask over it is drawn without their eyes, those go on
## top of it. The kit's shell is their hair afterwards, for what they wear in it.
static func person(kit: HeadKit, who: Dictionary, woman: bool, with_eyes := true) -> void:
	kit.shell = skull(who, woman)
	var skin: Color = who.skin
	kit.wrap(16, skin)
	nose(kit, skin, woman)
	for side: float in [-1.0, 1.0]:
		kit.blob(Vector3(side * (0.086 if woman else 0.091), -0.004, 0.008), Vector3(0.008, 0.021, 0.014), skin, HeadKit.MATTE, Basis(Vector3.RIGHT, -0.2), 6)
		if who.has("earring"):
			kit.blob(Vector3(side * 0.092, -0.034, 0.006), Vector3(0.006, 0.009, 0.006), who.earring, HeadKit.METAL, Basis.IDENTITY, 6, 2)
	if with_eyes:
		eyes(kit, who, woman)
	brows(kit, who, woman)
	mouth(kit, who, woman)
	if who.has("freckles"):
		for spot: Vector2 in [Vector2(14, -0.014), Vector2(20, -0.022), Vector2(26, -0.015), Vector2(32, -0.023), Vector2(38, -0.014)]:
			for side: float in [-1.0, 1.0]:
				kit.knob(side * spot.x, spot.y, 0.0017, 0.0012, 0.0, skin.darkened(0.28), HeadKit.MATTE, 5)
	if who.has("scar"):
		kit.decal([Vector2(-0.0015, 0.024), Vector2(0.001, 0.022), Vector2(0.003, -0.026), Vector2(0.0015, -0.028)], -27, 0.004, 0.0045, skin.lerp(Color("d07a70"), 0.55), HeadKit.MATTE, 0.0, 12.0)
	beard(kit, str(who.get("beard", "")), who.hair, skin)
	hair(kit, str(who.hairdo), who.hair, woman, skin)


## The bones. "jaw" in PilotLooks.FACES makes a jaw wider or narrower than others have it.
static func skull(who: Dictionary, woman: bool) -> Array[Vector4]:
	var made: Array[Vector4] = []
	var jaw := float(who.get("jaw", 1.0))
	for ring: Vector4 in WOMAN if woman else MAN:
		made.append(Vector4(ring.x, ring.y * lerpf(jaw, 1.0, clampf(inverse_lerp(-0.09, 0.01, ring.x), 0.0, 1.0)), ring.z, ring.w))
	return made


# --- The face ---

static func eyes(kit: HeadKit, who: Dictionary, woman: bool, lift := 0.0022) -> void:
	var kind := 1 if woman else 0
	for side: float in [-1.0, 1.0]:
		var at := kit.spot(side * 22.0, 0.001, lift).scaled_local(Vector3(1.22, 1.32, 1.0))
		kit.plate(EYES[kind] if side > 0.0 else HeadKit.mirrored(EYES[kind]), at, Color("f3f0ea"))
		kit.plate(HeadKit.round_shape(0.0064, 0.0066, 10), at.translated_local(Vector3(0, 0.0004, 0.0007)), who.eyes)
		kit.plate(HeadKit.round_shape(0.0032, 0.0034, 8), at.translated_local(Vector3(0, 0.0006, 0.0013)), DARK)
		kit.plate(HeadKit.round_shape(0.0015, 0.0015, 6), at.translated_local(Vector3(0.0018, 0.0026, 0.0019)), Color.WHITE)
		kit.plate(LIDS[kind] if side > 0.0 else HeadKit.mirrored(LIDS[kind]), at.translated_local(Vector3(0, 0, 0.0021)), DARK)


static func brows(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var kind := 1 if woman else 0
	var color: Color = who.get("brows", (who.hair as Color).darkened(0.25))
	for side: float in [-1.0, 1.0]:
		kit.plate(BROWS[kind] if side > 0.0 else HeadKit.mirrored(BROWS[kind]), kit.spot(side * 21.5, 0.028 if woman else 0.0235, 0.0035).scaled_local(Vector3(1.15, 1.15, 1.0)), color, HeadKit.MATTE, 0.003)


static func mouth(kit: HeadKit, who: Dictionary, woman: bool) -> void:
	var skin: Color = who.skin
	var lips: Color = who.get("lips", skin.lerp(Color("8a3a34"), 0.38))
	if woman:
		kit.patch([Vector3(-0.0695, -15, 15), Vector3(-0.0655, -12, 12), Vector3(-0.0615, -5, 5)], 0.0030, lips, HeadKit.SATIN)
		kit.patch([Vector3(-0.0805, -6, 6), Vector3(-0.0775, -11, 11), Vector3(-0.0705, -14, 14)], 0.0042, lips.lightened(0.10), HeadKit.SATIN, 0.003)
	else:
		kit.patch([Vector3(-0.0700, -15, 15), Vector3(-0.0668, -9, 9)], 0.0018, lips)
		kit.patch([Vector3(-0.0780, -8, 8), Vector3(-0.0710, -14, 14)], 0.0028, lips, HeadKit.MATTE, 0.002)
	kit.patch([Vector3(-0.0712, -17, 17), Vector3(-0.0692, -17, 17)], 0.0046, lips.darkened(0.55), HeadKit.MATTE, 0.0, 0.0022)


## With `out` it is the bump a mask makes over a nose, which ends halfway down.
static func nose(kit: HeadKit, color: Color, woman: bool, out := 0.0, look := HeadKit.MATTE) -> void:
	var part := 0.62 if out > 0.0 else 1.0
	var from := kit.on(0.0, 0.016).z + 0.002
	var tip := Vector3(0.0048, -0.029, kit.on(0.0, -0.029).z - (0.0175 if woman else 0.022))
	var wing := Vector3(0.0130 if woman else 0.0170, -0.040, kit.on(10.0, -0.040).z + 0.001)
	var top := Vector3(0.0050 if woman else 0.0062, 0.016, from)
	tip = top.lerp(tip, part)
	wing = top.lerp(wing, part)
	var under := Vector3(0.0, wing.y - 0.003, wing.z - 0.004)
	top += Vector3(out, out, -out)
	tip += Vector3(out * 0.6, 0.0, -out)
	wing += Vector3(out, 0.0, -out)
	var flip := Vector3(-1, 1, 1)
	kit.face([top * flip, top, tip, tip * flip], Vector3(0, 0, -1), color, look)
	for side: Vector3 in [Vector3.ONE, flip]:
		kit.face([top * side, wing * side, tip * side], Vector3(side.x, 0, -0.3), color, look)
		kit.face([tip * side, wing * side, under], Vector3(0, -1, -0.2), color.darkened(0.12), look)
	kit.face([tip, tip * flip, under], Vector3(0, -1, 0), color.darkened(0.12), look)


static func beard(kit: HeadKit, kind: String, color: Color, skin: Color) -> void:
	if kind == "":
		return
	var thick := 0.0012 if kind == "stubble" else 0.0055 if kind in ["short", "goatee", "mustache", "horseshoe"] else 0.0095
	var deep := 0.0 if kind == "stubble" else thick + 0.002
	var paint := skin.lerp(color, 0.42) if kind == "stubble" else color
	if kind in ["short", "full", "stubble"]:
		kit.patch([Vector3(-0.1305, -70, 70), Vector3(-0.118, -86, 86), Vector3(-0.098, -92, 92), Vector3(-0.0835, -93, 93)], thick, paint, HeadKit.MATTE, deep)
		for side: float in [-1.0, 1.0]:
			var rows: Array[Vector3] = []
			for row: Vector3 in [Vector3(-0.0835, 27, 93), Vector3(-0.060, 36, 95), Vector3(-0.036, 62, 97), Vector3(0.012, 80, 98)]:
				rows.append(row if side > 0.0 else Vector3(row.x, -row.z, -row.y))
			kit.patch(rows, thick * 0.8, paint, HeadKit.MATTE, deep)
	if kind == "full":
		var tuft := PackedVector3Array([Vector3(0, -0.100, -0.092), Vector3(0, -0.135, -0.098), Vector3(0, -0.168, -0.086)])
		kit.strand(tuft, [0.050, 0.046, 0.016], 0.55, paint, HeadKit.MATTE, 8, 0.10, Vector3(0, 0, -1), 2)
	if kind == "goatee":
		kit.patch([Vector3(-0.1305, -44, 44), Vector3(-0.112, -30, 30), Vector3(-0.0835, -20, 20)], thick + 0.002, paint, HeadKit.MATTE, deep + 0.002)
	if kind == "horseshoe":
		for side: float in [-1.0, 1.0]:
			kit.strand([kit.on(0, -0.053, 0.006), kit.on(side * 17, -0.056, 0.006), kit.on(side * 23, -0.080, 0.006), kit.on(side * 26, -0.112, 0.006)], [0.006, 0.0075, 0.0075, 0.005], 0.6, paint)
	elif kind != "stubble":
		for side: float in [-1.0, 1.0]:
			kit.strand([kit.on(0, -0.053, 0.004), kit.on(side * 12, -0.056, 0.005), kit.on(side * 25, -0.066 if kind != "mustache" else -0.070, 0.004)], [0.0052, 0.0070, 0.0012], 0.65, paint)


# --- Hair ---

static func _cap(kit: HeadKit, line: Array[Vector3], color: Color, deep := 0.014) -> void:
	var rows: Array[Vector3] = line.duplicate()
	for ring in kit.shell:
		if ring.x > rows[-1].x + 0.004:
			rows.append(Vector3(ring.x, 0, 360))
	kit.patch(rows, 0.0, color, HeadKit.MATTE, deep)


## One lock that hangs from the shell to somewhere below.
static func _tress(kit: HeadKit, angle: float, high: float, till: Vector3, half: float, wave: float, color: Color) -> void:
	var path := PackedVector3Array([kit.on(angle, high, -0.004), kit.on(angle, (high - 0.045) * 0.5, 0.004)])
	var from := kit.on(angle, -0.045, 0.006)
	path.append(from)
	var place := kit.spot(angle, -0.02)
	var turn := 1.0 if angle > 0.0 else -1.0
	for i in range(1, 7):
		var t := i / 6.0
		path.append(from.lerp(till, t) + place.basis.x * sin(t * 7.6) * wave * turn * (0.6 + t * 0.6) + place.basis.z * sin(t * PI) * 0.010)
	kit.strand(path, [half * 0.6, half * 0.95, half, half, half * 0.95, half * 0.85, half * 0.7, half * 0.45, 0.0], 0.42, color, HeadKit.MATTE, 6, 0.16, Vector3.ZERO, 2)


## Broad locks from a parting on top down to the temples. `part` is how far that is over to
## their right, `high` how low they come down.
static func _parted(kit: HeadKit, color: Color, part: float, low := 0.010, sides: Array[float] = [-1.0, 1.0]) -> void:
	for side in sides:
		for i in 4:
			var z: float = [-0.076, -0.040, 0.000, 0.045][i]
			var angle: float = [66.0, 88.0, 112.0, 140.0][i]
			var from := kit.above(part, z, 0.000)
			var half := kit.above(side * 0.052, z + 0.004, 0.004)
			kit.strand([from, half, kit.on(side * angle, 0.066, 0.003), kit.on(side * (angle + 6.0), low, 0.000)], [0.010, 0.022, 0.024, 0.012], 0.34, color.lightened(0.05 if i % 2 == 0 else 0.0), HeadKit.MATTE, 6, 0.14)


## Combed back from the forehead over the top.
static func _combed(kit: HeadKit, color: Color, low := 0.030) -> void:
	for i in 7:
		var x := (i - 3) * 0.024
		var way := signf(x)
		var from := kit.on(rad_to_deg(asin(clampf(x / 0.088, -0.86, 0.86))), 0.088 - absf(x) * 0.25, -0.006)
		kit.strand([from, kit.above(x * 1.02, -0.062, 0.003), kit.above(x * 1.0, 0.020, 0.004), kit.on(180.0 - way * absf(x) * 700.0, 0.070, 0.004), kit.on(180.0 - way * absf(x) * 480.0, low, 0.0)], [0.013, 0.0145, 0.0155, 0.0150, 0.010], 0.36, color.lightened(0.06 if i % 2 == 0 else 0.0))


static func _spikes(kit: HeadKit, color: Color, count: int, long: float, half: float, lean: Vector3) -> void:
	for i in count:
		var angle := fmod(i * 271.76, 360.0)
		var high := lerpf(0.055, 0.128, sqrt(fmod(i * 0.57, 1.0)))
		if (angle < 60.0 or angle > 300.0) and high < 0.090:
			high = 0.096
		var from := kit.on(angle, high, -0.006)
		var out := (kit.out_of(angle, high) + lean + Vector3(sin(i * 2.1), 0.25, cos(i * 1.7)) * 0.28).normalized()
		kit.strand([from, from + out * long * 0.5, from + (out + lean * 0.7).normalized() * long], [half, half * 0.8, 0.0], 0.6, color.lightened(0.05 * (i % 3)), HeadKit.MATTE, 5, 0.14, Vector3.UP if absf(out.y) < 0.8 else Vector3.BACK, 2)


## A braid from behind the neck over the shoulder, `side` 1 on their right.
static func shoulder_braid(kit: HeadKit, side: float, color: Color, thick := 0.029, from := Vector3(0.040, -0.075, 0.092)) -> void:
	kit.braid([from * Vector3(side, 1, 1), Vector3(side * 0.098, -0.150, 0.052), Vector3(side * 0.112, -0.205, -0.050), Vector3(side * 0.098, -0.275, -0.135), Vector3(side * 0.085, -0.370, -0.158)], thick, color)
	kit.strand([Vector3(side * 0.085, -0.372, -0.158), Vector3(side * 0.083, -0.395, -0.158), Vector3(side * 0.080, -0.425, -0.152)], [thick * 0.35, thick * 0.6, 0.0], 0.8, color)


static func hair(kit: HeadKit, kind: String, color: Color, woman: bool, skin: Color) -> void:
	var head: Array[Vector4] = WOMAN if woman else MAN
	match kind:
		"bald":
			kit.shell = HeadKit.grown(head, 0.001)
		"buzz":
			kit.shell = HeadKit.grown(head, 0.0025)
			_cap(kit, CROP, skin.lerp(color, 0.75), 0.004)
		"mohawk":
			kit.shell = HeadKit.grown(head, 0.0018)
			_cap(kit, CROP, skin.lerp(color, 0.55), 0.003)
			for i in 10:
				var t := i / 9.0
				var from := kit.above(0.0, lerpf(-0.082, 0.070, t), -0.006) if i < 8 else kit.on(180.0, lerpf(0.075, 0.035, (i - 8.0)), -0.006)
				var out := Vector3(0, sin(lerpf(0.75, 2.9, t)), -cos(lerpf(0.75, 2.9, t)))
				kit.strand([from, from + out * 0.030, from + (out + Vector3(0, 0, 0.35)).normalized() * 0.060], [0.017, 0.015, 0.0], 0.8, color.lightened(0.07 * (i % 2)), HeadKit.MATTE, 5, 0.14, Vector3.RIGHT, 2)
		"short":
			kit.shell = HeadKit.grown(head, 0.007, 0.004)
			_cap(kit, CROP, color)
			for i in 6:
				var x := (i - 2.5) * 0.026
				kit.strand([kit.above(x * 0.7, -0.030, 0.0), kit.above(x * 0.9, -0.066, 0.004), kit.on(rad_to_deg(asin(clampf(x / 0.086, -0.9, 0.9))), 0.082, 0.004)], [0.012, 0.015, 0.006], 0.45, color.lightened(0.05 * (i % 2)))
		"side":
			kit.shell = HeadKit.grown(head, 0.008, 0.007)
			_cap(kit, CROP, color)
			for i in 6:
				var x := 0.050 - i * 0.020
				kit.strand([kit.above(x * 0.9, 0.050, -0.004), kit.above(x, 0.000, 0.004), kit.above(x - 0.008, -0.052, 0.012), kit.on(rad_to_deg(asin(clampf((x - 0.030) / 0.086, -0.9, 0.9))), 0.083 - 0.004 * (i % 2), 0.008)], [0.012, 0.017, 0.018, 0.007], 0.55, color.lightened(0.06 * (i % 2)))
		"swept":
			kit.shell = HeadKit.grown(head, 0.008, 0.008)
			_cap(kit, CROP, color)
			_combed(kit, color)
		"messy":
			kit.shell = HeadKit.grown(head, 0.008, 0.006)
			_cap(kit, CROP, color)
			_spikes(kit, color, 26, 0.042, 0.017, Vector3(0.2, 0.1, -0.35))
		"spiky":
			kit.shell = HeadKit.grown(head, 0.007, 0.006)
			_cap(kit, CROP, color)
			_spikes(kit, color, 28, 0.062, 0.018, Vector3(0.0, 0.75, -0.15))
		"curls":
			kit.shell = HeadKit.grown(head, 0.006, 0.004)
			_cap(kit, CROP, color)
			for i in 44:
				var angle := fmod(i * 271.76, 360.0)
				var high := lerpf(0.010, 0.130, sqrt(fmod(i * 0.57, 1.0)))
				if angle < 78.0 or angle > 282.0:
					high = maxf(high, 0.088)
				kit.blob(kit.on(angle, high, 0.004), Vector3.ONE * (0.015 + 0.004 * (i % 3)), color.lightened(0.045 * (i % 3)), HeadKit.MATTE, Basis(Vector3.UP, i), 6, 3)
		"mop":
			kit.shell = HeadKit.grown(head, 0.013, 0.010)
			_cap(kit, [Vector3(-0.070, 126, 234), Vector3(-0.030, 106, 254), Vector3(0.000, 84, 276), Vector3(0.030, 66, 294), Vector3(0.046, 50, 310), Vector3(0.0465, 0, 360)], color, 0.018)
			for i in 9:
				var angle := (i - 4) * 17.0
				kit.strand([kit.above(sin(deg_to_rad(angle)) * 0.040, -0.030, 0.0), kit.on(angle, 0.092, 0.003), kit.on(angle + 5.0, 0.040 - absf(angle) * 0.0002, 0.001)], [0.010, 0.0155, 0.007], 0.40, color.lightened(0.06 * (i % 2)))
		"flat":
			var block: Array[Vector4] = HeadKit.grown(head, 0.006).filter(func(ring: Vector4) -> bool: return ring.x < 0.080)
			block.append_array([Vector4(0.105, 0.090, 0.098, 0.106), Vector4(0.140, 0.086, 0.094, 0.096), Vector4(0.147, 0.076, 0.084, 0.086)])
			kit.shell = block
			_cap(kit, CROP, color)
		"tied":
			kit.shell = HeadKit.grown(head, 0.006, 0.005)
			_cap(kit, CROP, color)
			_combed(kit, color, 0.010)
			kit.blob(Vector3(0, 0.022, 0.138), Vector3(0.030, 0.028, 0.026), color.lightened(0.05))
		"knot":
			kit.shell = HeadKit.grown(head, 0.005, 0.004)
			_cap(kit, CROP, color)
			_combed(kit, color)
			kit.tube(Vector3(0, 0.128, 0.040), Vector3(0, 0.148, 0.050), 0.013, 8, Color("bd2a30"))
			kit.blob(Vector3(0, 0.165, 0.056), Vector3(0.026, 0.022, 0.028), color.lightened(0.07))
		"dreads":
			kit.shell = HeadKit.grown(head, 0.007, 0.006)
			_cap(kit, CROP, color)
			for i in 26:
				var angle := 74.0 + fmod(i * 82.0, 212.0)
				var top := 0.115 - 0.040 * (i % 3)
				var from := kit.on(angle, top, 0.000)
				var out := Vector3(sin(deg_to_rad(angle)), 0, -cos(deg_to_rad(angle)))
				kit.strand([from, kit.on(angle, top - 0.045, 0.012), Vector3(out.x * 0.112, -0.050, out.z * 0.112 + 0.022), Vector3(out.x * 0.105, -0.125 - 0.012 * (i % 4), out.z * 0.100 + 0.030)], [0.0085, 0.0095, 0.0095, 0.006], 1.0, color.lightened(0.05 * (i % 3)), HeadKit.MATTE, 5)
		"long":
			kit.shell = HeadKit.grown(head, 0.008, 0.006)
			_cap(kit, LONG, color)
			_parted(kit, color, 0.004, -0.010)
			_falls(kit, kind, color)
		"tail":
			kit.shell = HeadKit.grown(head, 0.007, 0.006)
			_cap(kit, LONG, color)
			_combed(kit, color, 0.040)
			kit.tube(Vector3(0, 0.058, 0.112), Vector3(0, 0.066, 0.142), 0.016, 8, Color("87d6d2"))
			for x: float in [-0.012, 0.012, 0.0]:
				kit.strand([Vector3(x * 0.4, 0.064, 0.130), Vector3(x, 0.062, 0.178), Vector3(x * 1.4, 0.000, 0.196), Vector3(x * 1.8, -0.080, 0.178), Vector3(x * 2.2, -0.165 - x * 2.0, 0.168)], [0.013, 0.024, 0.026, 0.020, 0.0], 0.7, color.lightened(0.05 if x == 0.0 else 0.0))
		"braid_right", "braid_left":
			kit.shell = HeadKit.grown(head, 0.007, 0.006)
			_cap(kit, LONG, color)
			_parted(kit, color, 0.030 if kind == "braid_left" else -0.030, 0.000)
			shoulder_braid(kit, 1.0 if kind == "braid_right" else -1.0, color)
		"doll":
			kit.shell = HeadKit.grown(head, 0.011, 0.006)
			_cap(kit, FRINGE, color, 0.016)
			for i in 9:
				var angle := (i - 4) * 14.0
				kit.strand([kit.above(sin(deg_to_rad(angle)) * 0.030, -0.030, 0.0), kit.on(angle, 0.090, 0.003), kit.on(angle, 0.032, 0.001)], [0.009, 0.0125, 0.0125], 0.32, color.lightened(0.07 * (i % 2)), HeadKit.SATIN)
			_falls(kit, kind, color)
		"waves_left", "sea_left", "silver_side":
			kit.shell = HeadKit.grown(head, 0.011, 0.012)
			_cap(kit, LONG, color, 0.018)
			_parted(kit, color, 0.034, 0.000)
			for i in 3:
				var z := -0.070 + i * 0.034
				kit.strand([kit.above(0.036, z, -0.002), kit.above(-0.010, z - 0.010, 0.014), kit.on(-52.0 - i * 16.0, 0.086, 0.012), kit.on(-74.0 - i * 14.0, 0.020, 0.008)], [0.010, 0.024, 0.026, 0.014], 0.45, color.lightened(0.10 - 0.05 * i))
			_falls(kit, kind, color)
		"lavender", "wind", "sea_waves", "black_waves", "red_curls":
			kit.shell = HeadKit.grown(head, 0.011, 0.010)
			_cap(kit, LONG, color, 0.018)
			_parted(kit, color, -0.026 if kind == "sea_waves" else 0.0, -0.005)
			_falls(kit, kind, color)
		"thin_braids":
			kit.shell = HeadKit.grown(head, 0.006, 0.005)
			_cap(kit, LONG, color)
			_combed(kit, color, 0.020)
			for i in 17:
				var angle := 82.0 + i * 12.25
				var out := Vector3(sin(deg_to_rad(angle)), 0, -cos(deg_to_rad(angle)))
				var till := Vector3(out.x * 0.112, -0.340 if absf(out.x) < 0.8 else -0.300, 0.115 + absf(out.z) * 0.038)
				kit.strand([kit.on(angle, 0.050, 0.002), kit.on(angle, -0.020, 0.008), Vector3(out.x * 0.108, -0.130, maxf(0.0, out.z) * 0.070 + 0.060), till], [0.0085, 0.0095, 0.0095, 0.006], 0.9, color.lightened(0.09 * (i % 2)), HeadKit.MATTE, 5)
		"high_tail":
			kit.shell = HeadKit.grown(head, 0.009, 0.008)
			_cap(kit, LONG, color)
			_parted(kit, color, 0.0, -0.030)
			for side: float in [-1.0, 1.0]:
				kit.strand([kit.on(side * 58.0, 0.060, 0.004), kit.on(side * 74.0, 0.000, 0.008), Vector3(side * 0.092, -0.080, -0.050), Vector3(side * 0.086, -0.165, -0.070)], [0.012, 0.013, 0.010, 0.0], 0.5, color.lightened(0.08))
			kit.tube(Vector3(0.012, 0.128, 0.062), Vector3(0.018, 0.158, 0.082), 0.020, 8, Color("27272f"))
			for i in 4:
				var x := (i - 1.5) * 0.020
				kit.strand([Vector3(0.018, 0.150, 0.080), Vector3(0.030 + x, 0.215, 0.110), Vector3(0.055 + x * 1.3, 0.170, 0.175), Vector3(0.075 + x * 1.5, 0.030, 0.195), Vector3(0.080 + x * 1.8, -0.110, 0.170), Vector3(0.090 + x * 1.6, -0.250 - i * 0.015, 0.165)], [0.014, 0.028, 0.034, 0.030, 0.022, 0.0], 0.55, color.lightened(0.10 * (i % 2)))
		"two_tails":
			kit.shell = HeadKit.grown(head, 0.010, 0.008)
			_cap(kit, FRINGE, color, 0.016)
			for i in 9:
				var angle := (i - 4) * 15.0
				kit.strand([kit.above(sin(deg_to_rad(angle)) * 0.030, -0.024, 0.0), kit.on(angle, 0.092, 0.005), kit.on(angle * 1.05, 0.036 - (0.006 if i % 2 == 0 else 0.0), 0.002)], [0.009, 0.0145, 0.006], 0.42, color.lightened(0.10 * (i % 2)))
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var z := (i - 1.5) * 0.022
					var x := 0.024 * (i % 2)
					kit.strand([Vector3(side * 0.070, 0.118, 0.030), Vector3(side * (0.110 + x), 0.164, 0.034 + z * 0.6), Vector3(side * (0.146 + x), 0.112, 0.036 + z), Vector3(side * (0.148 + x), -0.010, 0.040 + z * 1.3), Vector3(side * (0.142 + x * 1.2), -0.120, 0.034 + z * 1.4), Vector3(side * (0.164 + x * 0.4), -0.205 - i * 0.008, 0.030 + z * 1.2)], [0.016, 0.030, 0.037, 0.036, 0.030, 0.0], 0.90, color.lightened(0.10 * (i % 2)), HeadKit.MATTE, 6, 0.14, Vector3(side, 0, 0))
				var at := Vector3(side * 0.082, 0.138, -0.014)
				for way: float in [-1.0, 1.0]:
					kit.strand([at, at + Vector3(way * 0.030, 0.020 + way * side * 0.022, -0.006), at + Vector3(way * 0.052, 0.018 + way * side * 0.034, -0.002)], [0.008, 0.030, 0.027], 0.42, Color("fdfdff"), HeadKit.MATTE, 6, 0.12, Vector3(0, 0, -1), 2)
				kit.blob(at + Vector3(0, 0, -0.008), Vector3(0.013, 0.013, 0.011), Color("e4e6f0"), HeadKit.MATTE, Basis.IDENTITY, 7, 3)
		"ice_braid", "half_braid":
			kit.shell = HeadKit.grown(head, 0.012, 0.012)
			_cap(kit, LONG, color, 0.018)
			if kind == "ice_braid":
				_combed(kit, color, 0.000)
				kit.blob(Vector3(0.0, -0.040, 0.105), Vector3(0.070, 0.060, 0.040), color, HeadKit.MATTE, Basis.IDENTITY, 8, 4)
			_parted(kit, color, 0.0, 0.010)
			_falls(kit, kind, color)
			shoulder_braid(kit, -1.0, color, 0.037 if kind == "ice_braid" else 0.030, Vector3(0.075, -0.060, 0.050))


static func _falls(kit: HeadKit, kind: String, color: Color) -> void:
	var list: Array = FALLS.get(kind, [])
	if list.is_empty():
		return
	# What is behind the locks, so that no neck shows between them.
	kit.strand([Vector3(0, 0.010, 0.080), Vector3(0, -0.090, 0.086), Vector3(0, -0.150, 0.100), Vector3(0, -0.205, 0.112)], [0.060, 0.070, 0.066, 0.040], 0.18, color.darkened(0.18), HeadKit.MATTE, 6, 0.10, Vector3(0, 0, 1))
	for i in list.size():
		var fall: Array = list[i]
		var till: Vector3 = fall[2]
		_tress(kit, float(fall[0]), float(fall[1]), till, float(fall[3]), float(fall[4]), color.lightened(0.07) if i % 2 == 0 else color)
