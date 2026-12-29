class_name RacerHats
## Hats, goggles and bands of the racers, and the closed helmets they race in. See HeadKit for
## what angles and heights are, and RacerLooks for who wears what.

const FELT := HeadKit.MATTE


## Puts on what "hat" names. The kit's shell is the hair at that moment, `head` the bones.
static func wear(kit: HeadKit, who: Dictionary, head: Array[Vector4]) -> void:
	var whole := kit.to
	match str(who.get("hat", "")):
		"cowboy":
			kit.to = whole * Transform3D(Basis(Vector3.RIGHT, 0.03), Vector3(0, 0.007, 0))
			_cowboy(kit, Color("4a382f"), Color("2f1c1b"), Color("e9e2c7"))
		"flat cap":
			kit.to = whole * Transform3D(Basis(Vector3.RIGHT, 0.09), Vector3(0, 0.001, 0))
			_flat_cap(kit, Color("55694e"), Color("41513f"))
		"night goggles":
			_goggles(kit, Color("262a38"), Color("3c4656"), Color("edf5a1"))
		"headband":
			var leather := Color("ad4d36")
			kit.shell = HeadKit.grown(head, 0.0030)
			kit.patch([Vector3(0.044, -180, 180), Vector3(0.080, -180, 180)], 0.0075, leather, HeadKit.SATIN, 0.009)
			for high: float in [0.047, 0.075]:
				kit.patch([Vector3(high, -180, 180), Vector3(high + 0.0022, -180, 180)], 0.0084, leather.darkened(0.42))
		"lens":
			kit.shell = head
			_lens(kit, who.jewel, Color("3f9c92"))
		"":
			pass
		_:
			RacerMore.wear(kit, who, head)
	kit.to = whole


## A ring of points around the head: half as wide, how far to the front and to the back.
static func _oval(high: float, wide: float, front: float, back: float, angle: float) -> Vector3:
	var a := deg_to_rad(angle)
	return Vector3(sin(a) * wide, high, (back - front) * 0.5 - cos(a) * (back + front) * 0.5)


static func _cowboy(kit: HeadKit, felt: Color, dark: Color, band: Color) -> void:
	var sides := 28
	var inner := Vector4(0.050, 0.1010, 0.1120, 0.1220)
	var outer := Vector4(0.050, 0.2000, 0.1900, 0.1850)
	var steps := 4
	var top: Array[PackedVector3Array] = []
	for k in steps + 1:
		var r := float(k) / steps
		var line := PackedVector3Array()
		for i in sides:
			var a := 360.0 * i / sides
			var ring := inner.lerp(outer, r)
			var at := _oval(ring.x, ring.y, ring.z, ring.w, a)
			var side := pow(absf(sin(deg_to_rad(a))), 2.2)
			at.y += 0.066 * side * pow(r, 1.7) - 0.012 * (1.0 - side) * r
			at.x *= 1.0 - 0.10 * side * pow(r, 3.0)
			line.append(at)
		top.append(line)
	for k in steps:
		for i in sides:
			var j := (i + 1) % sides
			var four: PackedVector3Array = [top[k][i], top[k][j], top[k + 1][j], top[k + 1][i]]
			kit.face(four, Vector3.UP, felt if k % 2 else felt.lightened(0.02), FELT)
			for c in 4:
				four[c] += Vector3(0, -0.005, 0)
			kit.face(four, Vector3.DOWN, dark, FELT)
			if k == steps - 1:
				var out := top[k + 1][i] - top[k][i]
				kit.face([top[k + 1][i], top[k + 1][j], top[k + 1][j] + Vector3(0, -0.005, 0), top[k + 1][i] + Vector3(0, -0.005, 0)], out, felt.lightened(0.10), FELT)
	var crown: Array[Vector4] = [Vector4(0.046, 0.1020, 0.1130, 0.1230), Vector4(0.080, 0.1015, 0.1120, 0.1220), Vector4(0.120, 0.0960, 0.1050, 0.1140), Vector4(0.152, 0.0880, 0.0960, 0.1050), Vector4(0.170, 0.0770, 0.0850, 0.0930), Vector4(0.176, 0.0640, 0.0740, 0.0800)]
	var rows: Array[PackedVector3Array] = []
	for ring in crown:
		var line := PackedVector3Array()
		for i in sides:
			var a := 360.0 * i / sides
			var at := _oval(ring.x, ring.y, ring.z, ring.w, a)
			# Pinched in front, where a hand takes it off.
			var ahead := absf(wrapf(a, -180.0, 180.0))
			var pinch := exp(-pow((ahead - 34.0) / 17.0, 2.0)) * smoothstep(0.085, 0.165, ring.x)
			at -= Vector3(at.x, 0, at.z).normalized() * 0.017 * pinch
			at.y -= 0.010 * (1.0 - absf(cos(deg_to_rad(a)))) * smoothstep(0.15, 0.176, ring.x) * -0.6
			line.append(at)
		rows.append(line)
	# The crease along the top.
	for one: Array in [[0.46, 0.160], [0.14, 0.150]]:
		var line := PackedVector3Array()
		for i in sides:
			var at := rows[crown.size() - 1][i]
			line.append(Vector3(at.x * float(one[0]), float(one[1]), 0.004 + (at.z - 0.004) * lerpf(float(one[0]), 1.0, 0.55)))
		rows.append(line)
	for k in rows.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var four: PackedVector3Array = [rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]]
			var out := four[0] + four[2] - Vector3(0, 0.12, 0) if k < crown.size() - 1 else Vector3.UP
			kit.face(four, out, felt if k < crown.size() - 1 else dark.lerp(felt, 0.45), FELT)
	kit.face(rows[-1], Vector3.UP, dark.lerp(felt, 0.35), FELT)
	kit.shell = [Vector4(0.046, 0.1020, 0.1130, 0.1230), Vector4(0.080, 0.1015, 0.1120, 0.1220)]
	kit.patch([Vector3(0.053, -180, 180), Vector3(0.0785, -180, 180)], 0.0035, band, HeadKit.SATIN, 0.004)
	kit.box(kit.on(88, 0.066, 0.005), Vector3(0.006, 0.027, 0.022), band.darkened(0.22), HeadKit.SATIN)


static func _flat_cap(kit: HeadKit, cloth: Color, dark: Color) -> void:
	kit.shell = [Vector4(0.040, 0.1030, 0.1060, 0.1240), Vector4(0.056, 0.1100, 0.1200, 0.1310), Vector4(0.078, 0.1130, 0.1300, 0.1310), Vector4(0.100, 0.1060, 0.1280, 0.1200), Vector4(0.120, 0.0860, 0.1080, 0.0960), Vector4(0.132, 0.0540, 0.0740, 0.0600), Vector4(0.136, 0.0200, 0.0300, 0.0220)]
	kit.wrap(20, cloth, HeadKit.MATTE, func(a: float, h: float) -> Color:
		return dark if h < 0.050 or absf(a) > 100.0 and h < 0.085 else cloth.darkened(0.05) if int(absf(a) / 36.0) % 2 else cloth)
	kit.blob(Vector3(0, 0.1365, 0.004), Vector3(0.009, 0.005, 0.009), dark, HeadKit.MATTE, Basis.IDENTITY, 8, 3)
	# The peak, close under the cloth.
	var parts := 12
	var tops: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for i in parts + 1:
		var t := float(i) / parts * 2.0 - 1.0
		var a := t * 62.0
		var reach := 0.052 * sqrt(maxf(1.0 - t * t, 0.0))
		var from := kit.on(a, 0.050, -0.006)
		var out := Vector3(sin(deg_to_rad(a)) * 0.55, 0, -cos(deg_to_rad(a))).normalized()
		tops[0].append(from)
		tops[1].append(from + out * (reach * 0.55 + 0.004) + Vector3(0, -0.004, 0))
		tops[2].append(from + out * (reach + 0.006) + Vector3(0, -0.013, 0))
	for k in 2:
		for i in parts:
			var four: PackedVector3Array = [tops[k][i], tops[k][i + 1], tops[k + 1][i + 1], tops[k + 1][i]]
			kit.face(four, Vector3.UP, cloth.lightened(0.04), FELT)
			for c in 4:
				four[c] += Vector3(0, -0.006, 0)
			kit.face(four, Vector3.DOWN, dark.darkened(0.2), FELT)
			if k == 1:
				kit.face([tops[2][i], tops[2][i + 1], tops[2][i + 1] + Vector3(0, -0.006, 0), tops[2][i] + Vector3(0, -0.006, 0)], Vector3(0, 0, -1), dark, FELT)


## shoggoth_01's, pushed up: one large lens and three small ones.
static func _goggles(kit: HeadKit, frame: Color, metal: Color, glass: Color) -> void:
	kit.to = kit.to * Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, 0.004, 0))
	kit.patch([Vector3(0.036, -40, 44), Vector3(0.044, -52, 56), Vector3(0.082, -52, 56), Vector3(0.090, -44, 48)], 0.0180, frame, HeadKit.SATIN, 0.022)
	kit.patch([Vector3(0.050, -47, 51), Vector3(0.077, -47, 51)], 0.0205, metal.darkened(0.25), HeadKit.SATIN)
	kit.patch([Vector3(0.0355, -9, 9), Vector3(0.0460, -5, 5)], 0.0186, frame.lightened(0.10), HeadKit.SATIN)
	for one: Array in [[24.0, 0.064, 0.0245], [-13.0, 0.083, 0.0145], [-14.5, 0.053, 0.0130], [-35.0, 0.064, 0.0130]]:
		var radius := float(one[2])
		kit.knob(one[0], one[1], radius, 0.0300, 0.014, metal, HeadKit.SATIN, 14)
		kit.knob(one[0], one[1], radius * 0.78, 0.0325, 0.004, frame.darkened(0.3), HeadKit.SATIN, 14)
		kit.knob(one[0], one[1], radius * 0.62, 0.0330, 0.0, glass, HeadKit.glow(0.9), 12)
		kit.plate(HeadKit.round_shape(radius * 0.18, radius * 0.18, 6), kit.spot(one[0], one[1], 0.0336).translated_local(Vector3(radius * 0.22, radius * 0.24, 0)), Color.WHITE, HeadKit.glow(1.0))
	for side: float in [-1.0, 1.0]:
		# The strap goes down to the back of the head.
		kit.strand([kit.on(side * 52, 0.062, 0.014), kit.on(side * 74, 0.056, 0.013), kit.on(side * 106, 0.042, 0.011 if side > 0.0 else 0.019), kit.on(side * 144, 0.026, 0.014), kit.on(180, 0.020, 0.015)], [0.0150, 0.0125, 0.0115, 0.0115, 0.0115], 0.24, frame, HeadKit.SATIN, 6, 0.0)
		kit.box(kit.on(side * 62, 0.059, 0.017), Vector3(0.012, 0.030, 0.012), metal, HeadKit.SATIN, Basis(Vector3.UP, -side * deg_to_rad(62.0)), 0.002)


## gungnir_01's, over his left eye on a wire of brass.
static func _lens(kit: HeadKit, brass: Color, glass: Color) -> void:
	var at := kit.spot(-22.0, 0.001, 0.0)
	var from := at.origin
	var out := at.basis.z
	kit.tube(from, from + out * 0.022, 0.0230, 14, brass, HeadKit.SATIN)
	kit.tube(from + out * 0.018, from + out * 0.025, 0.0250, 14, brass.darkened(0.18), HeadKit.SATIN)
	kit.plate(HeadKit.round_shape(0.0195, 0.0195, 14), at.translated_local(Vector3(0, 0, 0.0256)), glass, HeadKit.glow(0.25))
	kit.plate(HeadKit.round_shape(0.0060, 0.0060, 8), at.translated_local(Vector3(0.006, 0.007, 0.0262)), Color("a8f0dc"), HeadKit.glow(0.5))
	for turn: float in [0.0, PI * 0.5]:
		kit.plate([Vector2(-0.0185, -0.0006), Vector2(0.0185, -0.0006), Vector2(0.0185, 0.0006), Vector2(-0.0185, 0.0006)], at.translated_local(Vector3(0, 0, 0.0260)), Color("1d4a48"), HeadKit.MATTE, 0.0, rad_to_deg(turn))
	# Around the side of the head to the ear, and the wire below.
	kit.strand([from + out * 0.012 + Vector3(-0.022, 0, 0.004), kit.on(-52, 0.003, 0.010), kit.on(-74, 0.006, 0.007), kit.on(-94, 0.018, 0.008)], [0.0050, 0.0050, 0.0045, 0.0040], 0.6, brass, HeadKit.SATIN, 6, 0.0)
	kit.strand([from + out * 0.016 + Vector3(-0.018, -0.014, 0), kit.on(-44, -0.032, 0.012), kit.on(-50, -0.052, 0.011), kit.on(-66, -0.046, 0.008), kit.on(-84, -0.022, 0.008)], [0.0022, 0.0022, 0.0022, 0.0022], 1.0, brass, HeadKit.SATIN, 5, 0.0)


# --- Helmets ---

## The helmet somebody races in, with their own pattern on it. With `loose` it comes without what
## hangs out of it.
static func helmet(racer: String, who: Dictionary, loose: bool) -> Mesh:
	var kit := HeadKit.new()
	var paint: Array = RacerLooks.HELMETS[racer]
	var main := Color(str(paint[0]))
	var second := Color(str(paint[1]))
	var trim: Color = who.trim
	PilotCovers._racing(kit, main, Color(str(paint[2])), main.darkened(0.55), Color(str(paint[3])))
	kit.patch([Vector3(-0.114, -64, 64), Vector3(-0.108, -66, 66)], 0.0028, trim, HeadKit.SATIN)
	var skin := HeadKit.SATIN
	match str(paint[4]):
		"claws":
			_band(kit, 0.040, second, trim)
			for i in 3:
				PilotCovers._both(kit, [Vector3(-0.070 + i * 0.004, 100 + i * 14, 105 + i * 14), Vector3(0.030, 112 + i * 14, 119 + i * 14), Vector3(0.072, 122 + i * 14, 124 + i * 14)], 0.0030, trim, skin)
		"streaks":
			for side: float in [-1.0, 1.0]:
				kit.stripe(0.015, 0.068, -0.090, 0.0052, second, skin, side * 0.044)
				PilotCovers._both(kit, [Vector3(-0.080, 118, 132), Vector3(0.010, 100, 116), Vector3(0.030, 98, 112)], 0.0030, second, skin)
			kit.stripe(0.004, 0.068, -0.090, 0.0052, trim, skin)
		"crest":
			_band(kit, 0.030, second, main.darkened(0.4))
			kit.stripe(0.011, 0.072, -0.060, 0.0130, second.lightened(0.1), PilotCovers.GILT)
			for side: float in [-1.0, 1.0]:
				kit.stripe(0.002, 0.072, -0.060, 0.0092, Color("9a621e"), skin, side * 0.013)
			for i in 9:
				kit.knob((i - 4) * 18.0, 0.0705, 0.0050, 0.0080, 0.006, second, PilotCovers.GILT, 7)
			kit.patch([Vector3(-0.100, -40, 40), Vector3(-0.074, -34, 34)], 0.0040, second, PilotCovers.GILT, 0.003)
		"flames":
			_tongues(kit, Color("fc6607"), 0.0030, 1.0)
			_tongues(kit, second, 0.0042, 0.62)
		"moons":
			kit.stripe(0.030, 0.068, -0.100, 0.0052, second, skin, -0.036)
			kit.stripe(0.003, 0.068, -0.100, 0.0056, trim, skin, 0.004)
			for one: Vector3 in [Vector3(96, 0.072, 0.017), Vector3(128, 0.040, 0.013), Vector3(120, -0.016, 0.009), Vector3(150, 0.076, 0.009)]:
				kit.knob(one.x, one.y, one.z, 0.0120 if one.x < 97.0 else 0.0030, 0.0, trim, skin, 12)
				kit.plate(HeadKit.round_shape(one.z * 0.86, one.z * 0.86, 12), kit.spot(one.x, one.y, 0.0126 if one.x < 97.0 else 0.0036).translated_local(Vector3(one.z * 0.36, one.z * 0.16, 0)), main)
		"horsetail":
			_band(kit, 0.034, second, trim)
			for side: float in [-1.0, 1.0]:
				kit.stripe(0.004, 0.068, -0.100, 0.0052, trim, skin, side * 0.056)
			kit.tube(kit.on(180, 0.070, -0.010), kit.on(180, 0.076, 0.022), 0.022, 10, second, skin)
			if not loose:
				for i in 5:
					var x := (i - 2) * 0.012
					kit.strand([Vector3(x * 0.4, 0.074, 0.140), Vector3(x, 0.066, 0.196), Vector3(x * 1.5, -0.020, 0.214), Vector3(x * 1.6, -0.120, 0.196), Vector3(x * 1.4 - 0.020, -0.215 - 0.012 * (i % 3), 0.186)], [0.013, 0.021, 0.023, 0.017, 0.0], 0.8, who.light if i % 2 else who.hair, HeadKit.MATTE, 6, 0.14, Vector3.ZERO, 2)
		"horns":
			_band(kit, 0.036, second, main.darkened(0.4))
			var horn: PackedVector2Array = [Vector2(-0.034, -0.022), Vector2(-0.012, -0.030), Vector2(0.014, -0.022), Vector2(0.032, 0.002), Vector2(0.036, 0.034), Vector2(0.020, 0.012), Vector2(0.000, 0.000), Vector2(-0.024, -0.002)]
			for side: float in [-1.0, 1.0]:
				PilotCovers._laid(kit, horn if side < 0.0 else HeadKit.mirrored(horn), side * 124, 0.030, 0.0030, second, skin)
		"pinstripe":
			_band(kit, 0.040, second, trim)
			kit.stripe(0.003, 0.068, -0.100, 0.0085, trim, skin)
			PilotCovers._both(kit, [Vector3(-0.034, 100, 180), Vector3(-0.028, 100, 180)], 0.0030, trim, skin)
			PilotCovers._both(kit, [Vector3(-0.060, 100, 180), Vector3(-0.036, 100, 180)], 0.0026, second, skin)
		"goggles":
			kit.patch([Vector3(-0.124, -180, -96), Vector3(0.030, -180, -96), Vector3(0.072, -180, -4), Vector3(0.149, -180, -4)], 0.0050, second, skin)
			kit.stripe(0.004, 0.068, -0.124, 0.0062, trim, skin)
			for one: Array in [[20.0, 0.092, 0.0200], [-8.0, 0.104, 0.0120], [-20.0, 0.082, 0.0105], [-34.0, 0.100, 0.0105]]:
				kit.knob(one[0], one[1], one[2], 0.0150, 0.018, Color("3c4656"), skin, 12)
				kit.knob(one[0], one[1], float(one[2]) * 0.68, 0.0156, 0.0, Color("edf5a1"), HeadKit.glow(0.9), 12)
		"braid":
			_band(kit, 0.038, second, trim)
			PilotCovers._both(kit, [Vector3(-0.124, 112, 180), Vector3(-0.060, 104, 180), Vector3(-0.050, 104, 180)], 0.0030, second, skin)
			PilotCovers._both(kit, [Vector3(-0.050, 104, 180), Vector3(-0.044, 104, 180)], 0.0030, trim, skin)
			if not loose:
				PilotHeads.shoulder_braid(kit, -1.0, who.light, 0.031, Vector3(0.046, -0.118, 0.066))
		"beard":
			_band(kit, 0.042, second, main.darkened(0.4))
			for i in 5:
				for side: float in [-1.0, 1.0]:
					kit.box(kit.above(side * 0.034, -0.064 + i * 0.034, 0.003), Vector3(0.007, 0.006, 0.007), Color("aeb9c2"), HeadKit.METAL)
			PilotCovers._both(kit, [Vector3(-0.030, 98, 180), Vector3(0.004, 98, 180)], 0.0050, Color("ad4d36"), skin, 0.004)
			if not loose:
				kit.strand([Vector3(0, -0.126, -0.092), Vector3(0, -0.160, -0.126), Vector3(0, -0.200, -0.148)], [0.052, 0.054, 0.026], 0.45, who.light, HeadKit.MATTE, 8, 0.12, Vector3(0, 0, -1), 2)
				for side: float in [-1.0, 1.0]:
					kit.strand([Vector3(side * 0.050, -0.126, -0.080), Vector3(side * 0.066, -0.150, -0.112)], [0.018, 0.020], 0.8, who.hair, HeadKit.MATTE, 7, 0.14, Vector3(0, 0, -1), 2)
				RacerHeads.beard_braids(kit, who)
		"crosshair":
			_band(kit, 0.036, second, trim)
			for side: float in [-1.0, 1.0]:
				var at := kit.spot(side * 126, 0.022, 0.0030)
				kit.plate(HeadKit.round_shape(0.030, 0.030, 16), at, trim, skin)
				kit.plate(HeadKit.round_shape(0.026, 0.026, 16), at.translated_local(Vector3(0, 0, 0.0005)), second, skin)
				kit.plate(HeadKit.round_shape(0.007, 0.007, 10), at.translated_local(Vector3(0, 0, 0.0011)), trim, skin)
				for turn in 4:
					kit.plate([Vector2(0.012, -0.0014), Vector2(0.036, -0.0014), Vector2(0.036, 0.0014), Vector2(0.012, 0.0014)], at.translated_local(Vector3(0, 0, 0.0011)), trim, skin, 0.0, turn * 90.0)
		_:
			RacerMore.painted(kit, str(paint[4]), main, second, trim)
			if not loose:
				RacerMore.hangs(kit, who)
	return kit.mesh()


## A broad band over the top with a line along each side.
static func _band(kit: HeadKit, half: float, color: Color, line: Color) -> void:
	kit.stripe(half, 0.068, -0.110, 0.0050, color, HeadKit.SATIN)
	for side: float in [-1.0, 1.0]:
		kit.stripe(0.0032, 0.068, -0.110, 0.0062, line, HeadKit.SATIN, side * half)


## Fire that starts over the glass and goes back over the shell.
static func _tongues(kit: HeadKit, color: Color, lift: float, much: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var h: float = [-0.092, -0.046, 0.004, 0.052, 0.088][i]
			var from: float = [72.0, 94.0, 98.0, 98.0, 54.0][i]
			var long: float = [44.0, 58.0, 66.0, 56.0, 78.0][i] * much
			var half: float = [0.016, 0.021, 0.024, 0.021, 0.018][i] * lerpf(0.55, 1.0, much)
			var parts := 6
			for k in parts:
				var t := float(k) / parts
				var u := float(k + 1) / parts
				var a := from + long * t
				var b := from + long * u
				# A tongue that waves and comes to a point.
				var c := h + 0.010 * sin(t * 5.0) + 0.016 * t
				var d := h + 0.010 * sin(u * 5.0) + 0.016 * u
				var p := half * (1.0 - t)
				var q := half * (1.0 - u)
				kit.face([kit.on(side * a, c - p, lift), kit.on(side * b, d - q, lift), kit.on(side * b, d + q, lift), kit.on(side * a, c + p, lift)], kit.out_of(side * a, c), color, HeadKit.SATIN)
	kit.patch([Vector3(0.068, -60, 60), Vector3(0.082, -58, 58)], lift, color, HeadKit.SATIN)
	for i in 5:
		var a := (i - 2) * 24.0
		var top := (0.030 + 0.014 * (i % 2)) * much
		kit.patch([Vector3(0.080, a - 12.0, a + 12.0), Vector3(0.080 + top, a - 1.0, a + 1.0)], lift, color, HeadKit.SATIN)
