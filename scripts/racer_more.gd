class_name RacerMore
## What only some of the first 32 racers have: their hair, beards, hats, glasses, a mask, and what
## hangs around their necks. RacerHeads, RacerHats and RacerBody ask here for whatever they don't
## know themselves. Their right side, on the left in their pictures, is +x.

const GOLD := Color("f0bc48")
const BLACK := Color("16161d")


# --- Hair ---

static func hair(kit: HeadKit, head: Array[Vector4], who: Dictionary) -> bool:
	var color: Color = who.hair
	var light: Color = who.get("light", color.lightened(0.08))
	var dark: Color = who.get("dark", color.darkened(0.2))
	var skin: Color = who.skin
	match str(who.hairdo):
		"streaked tail":
			kit.shell = HeadKit.grown(head, 0.007, 0.007)
			PilotHeads._cap(kit, RacerHeads.BEHIND_EARS, color, 0.014)
			PilotHeads._combed(kit, color, 0.040)
			kit.tube(Vector3(0.0, 0.098, 0.096), Vector3(0.0, 0.118, 0.124), 0.021, 9, light)
			for i in 6:
				var x := (i - 2.5) * 0.013
				kit.strand([Vector3(x * 0.4, 0.112, 0.116), Vector3(x, 0.150, 0.160), Vector3(x * 1.4, 0.110, 0.205), Vector3(x * 1.7, -0.020, 0.212), Vector3(x * 1.8, -0.150, 0.186), Vector3(x * 1.2, -0.270 - 0.02 * (i % 2), 0.172)], [0.014, 0.024, 0.029, 0.027, 0.020, 0.0], 0.7, light if i in [1, 4] else color, HeadKit.MATTE, 6, 0.14, Vector3.ZERO, 2)
			for i in 3:
				kit.strand([kit.above(-0.004 - i * 0.012, -0.052, 0.000), kit.on(-22.0 - i * 9.0, 0.094, 0.016), kit.on(-50.0 - i * 4.0, 0.052, 0.016), kit.on(-60.0 - i * 3.0, -0.010, 0.014), kit.on(-56.0 - i * 3.0, -0.080 - i * 0.008, 0.012)], [0.010, 0.016, 0.016, 0.013, 0.0], 0.45, light if i < 2 else light.darkened(0.12), HeadKit.MATTE, 6, 0.12)
		"quiff":
			RacerHeads._shaved(kit, head, skin.lerp(color, float(who.get("shade", 0.62))))
			_quiff(kit, head, color, light, float(who.get("high", 0.035)), 0.0)
		"side spikes":
			RacerHeads._shaved(kit, head, skin.lerp(color, float(who.get("shade", 0.66))))
			_quiff(kit, head, color, light, 0.018, -0.030)
			for i in 9:
				var a := 26.0 - i * 9.5
				kit.strand([kit.on(a + 6.0, 0.104, 0.004), kit.on(a - 4.0, 0.086, 0.020), kit.on(a - 14.0, 0.050 - 0.010 * (i % 2), 0.026)], [0.015, 0.016, 0.0], 0.5, [color, light, color.lightened(0.05)][i % 3], HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
			for i in 7:
				var a := 100.0 + i * 27.0
				var from := kit.on(a, 0.098, 0.0)
				kit.strand([from, from + kit.out_of(a, 0.1) * 0.026 + Vector3(0, 0.022, 0), from + kit.out_of(a, 0.1) * 0.050 + Vector3(0, 0.030, 0.012)], [0.016, 0.015, 0.0], 0.5, light if i % 3 == 0 else color, HeadKit.MATTE, 5, 0.14, Vector3.UP, 2)
		"grey temples":
			kit.shell = HeadKit.grown(head, 0.008, 0.012)
			PilotHeads._cap(kit, PilotHeads.CROP, color)
			PilotHeads._combed(kit, color)
			PilotCovers._both(kit, [Vector3(-0.036, 97, 142), Vector3(0.006, 88, 146), Vector3(0.050, 70, 146), Vector3(0.062, 72, 130)], 0.0022, light)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					kit.strand([kit.on(side * 70, 0.060 - i * 0.022, 0.002), kit.on(side * 100, 0.056 - i * 0.024, 0.005), kit.on(side * 138, 0.040 - i * 0.026, 0.004)], [0.008, 0.012, 0.007], 0.3, light.lightened(0.10 * (i % 2)), HeadKit.MATTE, 6, 0.14)
		"rainbow":
			var bow: Array[Color] = [Color("f79d9c"), Color("f3de90"), Color("abd697"), Color("88b5c0"), Color("b79be0")]
			kit.shell = HeadKit.grown(head, 0.010, 0.010)
			PilotHeads._cap(kit, PilotHeads.LONG, bow[0], 0.018)
			for side: float in [-1.0, 1.0]:
				for i in 5:
					var z: float = [-0.080, -0.048, -0.012, 0.028, 0.062][i]
					var a: float = [58.0, 78.0, 98.0, 122.0, 146.0][i]
					kit.strand([kit.above(side * 0.004, z, 0.0), kit.above(side * 0.050, z, 0.008), kit.on(side * a, 0.066, 0.008), kit.on(side * (a + 4.0), -0.010, 0.006)], [0.011, 0.021, 0.022, 0.016], 0.36, bow[(i + (2 if side < 0.0 else 0)) % 5], HeadKit.MATTE, 6, 0.10)
			var falls: Array[Array] = []
			for i in 11:
				var a := -100.0 - i * 16.0
				var out := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
				falls.append([wrapf(a, -180.0, 180.0), 0.020, Vector3(out.x * 0.118, -0.300, 0.10 + out.z * 0.055), 0.027, 0.006, bow[i % 5]])
			falls.append([72.0, 0.030, Vector3(0.108, -0.290, -0.118), 0.020, 0.005, bow[0]])
			RacerHeads._falls(kit, falls, bow[4].darkened(0.1))
			# Over one eye and down to the chest.
			for i in 3:
				kit.strand([kit.above(-0.002, -0.070, 0.0), kit.on(-16.0 - i * 12.0, 0.070, 0.016), kit.on(-22.0 - i * 13.0, 0.010, 0.020), kit.on(-34.0 - i * 11.0, -0.070, 0.024), Vector3(-0.070 - i * 0.016, -0.180, -0.132 + i * 0.010), Vector3(-0.076 - i * 0.014, -0.270, -0.140)], [0.012, 0.018, 0.019, 0.018, 0.015, 0.0], 0.40, [bow[1], bow[2], bow[3]][i], HeadKit.MATTE, 6, 0.10)
		"steel":
			kit.shell = HeadKit.grown(head, 0.008, 0.008)
			PilotHeads._cap(kit, PilotHeads.CROP, dark)
			_quiff(kit, head, color, light, 0.022, 0.0)
			for side: float in [-1.0, 1.0]:
				for i in 5:
					kit.strand([kit.on(side * 72, 0.068 - i * 0.017, 0.001), kit.on(side * 100, 0.066 - i * 0.020, 0.010), kit.on(side * (128 + i * 4), 0.050 - i * 0.026, 0.020)], [0.010, 0.014, 0.0], 0.45, [light, color][i % 2], HeadKit.MATTE, 5, 0.14)
		"storm":
			kit.shell = HeadKit.grown(head, 0.012, 0.012)
			PilotHeads._cap(kit, RacerHeads.BEHIND_EARS, color, 0.016)
			RacerHeads._mane(kit, color, color.lightened(0.10), dark)
			var ink := color.lightened(0.05)
			var list: Array[Array] = []
			for i in 9:
				var a := 92.0 + i * 22.0
				var out := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
				list.append([wrapf(a, -180.0, 180.0), 0.030, Vector3(out.x * (0.150 + 0.020 * (i % 2)), -0.170 - 0.030 * (i % 3), out.z * 0.120 + 0.020), 0.030, 0.010, ink if i % 2 else color])
			RacerHeads._falls(kit, list, color)
			for i in 3:
				kit.strand([kit.above(-0.012 - i * 0.012, -0.046, 0.010), kit.on(-26.0 - i * 8.0, 0.090, 0.024), kit.on(-50.0 - i * 5.0, 0.040, 0.026), kit.on(-60.0 - i * 5.0, -0.030, 0.026), Vector3(-0.100 - i * 0.010, -0.110, -0.066), Vector3(-0.124, -0.165 - i * 0.012, -0.050)], [0.011, 0.015, 0.015, 0.013, 0.010, 0.0], 0.5, light if i < 2 else color, HeadKit.MATTE, 5, 0.12, Vector3.ZERO, 2)
			kit.strand([kit.above(0.018, -0.040, 0.012), kit.above(0.000, 0.000, 0.046), kit.above(-0.040, 0.030, 0.066)], [0.014, 0.016, 0.0], 0.5, light, HeadKit.MATTE, 5, 0.12, Vector3.UP, 2)
		"combed braid":
			kit.shell = HeadKit.grown(head, 0.008, 0.012)
			PilotHeads._cap(kit, RacerHeads.BEHIND_EARS, color, 0.014)
			PilotHeads._combed(kit, color, 0.000)
			for side: float in [-1.0, 1.0]:
				kit.strand([kit.on(side * 66, 0.052, 0.000), kit.on(side * 98, 0.036, 0.005), kit.on(side * 134, 0.000, 0.008), kit.on(side * 162, -0.046, 0.010)], [0.011, 0.018, 0.022, 0.018], 0.42, light, HeadKit.MATTE, 6, 0.14)
			kit.blob(Vector3(0.012, -0.062, 0.094), Vector3(0.060, 0.038, 0.030), color, HeadKit.MATTE, Basis.IDENTITY, 8, 4)
			PilotHeads.shoulder_braid(kit, 1.0, light, 0.031, Vector3(0.046, -0.080, 0.094))
			kit.tube(Vector3(0.085, -0.366, -0.158), Vector3(0.084, -0.386, -0.158), 0.0150, 8, who.get("jewel", light), HeadKit.SATIN)
		"bun":
			kit.shell = HeadKit.grown(head, 0.008, 0.011)
			PilotHeads._cap(kit, RacerHeads.BEHIND_EARS, color, 0.014)
			PilotHeads._combed(kit, color, 0.030)
			for side: float in [-1.0, 1.0]:
				kit.strand([kit.on(side * 64, 0.056, 0.000), kit.on(side * 96, 0.050, 0.006), kit.on(side * 136, 0.060, 0.008)], [0.011, 0.018, 0.014], 0.4, color.lightened(0.05), HeadKit.MATTE, 6, 0.14)
			kit.strand([kit.on(-14, 0.090, 0.000), kit.above(-0.024, -0.058, 0.007), kit.above(-0.022, 0.020, 0.008), kit.on(188, 0.092, 0.008)], [0.008, 0.012, 0.012, 0.008], 0.4, light, HeadKit.MATTE, 6, 0.10)
			var at := Vector3(0.0, 0.104, 0.118)
			kit.blob(at, Vector3(0.048, 0.044, 0.042), color, HeadKit.MATTE, Basis(Vector3.RIGHT, 0.5), 9, 5)
			for i in 5:
				var a := i * TAU / 5.0
				kit.strand([at + Vector3(cos(a) * 0.044, sin(a) * 0.040, -0.012), at + Vector3(cos(a + 0.9) * 0.040, sin(a + 0.9) * 0.036, 0.026), at + Vector3(cos(a + 2.0) * 0.014, sin(a + 2.0) * 0.012, 0.044)], [0.010, 0.015, 0.006], 0.5, color.lightened(0.09 * (i % 2)), HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
		"trucker knot":
			RacerHeads._shaved(kit, head, skin.lerp(color, 0.55))
			kit.shell = HeadKit.grown(head, 0.007, 0.010)
			kit.patch([Vector3(0.080, 0, 360), Vector3(0.100, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, color, HeadKit.MATTE, 0.012)
			PilotHeads._combed(kit, color, 0.076)
			kit.blob(Vector3(0, 0.160, 0.052), Vector3(0.034, 0.028, 0.034), light, HeadKit.MATTE, Basis.IDENTITY, 8, 4)
			kit.strand([Vector3(-0.034, 0.142, 0.050), Vector3(0.0, 0.146, 0.016), Vector3(0.034, 0.142, 0.050)], [0.008, 0.012, 0.008], 0.8, color, HeadKit.MATTE, 6)
		"frost braid":
			kit.shell = HeadKit.grown(head, 0.009, 0.008)
			PilotHeads._cap(kit, PilotHeads.LONG, color, 0.016)
			PilotHeads._parted(kit, color, -0.020, 0.010)
			kit.strand([kit.above(0.020, -0.064, 0.002), kit.on(-10, 0.076, 0.012), kit.on(-44, 0.052, 0.012), kit.on(-66, 0.004, 0.010)], [0.012, 0.022, 0.020, 0.008], 0.4, light, HeadKit.MATTE, 6, 0.14)
			kit.braid([kit.on(64, 0.010, 0.012), Vector3(0.096, -0.090, -0.074), Vector3(0.094, -0.190, -0.142), Vector3(0.080, -0.350, -0.170)], 0.030, light, 0.75)
			kit.strand([Vector3(0.080, -0.346, -0.170), Vector3(0.078, -0.380, -0.170), Vector3(0.076, -0.420, -0.166)], [0.010, 0.020, 0.0], 0.8, light)
		"old sides":
			kit.shell = HeadKit.grown(head, 0.007)
			PilotCovers._both(kit, [Vector3(-0.055, 118, 180), Vector3(-0.015, 108, 180), Vector3(0.015, 94, 180), Vector3(0.040, 84, 180), Vector3(0.060, 100, 180)], 0.0, color, HeadKit.MATTE, 0.010)
			for i in 22:
				var side := 1.0 if i % 2 else -1.0
				var a := 88.0 + fmod(i * 23.0, 88.0)
				var h := 0.046 - 0.080 * fmod(i * 0.41, 1.0) * smoothstep(80.0, 120.0, a)
				kit.strand([kit.on(side * a, h + 0.010, 0.000), kit.on(side * (a + 7.0), h, 0.014), kit.on(side * (a + 15.0), h - 0.016, 0.022)], [0.011, 0.014, 0.0], 0.55, light if i % 3 else color, HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
		"farm braids":
			kit.shell = HeadKit.grown(head, 0.009, 0.006)
			PilotHeads._cap(kit, PilotHeads.LONG, color, 0.014)
			for side: float in [-1.0, 1.0]:
				for i in 2:
					kit.strand([kit.on(side * 6, 0.080 - i * 0.004, 0.002), kit.on(side * (38 + i * 8), 0.066, 0.007), kit.on(side * (64 + i * 10), 0.030, 0.008), kit.on(side * (74 + i * 16), -0.022, 0.004)], [0.008, 0.016, 0.016, 0.009], 0.42, light if i == 0 else color, HeadKit.MATTE, 6, 0.14)
			for side: float in [-1.0, 1.0]:
				kit.braid([Vector3(side * 0.082, -0.050, 0.056), Vector3(side * 0.108, -0.130, 0.040), Vector3(side * 0.118, -0.210, -0.030), Vector3(side * 0.110, -0.290, -0.110)], 0.024, light, 0.75)
				kit.strand([Vector3(side * 0.110, -0.288, -0.110), Vector3(side * 0.109, -0.312, -0.116), Vector3(side * 0.108, -0.340, -0.116)], [0.008, 0.017, 0.0], 0.8, color)
		"party curls":
			kit.shell = HeadKit.grown(head, 0.010, 0.010)
			PilotHeads._cap(kit, RacerHeads.BEHIND_EARS, dark)
			_puff(kit, 104, -0.075, 74.0, 0.082, Vector2(0.018, 0.025), 0.010, [color, light, dark.lightened(0.05)])
			for i in 11:
				kit.box(kit.on(fmod(i * 97.0, 230.0) - 115.0, 0.092 + 0.040 * fmod(i * 0.37, 1.0), 0.034), Vector3(0.010, 0.002, 0.007), [Color("88d8f0"), Color("f0e060"), Color("f08040"), Color("f4f4f4")][i % 4], HeadKit.MATTE, Basis(Vector3(1, 0.6, 0.3).normalized(), i * 1.3))
		"big curls":
			kit.shell = HeadKit.grown(head, 0.018, 0.014)
			PilotHeads._cap(kit, PilotHeads.LONG, color, 0.024)
			_puff(kit, 66, -0.090, 74.0, 0.108, Vector2(0.027, 0.035), 0.012, [color, light, color.lightened(0.03)])
			for i in 46:
				var a := 76.0 + fmod(i * 61.0, 208.0)
				var low := fmod(i * 0.37, 1.0)
				var out := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
				kit.blob(Vector3(out.x * (0.128 + 0.020 * low), 0.010 - 0.170 * low, out.z * 0.118 + 0.030), Vector3.ONE * (0.030 + 0.006 * (i % 3)), [color, light, color.lightened(0.03)][i % 3], HeadKit.MATTE, Basis(Vector3.UP, i), 6, 4)
		"white bob":
			kit.shell = HeadKit.grown(head, 0.015, 0.014)
			PilotHeads._cap(kit, PilotHeads.LONG, color, 0.022)
			PilotHeads._parted(kit, color, -0.020, 0.030)
			_puff(kit, 48, -0.070, 72.0, 0.092, Vector2(0.027, 0.034), 0.008, [color, light, color.darkened(0.06)])
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var a := 62.0 + i * 24.0
					kit.strand([kit.on(side * a, 0.040, 0.012), kit.on(side * (a + 4.0), -0.020, 0.030), kit.on(side * a, -0.076, 0.044), kit.on(side * (a - 12.0), -0.082, 0.062)], [0.018, 0.026, 0.021, 0.0], 0.6, [light, color, dark, light][i], HeadKit.MATTE, 6, 0.14)
		"sea curls":
			kit.shell = HeadKit.grown(head, 0.005, 0.004)
			PilotHeads._cap(kit, PilotHeads.CROP, dark)
			_puff(kit, 96, 0.050, 66.0, 0.088, Vector2(0.015, 0.019), 0.005, [color, light, dark])
		"shark fin":
			RacerHeads._shaved(kit, head, skin.lerp(Color("3a3236"), 0.60))
			for row in 2:
				for i in 11:
					var t := i / 10.0
					var turn := lerpf(0.65, 3.0, t)
					var side := (0.5 - row) * 0.022
					var from := kit.above(side, lerpf(-0.080, 0.080, t), -0.006) if i < 9 else kit.on(180.0 - side * 400.0, lerpf(0.076, 0.020, i - 9.0), -0.006)
					var out := Vector3(side * 5.0, sin(turn), -cos(turn)).normalized()
					var long := 0.122 - 0.050 * absf(t - 0.35)
					kit.strand([from, from + out * long * 0.5, from + (out + Vector3(0, 0, 0.45)).normalized() * long], [0.019, 0.018, 0.0], 0.7, [color, light, dark][(i + row) % 3], HeadKit.MATTE, 5, 0.14, Vector3.RIGHT, 2)
		"locks":
			kit.shell = HeadKit.grown(head, 0.008, 0.008)
			PilotHeads._cap(kit, PilotHeads.LONG, dark, 0.014)
			for i in 9:
				var x := (i - 4) * 0.0185
				var way := signf(x)
				kit.strand([kit.on(rad_to_deg(asin(clampf(x / 0.088, -0.9, 0.9))), 0.088 - absf(x) * 0.22, -0.002), kit.above(x * 0.98, -0.050, 0.010), kit.above(x * 0.98, 0.024, 0.012), kit.on(180.0 - way * absf(x) * 860.0, 0.070, 0.008), kit.on(180.0 - way * absf(x) * 620.0, 0.000, 0.008)], [0.011, 0.0125, 0.0130, 0.0130, 0.0120], 0.8, [color, light][i % 2], HeadKit.MATTE, 6, 0.24)
			for i in 17:
				var a := deg_to_rad(80.0 + i * 12.5)
				var out := Vector3(sin(a), 0, -cos(a))
				var bend := Vector3(cos(i * 1.7), 0, sin(i * 2.3)) * 0.012
				kit.strand([kit.on(rad_to_deg(a), 0.056, 0.004), kit.on(rad_to_deg(a), -0.010, 0.014), Vector3(out.x * 0.116, -0.100, out.z * 0.098 + 0.026) + bend, Vector3(out.x * 0.124, -0.200, out.z * 0.070 + 0.070) - bend, Vector3(out.x * 0.126, -0.320 - 0.018 * (i % 3), out.z * 0.052 + 0.104)], [0.0135, 0.0155, 0.0160, 0.0145, 0.0070], 0.9, [color, light, dark][i % 3], HeadKit.MATTE, 6, 0.26)
		"bob":
			kit.shell = HeadKit.grown(head, 0.012, 0.008)
			PilotHeads._cap(kit, PilotHeads.FRINGE, color, 0.018)
			for i in 9:
				var a := (i - 4) * 14.0
				kit.strand([kit.above(sin(deg_to_rad(a)) * 0.030, -0.030, 0.0), kit.on(a, 0.090, 0.003), kit.on(a, 0.034, 0.002)], [0.009, 0.0125, 0.0125], 0.32, light if i in [2, 5] else color, HeadKit.SATIN)
			for i in 15:
				var a := 66.0 + i * 16.3
				var out := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
				kit.strand([kit.above(out.x * 0.030, out.z * 0.020 + 0.010, 0.000), kit.on(a, 0.080, 0.006), kit.on(a, 0.010, 0.009), Vector3(out.x * 0.114, -0.070, out.z * 0.112 + 0.008), Vector3(out.x * 0.108, -0.128, out.z * 0.106 + 0.004)], [0.012, 0.021, 0.024, 0.024, 0.018], 0.40, light if i % 5 == 1 else color, HeadKit.SATIN, 6, 0.12, Vector3.ZERO, 2)
		"champion":
			kit.shell = HeadKit.grown(head, 0.010, 0.009)
			PilotHeads._cap(kit, PilotHeads.LONG, color, 0.018)
			PilotHeads._parted(kit, light, 0.004, -0.010)
			var list: Array[Array] = []
			for i in 11:
				var a := 96.0 + i * 16.8
				var out := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a)))
				list.append([wrapf(a, -180.0, 180.0), 0.030, Vector3(out.x * 0.122, -0.340 - 0.020 * (i % 3), out.z * 0.050 + 0.105), 0.029, 0.004, [color, light, dark][i % 3]])
			RacerHeads._falls(kit, list, dark)
			for side: float in [-1.0, 1.0]:
				kit.strand([kit.above(side * 0.010, -0.066, 0.004), kit.on(side * 60, 0.060, 0.012), kit.on(side * 74, -0.010, 0.014), Vector3(side * 0.100, -0.110, -0.070), Vector3(side * 0.094, -0.230, -0.140), Vector3(side * 0.082, -0.340, -0.158)], [0.010, 0.018, 0.017, 0.014, 0.011, 0.0], 0.42, light, HeadKit.MATTE, 6, 0.12)
		"hood curls":
			kit.shell = HeadKit.grown(head, 0.010, 0.006)
			PilotHeads._cap(kit, PilotHeads.LONG, color, 0.014)
			for i in 11:
				var a := 18.0 - i * 8.0
				kit.strand([kit.on(a + 8.0, 0.096, 0.004), kit.on(a - 4.0, 0.074, 0.020), kit.on(a - 14.0 - i, 0.040, 0.022)], [0.015, 0.018, 0.010], 0.6, [color, light][i % 2], HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
			for i in 13:
				var x := -0.092 - 0.017 * (i % 4)
				var z := -0.078 + 0.012 * (i % 5)
				var path := PackedVector3Array()
				for k in 9:
					var t := k / 8.0
					path.append(Vector3(x - 0.020 * sin(t * PI) + sin(t * 17.0 + i) * 0.013, 0.050 - 0.330 * t * (0.72 + 0.07 * (i % 5)), z - 0.030 * t + cos(t * 17.0 + i) * 0.013))
				kit.strand(path, [0.011, 0.015, 0.016, 0.016, 0.015, 0.015, 0.013, 0.010, 0.0], 0.8, [color, light, dark][i % 3], HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
		_:
			return false
	return true


## Hair that stands up from the forehead and goes back, as high as that and leaning aside.
static func _quiff(kit: HeadKit, head: Array[Vector4], color: Color, light: Color, high: float, aside: float) -> void:
	kit.shell = HeadKit.grown(head, 0.008, 0.012)
	kit.patch([Vector3(0.062, 118, 242), Vector3(0.082, 74, 286), Vector3(0.092, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, color, HeadKit.MATTE, 0.012)
	for row in 2:
		for i in 8:
			var x := (i - 3.5) * 0.0210 + 0.005 * row
			var from := kit.on(rad_to_deg(asin(clampf(x / 0.088, -0.92, 0.92))), 0.088 - absf(x) * 0.18, -0.002) if row == 0 else kit.above(x, -0.052, 0.002)
			var much := high * (1.0 - pow(absf(x) / 0.095, 2.0) * 0.6)
			kit.strand([from, from + Vector3(aside * 0.3, 0.018 + much * 0.8, -0.012 * (1 - row) - much * 0.15), kit.above(clampf(x * 0.88 + aside, -0.076, 0.076), -0.030 + row * 0.030, 0.012 + much), kit.above(clampf(x * 0.90 + aside, -0.076, 0.076), 0.040 + row * 0.018, 0.008 + much * 0.3), kit.on(180.0 - x * 420.0, 0.084, 0.004)], [0.012, 0.0185, 0.0190, 0.0165, 0.008], 0.48, [color, light, color.lightened(0.04)][(i + row) % 3], HeadKit.MATTE, 6, 0.15)


## Curls all over the head: how many, how low they go, how far from the face they begin there and
## above what height they also grow in front, how big, how far out, and in which colors.
static func _puff(kit: HeadKit, count: int, low: float, open: float, front: float, size: Vector2, lift: float, colors: Array) -> void:
	for i in count:
		var a := fmod(i * 137.5, 360.0)
		var down := acos(1.0 - 1.42 * (i + 0.5) / count)
		var side := deg_to_rad(a)
		var h := lerpf(0.086, low, clampf((down - 1.05) / 0.95, 0.0, 1.0))
		if a < open or a > 360.0 - open:
			h = maxf(h, front)
		var at := kit.above(sin(side) * 0.090 * sin(down), 0.006 - cos(side) * 0.098 * sin(down), lift * 0.7) if down < 1.05 else kit.on(a, h, lift)
		kit.blob(at, Vector3.ONE * lerpf(size.x, size.y, fmod(i * 0.29, 1.0)), colors[i % colors.size()], HeadKit.MATTE, Basis(Vector3(0.3, 1, 0.2).normalized(), i), 6, 4)


## What hangs out below a closed helmet.
static func hangs(kit: HeadKit, who: Dictionary) -> void:
	var color: Color = who.hair
	var light: Color = who.get("light", color.lightened(0.08))
	match str(who.get("hang", "")):
		"tail":
			for i in 4:
				var x := (i - 1.5) * 0.016
				kit.strand([Vector3(x * 0.5, -0.100, 0.090), Vector3(x, -0.150, 0.130), Vector3(x * 1.6, -0.240, 0.150), Vector3(x * 1.3, -0.330, 0.158)], [0.014, 0.024, 0.020, 0.0], 0.6, light if i == 1 else color)
		"braid":
			PilotHeads.shoulder_braid(kit, 1.0, light, 0.029, Vector3(0.046, -0.118, 0.066))
		"braids":
			for side: float in [-1.0, 1.0]:
				kit.braid([Vector3(side * 0.070, -0.110, 0.060), Vector3(side * 0.112, -0.170, 0.030), Vector3(side * 0.114, -0.230, -0.050), Vector3(side * 0.108, -0.300, -0.118)], 0.023, light, 0.75)
		"long", "rainbow":
			var bow: Array = [Color("f79d9c"), Color("f3de90"), Color("abd697"), Color("88b5c0"), Color("b79be0")] if who.hang == "rainbow" else [color, light, color.darkened(0.08)]
			for i in 9:
				var a := deg_to_rad(108.0 + i * 18.0)
				kit.strand([Vector3(sin(a) * 0.080, -0.100, -cos(a) * 0.070 + 0.010), Vector3(sin(a) * 0.112, -0.160, -cos(a) * 0.080 + 0.050), Vector3(sin(a) * 0.118, -0.300 - 0.016 * (i % 3), -cos(a) * 0.055 + 0.100)], [0.018, 0.026, 0.0], 0.42, bow[i % bow.size()])
		"curls":
			for i in 26:
				var a := deg_to_rad(92.0 + fmod(i * 61.0, 176.0))
				kit.blob(Vector3(sin(a) * 0.112, -0.112 - 0.070 * fmod(i * 0.37, 1.0), -cos(a) * 0.092 + 0.040), Vector3.ONE * (0.024 + 0.005 * (i % 3)), light if i % 3 == 0 else color, HeadKit.MATTE, Basis(Vector3.UP, i), 6, 4)


# --- Beards ---

static func beard(kit: HeadKit, who: Dictionary) -> void:
	var hair: Color = who.get("whiskers", who.hair)
	var light := hair.lightened(0.12)
	match str(who.beard):
		"trimmed", "sailor":
			var much := 1.0 if who.beard == "sailor" else 0.0
			RacerHeads._jawline(kit, lerpf(0.0085, 0.0130, much), hair, 0.018)
			kit.patch([Vector3(-0.0985, -26, 26), Vector3(-0.0890, -17, 17)], lerpf(0.0060, 0.0095, much), hair, HeadKit.MATTE, 0.006)
			for i in 17:
				var a := (i - 8) * 10.5
				var h := -0.112 + absf(a) * 0.00052
				kit.strand([kit.on(a, h + 0.026 if absf(a) > 25.0 else -0.100, 0.007), kit.on(a, h, lerpf(0.014, 0.020, much)), kit.on(a * 0.96, h - 0.018, lerpf(0.010, 0.022, much)) + Vector3(0, -lerpf(0.006, 0.040 + 0.010 * (i % 3), much) * (1.0 - absf(a) / 130.0), 0)], [0.009, 0.0125, 0.0], 0.55, [hair, light, hair.darkened(0.12), light if much == 0.0 else Color("8b8b90")][i % 4], HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
			if much > 0.0:
				kit.strand([Vector3(0, -0.108, -0.096), Vector3(0, -0.150, -0.112), Vector3(0, -0.196, -0.110)], [0.050, 0.048, 0.012], 0.55, hair, HeadKit.MATTE, 8, 0.0, Vector3(0, 0, -1), 2)
			RacerHeads._twice(kit, [kit.on(0, -0.054, 0.007), kit.on(12, -0.056, 0.011), kit.on(26, -0.068, 0.011), kit.on(33, -0.090, 0.010)], [0.0070, 0.0105, 0.0095, 0.0040], 0.7, light, 6, 2)
		"walrus", "curled":
			for i in 4:
				RacerHeads._twice(kit, [kit.on(1 + i * 4, -0.050, 0.008), kit.on(10 + i * 5, -0.056 - i * 0.002, 0.017), kit.on(20 + i * 6, -0.072 - i * 0.003, 0.018), kit.on(26 + i * 6, -0.096 + i * 0.004, 0.013) if who.beard == "walrus" else kit.on(40 + i * 5, -0.074, 0.030)], [0.0085, 0.0125, 0.0115, 0.0015], 0.7, light if i % 2 else hair, 6, 2)
			if who.beard == "curled":
				RacerHeads._twice(kit, [kit.on(30, -0.070, 0.020), kit.on(48, -0.076, 0.030), kit.on(58, -0.062, 0.040), kit.on(56, -0.048, 0.042), kit.on(50, -0.052, 0.040)], [0.010, 0.009, 0.0070, 0.0050, 0.0020], 0.8, hair, 6, 2)
		"pencil":
			RacerHeads._twice(kit, [kit.on(1.5, -0.0500, 0.004), kit.on(12, -0.0505, 0.006), kit.on(25, -0.0540, 0.005)], [0.0032, 0.0046, 0.0008], 0.6, hair, 5, 2)
		"round":
			RacerHeads._twice(kit, [kit.on(0, -0.054, 0.005), kit.on(12, -0.056, 0.007), kit.on(24, -0.068, 0.007), kit.on(28, -0.092, 0.006), kit.on(22, -0.112, 0.006)], [0.0060, 0.0085, 0.0075, 0.0070, 0.0080], 0.6, hair, 6, 2)
			kit.patch([Vector3(-0.1305, -40, 40), Vector3(-0.114, -32, 32), Vector3(-0.094, -15, 15)], 0.0090, hair, HeadKit.MATTE, 0.010)
			PilotHeads.beard(kit, "stubble", hair, who.skin)
		"tuft":
			kit.strand([kit.on(0, -0.090, 0.002), kit.on(0, -0.108, 0.007), kit.on(0, -0.128, 0.008) + Vector3(0, -0.010, 0)], [0.006, 0.013, 0.0], 0.5, hair, HeadKit.MATTE, 6, 0.14, Vector3(0, 0, -1), 2)
		"sideburns":
			PilotCovers._both(kit, [Vector3(-0.076, 70, 90), Vector3(-0.050, 66, 94), Vector3(-0.010, 74, 96), Vector3(0.030, 78, 98)], 0.0060, hair, HeadKit.MATTE, 0.008)
			for side: float in [-1.0, 1.0]:
				for i in 5:
					kit.strand([kit.on(side * (82 + i % 2 * 7), 0.010 - i * 0.018, 0.005), kit.on(side * (80 + i % 2 * 7), -0.010 - i * 0.018, 0.013), kit.on(side * (76 + i % 2 * 7), -0.026 - i * 0.018, 0.010)], [0.007, 0.010, 0.0], 0.5, light if i % 2 else hair, HeadKit.MATTE, 5, 0.14, Vector3.ZERO, 2)
		_:
			PilotHeads.beard(kit, str(who.beard), hair, who.skin)


# --- On the face ---

static func mark(kit: HeadKit, who: Dictionary, what: String) -> void:
	var skin: Color = who.skin
	var red := skin.lerp(Color("a04a44"), 0.55)
	match what:
		"soot":
			for one: Vector3 in [Vector3(38, -0.030, 0.4), Vector3(47, -0.044, 0.5), Vector3(-34, -0.024, -0.4), Vector3(-42, -0.040, -0.5)]:
				kit.decal([Vector2(-0.0026, -0.016), Vector2(0.0024, -0.013), Vector2(0.0030, 0.014), Vector2(-0.0016, 0.017)], one.x, one.y, 0.0024, Color("5b4b46"), HeadKit.MATTE, 0.0, rad_to_deg(one.z))
			kit.decal([Vector2(-0.0014, -0.026), Vector2(0.0012, -0.026), Vector2(0.0012, 0.026), Vector2(-0.0010, 0.026)], 33, 0.040, 0.0026, red, HeadKit.MATTE, 0.0, 20.0)
		"war scars":
			for one: Array in [[28.0, 0.062, 40.0, 0.026], [16.0, 0.070, -35.0, 0.020], [38.0, 0.048, 80.0, 0.016], [36.0, -0.040, 30.0, 0.020], [44.0, -0.052, -30.0, 0.013]]:
				var half := float(one[3])
				kit.decal([Vector2(-0.0016, -half), Vector2(0.0016, -half), Vector2(0.0010, half), Vector2(-0.0010, half)], one[0], one[1], 0.0024, red, HeadKit.MATTE, 0.0, one[2])
		"old scar":
			kit.decal([Vector2(-0.0013, -0.026), Vector2(0.0013, -0.026), Vector2(0.0008, 0.026), Vector2(-0.0008, 0.026)], -40, -0.014, 0.0028, red, HeadKit.MATTE, 0.0, 38.0)
		"red nose tip":
			kit.blob(Vector3(0, -0.031, kit.on(0.0, -0.031).z - 0.012), Vector3(0.0155, 0.0115, 0.0120), skin.lerp(Color("e2504c"), 0.50), HeadKit.MATTE, Basis.IDENTITY, 8, 4)
		"plaster":
			kit.box(Vector3(0, -0.013, kit.on(0.0, -0.012).z - 0.0165), Vector3(0.030, 0.012, 0.006), Color("f4ead8"), HeadKit.MATTE, Basis(Vector3.RIGHT, -0.35))
		"beauty spot":
			kit.knob(30, -0.034, 0.0024, 0.0030, 0.0, Color("2c1c20"), HeadKit.MATTE, 6)
		"glow dots":
			for i in 9:
				for side: float in [-1.0, 1.0]:
					kit.knob(side * (10.0 + i * 4.4), -0.017 - 0.013 * fmod(i * 0.62, 1.0), 0.0021, 0.0030, 0.0, Color("7df5e6"), HeadKit.glow(0.8), 6)
		"nose ring":
			PilotCovers._hoop(kit, Vector3(0, -0.045, kit.on(0.0, -0.040).z - 0.016), 0.0062, Color("d6dbe2"))
		"serpent":
			var ink := Color("26382c")
			kit.strand([kit.on(60, -0.012, 0.001), kit.on(44, -0.018, 0.0012), kit.on(38, -0.030, 0.0012), kit.on(50, -0.042, 0.0012), kit.on(62, -0.054, 0.0012), kit.on(56, -0.070, 0.0012), kit.on(64, -0.088, 0.0012), kit.on(74, -0.104, 0.0012)], [0.0050, 0.0052, 0.0050, 0.0050, 0.0048, 0.0046, 0.0040, 0.0020], 0.3, ink, HeadKit.MATTE, 5, 0.0)
			kit.decal(HeadKit.round_shape(0.0080, 0.0056, 7), 60, -0.012, 0.0032, ink)
		"gold tooth":
			kit.patch([Vector3(-0.0745, 6.5, 10.0), Vector3(-0.0655, 6.5, 10.0)], 0.0090, GOLD, HeadKit.SATIN)
		"flower":
			var at := kit.spot(58, 0.070, 0.022)
			for i in 6:
				kit.plate(HeadKit.round_shape(0.0072, 0.0072, 7), at.translated_local(Vector3(cos(i * TAU / 6.0), sin(i * TAU / 6.0), 0) * 0.0105), Color("ffd76a"), HeadKit.SATIN, 0.003)
			kit.plate(HeadKit.round_shape(0.0056, 0.0056, 7), at.translated_local(Vector3(0, 0, 0.002)), Color("e8862a"), HeadKit.SATIN, 0.003)
			kit.bar(kit.on(74, 0.034, 0.020), kit.on(56, 0.052, 0.020), 0.0055, GOLD, HeadKit.SATIN)


## The mask of the champion, over the whole face.
static func mask(kit: HeadKit, head: Array[Vector4]) -> void:
	var white := Color("f6f7f9")
	kit.shell = HeadKit.grown(head, 0.006)
	kit.patch([Vector3(-0.1280, -24, 24), Vector3(-0.1160, -46, 46), Vector3(-0.0900, -56, 56), Vector3(-0.0400, -64, 64), Vector3(0.0200, -66, 66), Vector3(0.0560, -56, 56), Vector3(0.0820, -34, 34)], 0.0060, white, HeadKit.SATIN, 0.010)
	kit.strand([kit.on(0, 0.024, 0.004), kit.on(0, -0.010, 0.010), kit.on(0, -0.038, 0.016), kit.on(0, -0.050, 0.004)], [0.008, 0.011, 0.015, 0.006], 0.8, white, HeadKit.SATIN, 7, 0.0, Vector3(0, 0, -1), 2)
	for side: float in [-1.0, 1.0]:
		var hole: PackedVector2Array = [Vector2(-0.0190, 0.0010), Vector2(-0.0080, -0.0068), Vector2(0.0100, -0.0066), Vector2(0.0200, 0.0030), Vector2(0.0080, 0.0070), Vector2(-0.0080, 0.0062)]
		kit.decal(hole if side > 0.0 else HeadKit.mirrored(hole), side * 23.0, 0.002, 0.0072, Color("0d0c12"))
	kit.patch([Vector3(-0.1180, -20, -17), Vector3(0.0000, -24, -21.6), Vector3(0.0800, -21, -18)], 0.0076, Color("e2407e"), HeadKit.SATIN)
	for one: Array in [[14.0, 0.054, 40.0, 0.013], [10.0, 0.040, -20.0, 0.009], [46.0, 0.020, 60.0, 0.013], [-38.0, -0.066, 25.0, 0.012]]:
		var half := float(one[3])
		kit.decal([Vector2(-0.0007, -half), Vector2(0.0007, -half), Vector2(0.0003, half), Vector2(-0.0003, half)], one[0], one[1], 0.0078, Color("4a4c58"), HeadKit.MATTE, 0.0, one[2])
	# The list: a stroke for everybody on it.
	for row in 3:
		for i in 5:
			var last := i == 4
			kit.decal([Vector2(-0.0007, -0.0052), Vector2(0.0007, -0.0052), Vector2(0.0007, 0.0052), Vector2(-0.0007, 0.0052)] if not last else [Vector2(-0.0085, -0.0006), Vector2(0.0085, -0.0006), Vector2(0.0085, 0.0008), Vector2(-0.0085, 0.0008)], 34.0 + (i * 1.8 if not last else 2.7) - row * 2.0, -0.034 - row * 0.018, 0.0080, Color("23232c"), HeadKit.MATTE, 0.0, 12.0)


static func earring(kit: HeadKit, kind: String, at: Vector3, side: float, color: Color) -> void:
	match kind:
		"wing":
			for i in 3:
				kit.strand([at + Vector3(side * 0.004, -0.004 - i * 0.006, -0.002), at + Vector3(side * 0.008, -0.006 - i * 0.007, 0.012), at + Vector3(side * 0.010, 0.002 - i * 0.008, 0.026 - i * 0.004)], [0.0045, 0.0050, 0.0], 0.5, color, HeadKit.SATIN, 5, 0.0, Vector3.ZERO, 2)
		"tooth":
			if side > 0.0:
				kit.blob(at + Vector3(0.003, -0.002, 0), Vector3.ONE * 0.0038, Color("c0c6cc"), HeadKit.METAL, Basis.IDENTITY, 6, 3)
				kit.strand([at + Vector3(0.005, -0.006, 0), at + Vector3(0.006, -0.018, -0.001), at + Vector3(0.006, -0.036, 0.003)], [0.0070, 0.0062, 0.0], 0.5, color, HeadKit.SATIN, 6, 0.0, Vector3(1, 0, 0), 2)


# --- Hats and glasses ---

static func wear(kit: HeadKit, who: Dictionary, head: Array[Vector4]) -> void:
	for one: String in str(who.get("hat", "")).split("+"):
		var hairy := kit.shell
		match one:
			"round glasses":
				kit.shell = head
				_glasses(kit, Color("3c2c2a"), Vector2(0.0185, 0.0175), 14, Color.TRANSPARENT)
			"square glasses":
				kit.shell = head
				_glasses(kit, Color("7a452c"), Vector2(0.0215, 0.0150), 4, Color.TRANSPARENT)
			"dark glasses":
				kit.shell = head
				_glasses(kit, Color("2c2c36"), Vector2(0.0150, 0.0150), 12, Color("3a3c4a"))
			"headset":
				kit.shell = head
				_headset(kit, 1.0)
			"headset left":
				kit.shell = head
				_headset(kit, -1.0)
			"smith":
				var leather := Color("26272e")
				kit.shell = HeadKit.grown(head, 0.010, 0.010)
				kit.patch([Vector3(-0.045, 122, 238), Vector3(-0.020, 112, 248), Vector3(0.022, 84, 276), Vector3(0.040, 62, 298), Vector3(0.070, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.002, leather, HeadKit.SATIN, 0.012)
				kit.stripe(0.0020, 0.072, -0.040, 0.0040, leather.lightened(0.12), HeadKit.SATIN)
				_pushed_up(kit, Color("4a5054"), Color("2d3b40"), 0.066, 0.0255, 0.010)
			"storm goggles":
				_pushed_up(kit, Color("3c3f45"), Color("ecd02c"), 0.058, 0.0270, 0.024)
			"gold shades":
				kit.shell = HeadKit.grown(head, 0.006)
				_shades(kit, 0.052, GOLD, Color("f0a818"))
			"party shades":
				_shades(kit, 0.074, Color("5c4a58"), Color("8a6478"), 0.016)
			"loupe":
				kit.shell = HeadKit.grown(head, 0.002)
				kit.patch([Vector3(0.044, -180, 180), Vector3(0.060, -180, 180)], 0.0065, Color("4c1a30"), HeadKit.SATIN, 0.008)
				for ring: Array in [[0.0210, 0.024, Color("c98f34")], [0.0165, 0.027, Color("8a5e22")], [0.0130, 0.0275, Color("a8d8c8")]]:
					kit.knob(4.0, 0.054, ring[0], ring[1], 0.012, ring[2], HeadKit.SATIN, 14)
			"eyepatch":
				kit.shell = HeadKit.grown(head, 0.002)
				kit.decal([Vector2(-0.0240, 0.0130), Vector2(0.0230, 0.0150), Vector2(0.0230, -0.0060), Vector2(0.0080, -0.0230), Vector2(-0.0080, -0.0230), Vector2(-0.0240, -0.0080)], 22.0, 0.000, 0.0120, BLACK, HeadKit.SATIN, 0.010)
				kit.strand([kit.on(36, 0.006, 0.010), kit.on(62, 0.020, 0.004), kit.on(100, 0.034, 0.004), kit.on(180, 0.040, 0.004)], [0.0035, 0.0035, 0.0035, 0.0035], 0.6, BLACK)
				kit.strand([kit.on(10, 0.012, 0.010), kit.on(-22, 0.040, 0.004), kit.on(-64, 0.050, 0.004), kit.on(-120, 0.046, 0.004), kit.on(-180, 0.040, 0.004)], [0.0035, 0.0035, 0.0035, 0.0035], 0.6, BLACK)
				kit.strand([kit.on(34, -0.014, 0.008), kit.on(60, -0.040, 0.004), kit.on(92, -0.052, 0.003)], [0.0030, 0.0030, 0.0020], 0.6, BLACK)
			"headphones":
				var steel := Color("5a6272")
				var path := PackedVector3Array()
				for i in 9:
					var a := lerpf(-90.0, 90.0, i / 8.0)
					path.append(Vector3(sin(deg_to_rad(a)) * 0.118, 0.012 + cos(deg_to_rad(a)) * 0.152, 0.004))
				kit.strand(path, [0.011, 0.012, 0.013, 0.013, 0.013, 0.013, 0.013, 0.012, 0.011], 0.4, steel, HeadKit.SATIN, 6, 0.0, Vector3.ZERO, 2)
				for side: float in [-1.0, 1.0]:
					kit.tube(Vector3(side * 0.098, 0.000, 0.006), Vector3(side * 0.124, 0.000, 0.006), 0.030, 12, steel.darkened(0.2), HeadKit.SATIN)
					kit.tube(Vector3(side * 0.122, 0.000, 0.006), Vector3(side * 0.128, 0.000, 0.006), 0.022, 12, Color("88b5c0"), HeadKit.SATIN)
			"fur hood":
				_hood(kit, head, Color("1b3f7a"), true)
			"hood":
				_hood(kit, head, Color("694695"), false)
			"bandana":
				var red := Color("cd534c")
				kit.shell = HeadKit.grown(head, 0.017, 0.016)
				kit.patch([Vector3(-0.030, 128, 232), Vector3(0.010, 104, 256), Vector3(0.044, 78, 282), Vector3(0.062, 48, 312), Vector3(0.076, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, red, HeadKit.MATTE, 0.014)
				kit.patch([Vector3(0.072, -50, 50), Vector3(0.084, -46, 46)], 0.0025, red.darkened(0.18))
				kit.blob(kit.on(180, -0.010, 0.012), Vector3(0.018, 0.014, 0.014), red.darkened(0.1), HeadKit.MATTE, Basis.IDENTITY, 7, 4)
				for side: float in [-1.0, 1.0]:
					kit.strand([kit.on(180, -0.012, 0.014), Vector3(side * 0.030, -0.060, 0.150), Vector3(side * 0.044, -0.105, 0.158)], [0.008, 0.020, 0.004], 0.25, red if side > 0.0 else red.darkened(0.12), HeadKit.MATTE, 5, 0.0, Vector3(0, 0, 1), 2)
			"mint band":
				kit.shell = HeadKit.grown(head, 0.012, 0.004)
				kit.patch([Vector3(0.046, -82, 82), Vector3(0.090, -80, 80)], 0.004, Color("77eeac"), HeadKit.SATIN, 0.014)
				kit.patch([Vector3(0.066, -80, 80), Vector3(0.069, -80, 80)], 0.0050, Color("49aa80"), HeadKit.SATIN)
			"top hat":
				_top_hat(kit)
			"captain":
				_captain(kit)
		kit.shell = hairy


## A frame around each eye, round or with corners, and with dark glass if that isn't clear.
static func _glasses(kit: HeadKit, frame: Color, size: Vector2, corners: int, glass: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.UP, PI - side * 0.20), Vector3(side * 0.0350, -0.001, kit.on(side * 20.0, 0.0).z - 0.0150))
		var last := Vector3.ZERO
		for i in corners + 1:
			var a := TAU * i / corners + (PI / 4.0 if corners == 4 else 0.0)
			var much := sqrt(2.0) if corners == 4 else 1.0
			var here := at * Vector3(cos(a) * size.x * much, sin(a) * size.y * much, 0)
			if i > 0:
				kit.bar(last, here, 0.0036, frame, HeadKit.SATIN)
			last = here
		if glass.a > 0.0:
			kit.plate(HeadKit.round_shape(size.x, size.y, 12), at, glass, HeadKit.SATIN, 0.001)
			kit.plate([Vector2(-0.006, 0.002), Vector2(-0.002, 0.009), Vector2(0.001, 0.009), Vector2(-0.003, 0.002)], at.translated_local(Vector3(0, 0, 0.0006)), Color("9aa0b4"))
		kit.strand([at * Vector3(-side * size.x, 0.003, 0), kit.on(side * 62, 0.006, 0.010), kit.on(side * 92, 0.010, 0.010)], [0.0022, 0.0022, 0.0022], 1.0, frame, HeadKit.SATIN, 5, 0.0)
	var z := kit.on(0.0, 0.002).z - 0.0175
	kit.bar(Vector3(-0.0350 + size.x, 0.003, z), Vector3(0.0350 - size.x, 0.003, z), 0.0034, frame, HeadKit.SATIN)


static func _headset(kit: HeadKit, side: float) -> void:
	var black := Color("23252e")
	kit.blob(kit.on(side * 90, 0.000, 0.012), Vector3(0.012, 0.021, 0.015), black, HeadKit.SATIN, Basis.IDENTITY, 8, 4)
	kit.strand([kit.on(side * 90, 0.018, 0.010), kit.on(side * 102, 0.026, 0.012), kit.on(side * 110, 0.000, 0.010)], [0.004, 0.005, 0.003], 0.8, black, HeadKit.SATIN, 5, 0.0)
	kit.strand([kit.on(side * 84, -0.012, 0.016), kit.on(side * 66, -0.040, 0.018), kit.on(side * 48, -0.062, 0.020), kit.on(side * 36, -0.070, 0.019)], [0.0032, 0.0030, 0.0030, 0.0030], 1.0, black, HeadKit.SATIN, 5, 0.0)
	kit.blob(kit.on(side * 33, -0.071, 0.019), Vector3(0.0095, 0.0070, 0.0070), Color("3f434f"), HeadKit.SATIN, Basis(Vector3.UP, side * 0.7), 7, 4)


## Goggles on the forehead, with their strap around the back.
static func _pushed_up(kit: HeadKit, frame: Color, glass: Color, high: float, radius: float, lift: float) -> void:
	kit.strand([kit.on(-50, high, lift), kit.on(-90, high - 0.006, lift - 0.002), kit.on(-140, high - 0.016, lift - 0.002), kit.on(180, high - 0.020, lift - 0.002), kit.on(140, high - 0.016, lift - 0.002), kit.on(90, high - 0.006, lift - 0.002), kit.on(50, high, lift)], [0.013, 0.012, 0.012, 0.012, 0.012, 0.012, 0.013], 0.22, frame.darkened(0.35), HeadKit.SATIN, 6, 0.0)
	kit.patch([Vector3(high - 0.012, -44, 44), Vector3(high + 0.012, -44, 44)], lift + 0.004, frame.darkened(0.15), HeadKit.SATIN, 0.012)
	for side: float in [-1.0, 1.0]:
		var a := side * 20.5
		kit.knob(a, high, radius, lift + 0.018, 0.018, frame, HeadKit.SATIN, 12)
		kit.knob(a, high, radius * 0.80, lift + 0.0205, 0.003, frame.darkened(0.4), HeadKit.SATIN, 12)
		kit.knob(a, high, radius * 0.70, lift + 0.0212, 0.0, glass, HeadKit.SATIN, 12)
		for i in 2:
			kit.plate([Vector2(-0.009 + i * 0.007, -0.008), Vector2(-0.006 + i * 0.007, -0.008), Vector2(0.001 + i * 0.007, 0.009), Vector2(-0.002 + i * 0.007, 0.009)], kit.spot(a, high, lift + 0.0216), glass.lightened(0.45), HeadKit.SATIN)


## Sunglasses pushed up out of the way.
static func _shades(kit: HeadKit, high: float, frame: Color, glass: Color, out := 0.0) -> void:
	kit.shell = HeadKit.grown(kit.shell, out)
	for side: float in [-1.0, 1.0]:
		var at := kit.spot(side * 21.0, high, 0.020)
		kit.plate(HeadKit.round_shape(0.0245, 0.0175, 10), at, frame, HeadKit.SATIN, 0.004)
		kit.plate(HeadKit.round_shape(0.0215, 0.0148, 10), at.translated_local(Vector3(0, 0, 0.0008)), glass, HeadKit.SATIN)
		kit.plate([Vector2(-0.009, -0.008), Vector2(-0.005, -0.008), Vector2(0.003, 0.009), Vector2(-0.001, 0.009)], at.translated_local(Vector3(0, 0, 0.0013)), glass.lightened(0.5), HeadKit.SATIN)
		kit.strand([kit.on(side * 38, high + 0.004, 0.018), kit.on(side * 64, high - 0.004, 0.016), kit.on(side * 92, high - 0.022, 0.010)], [0.003, 0.003, 0.003], 0.8, frame, HeadKit.SATIN, 5, 0.0)
	kit.bar(kit.on(-6, high + 0.004, 0.022), kit.on(6, high + 0.004, 0.022), 0.0040, frame, HeadKit.SATIN)


static func _hood(kit: HeadKit, head: Array[Vector4], cloth: Color, fur: bool) -> void:
	kit.shell = HeadKit.grown(head, 0.034, 0.030, 0.012)
	kit.patch([Vector3(-0.130, 96, 264), Vector3(-0.100, 78, 282), Vector3(-0.050, 68, 292), Vector3(0.010, 62, 298), Vector3(0.060, 54, 306), Vector3(0.100, 36, 324), Vector3(0.126, 0, 360), Vector3(kit.shell[-1].x, 0, 360)], 0.0, cloth, HeadKit.MATTE, 0.020)
	# Down onto the shoulders behind.
	kit.strand([Vector3(0, -0.040, 0.104), Vector3(0, -0.110, 0.116), Vector3(0, -0.170, 0.118), Vector3(0, -0.230, 0.120), Vector3(0, -0.300, 0.118)], [0.070, 0.112, 0.108, 0.076, 0.0], 0.34, cloth.darkened(0.08), HeadKit.MATTE, 9, 0.0, Vector3(0, 0, 1), 2)
	var edge := PackedVector3Array()
	for one: Vector2 in [Vector2(96, -0.128), Vector2(78, -0.100), Vector2(68, -0.050), Vector2(62, 0.010), Vector2(54, 0.060), Vector2(36, 0.100), Vector2(0, 0.122)]:
		edge.append(kit.on(one.x, one.y, 0.000))
	for i in range(edge.size() - 2, -1, -1):
		edge.append(edge[i] * Vector3(-1, 1, 1))
	if not fur:
		kit.strand(edge, [0.011, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.011], 0.8, cloth.lightened(0.05), HeadKit.MATTE, 6, 0.0, Vector3.ZERO, 3)
		return
	var line := HeadKit.smooth(edge, 4)
	for i in line.size():
		var out := (line[i] - Vector3(0, -0.01, line[i].z)).normalized()
		for k in 3:
			var at := line[i] + out * (0.004 + 0.016 * k) + Vector3(0, 0, -0.020 + 0.012 * k)
			var tip := at + (out * (0.4 + 0.4 * k) + Vector3(sin(i * 2.3 + k) * 0.35, cos(i * 1.7) * 0.35, -0.85 + 0.35 * k)).normalized() * 0.042
			kit.strand([at, at.lerp(tip, 0.5), tip], [0.019, 0.018, 0.0], 0.7, [Color("f0f3f7"), Color("dbe1ea"), Color("c3cad8")][(i + k) % 3], HeadKit.MATTE, 4, 0.10, Vector3.ZERO, 1)


## A brim around the head, from its band out to that oval.
static func _brim(kit: HeadKit, high: float, inner: Vector3, outer: Vector3, bend: float, color: Color) -> void:
	var sides := 28
	for i in sides:
		var four := PackedVector3Array()
		for one: Array in [[i, inner, 0.0], [i + 1, inner, 0.0], [i + 1, outer, 1.0], [i, outer, 1.0]]:
			var a := TAU * float(one[0]) / sides
			var o: Vector3 = one[1]
			four.append(Vector3(sin(a) * o.x, high + absf(sin(a)) * bend * float(one[2]), (o.z - o.y) * 0.5 - cos(a) * (o.y + o.z) * 0.5))
		kit.face(four, Vector3.UP, color, HeadKit.MATTE)
		var under := PackedVector3Array()
		for at in four:
			under.append(at + Vector3(0, -0.006, 0))
		kit.face(under, Vector3.DOWN, color.darkened(0.25), HeadKit.MATTE)
		kit.face([four[3], four[2], under[2], under[3]], four[2] - four[1], color.lightened(0.06), HeadKit.MATTE)


static func _top_hat(kit: HeadKit) -> void:
	var felt := Color("23242f")
	var whole := kit.to
	kit.to = whole * Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(0, 0.008, 0))
	kit.shell = [Vector4(0.046, 0.1030, 0.1130, 0.1230), Vector4(0.080, 0.1010, 0.1110, 0.1200), Vector4(0.150, 0.0990, 0.1080, 0.1160), Vector4(0.205, 0.1050, 0.1140, 0.1220), Vector4(0.212, 0.1040, 0.1130, 0.1210), Vector4(0.2125, 0.0200, 0.0220, 0.0220)]
	kit.wrap(24, felt, HeadKit.SATIN)
	kit.patch([Vector3(0.050, -180, 180), Vector3(0.082, -180, 180)], 0.0030, Color("c4442e"), HeadKit.SATIN, 0.004)
	_brim(kit, 0.047, Vector3(0.098, 0.108, 0.118), Vector3(0.156, 0.158, 0.166), 0.018, felt.lightened(0.03))
	kit.to = whole


static func _captain(kit: HeadKit) -> void:
	var navy := Color("222c4e")
	var whole := kit.to
	kit.to = whole * Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, 0.002, 0))
	kit.shell = [Vector4(0.040, 0.1040, 0.1110, 0.1240), Vector4(0.074, 0.1060, 0.1140, 0.1250), Vector4(0.104, 0.1340, 0.1400, 0.1420), Vector4(0.122, 0.1300, 0.1380, 0.1360), Vector4(0.136, 0.0960, 0.1080, 0.1000), Vector4(0.140, 0.0300, 0.0340, 0.0300)]
	kit.wrap(24, navy, HeadKit.MATTE, func(_a: float, h: float) -> Color: return Color("171c34") if h < 0.074 else navy)
	for high: float in [0.048, 0.055]:
		kit.patch([Vector3(high, -66, 66), Vector3(high + 0.004, -66, 66)], 0.0040, GOLD, HeadKit.SATIN)
	# The peak.
	var parts := 12
	for i in parts:
		var four := PackedVector3Array()
		for one: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var t := float(one[0]) / parts * 2.0 - 1.0
			var a := t * 62.0
			four.append(kit.on(a, 0.044, 0.0) + Vector3(sin(deg_to_rad(a)) * 0.5, 0, -cos(deg_to_rad(a))).normalized() * 0.052 * sqrt(maxf(1.0 - t * t, 0.0)) * float(one[1]) + Vector3(0, -0.018 * float(one[1]), 0))
		kit.face(four, Vector3.UP, Color("1c1c26"), HeadKit.SATIN)
		for k in 4:
			four[k] += Vector3(0, -0.004, 0)
		kit.face(four, Vector3.DOWN, Color("101018"), HeadKit.SATIN)
	# The anchor.
	var at := kit.spot(0, 0.098, 0.0030)
	kit.bar(at * Vector3(0, 0.014, 0), at * Vector3(0, -0.014, 0), 0.0042, GOLD, HeadKit.SATIN)
	kit.bar(at * Vector3(-0.008, 0.007, 0), at * Vector3(0.008, 0.007, 0), 0.0036, GOLD, HeadKit.SATIN)
	for side: float in [-1.0, 1.0]:
		kit.bar(at * Vector3(0, -0.014, 0), at * Vector3(side * 0.010, -0.009, 0), 0.0038, GOLD, HeadKit.SATIN)
		kit.bar(at * Vector3(side * 0.010, -0.009, 0), at * Vector3(side * 0.013, 0.000, 0), 0.0034, GOLD, HeadKit.SATIN)
	kit.to = whole


# --- Helmets ---

static func painted(kit: HeadKit, pattern: String, main: Color, second: Color, trim: Color) -> void:
	var skin := HeadKit.SATIN
	match pattern:
		"top":
			# The upper half in the other color, with a line under it.
			kit.patch([Vector3(0.069, -180, 180), Vector3(0.100, -180, 180), Vector3(0.149, -180, 180)], 0.0032, second, skin)
			kit.patch([Vector3(0.067, -180, 180), Vector3(0.071, -180, 180)], 0.0042, trim, skin)
		"sides":
			PilotCovers._both(kit, [Vector3(-0.090, 98, 150), Vector3(-0.030, 94, 160), Vector3(0.040, 96, 156), Vector3(0.064, 100, 140)], 0.0032, second, skin)
			PilotCovers._both(kit, [Vector3(-0.094, 150, 153), Vector3(-0.030, 160, 163), Vector3(0.040, 156, 159), Vector3(0.066, 140, 143)], 0.0036, trim, skin)
		"broad":
			RacerHats._band(kit, 0.046, second, trim)
		"twin":
			for side: float in [-1.0, 1.0]:
				kit.stripe(0.012, 0.068, -0.110, 0.0050, second, skin, side * 0.030)
				kit.stripe(0.0026, 0.068, -0.110, 0.0060, trim, skin, side * 0.047)
		"wings":
			for i in 3:
				PilotCovers._both(kit, [Vector3(-0.040 + i * 0.034, 98, 104), Vector3(-0.026 + i * 0.034, 98, 134 - i * 5), Vector3(-0.012 + i * 0.034, 100, 168 - i * 8), Vector3(-0.008 + i * 0.034, 150 - i * 8, 172 - i * 8)], 0.0032, second if i != 1 else trim, skin)
		"half":
			kit.patch([Vector3(-0.124, 96, 180), Vector3(0.030, 96, 180), Vector3(0.072, 2, 180), Vector3(0.149, 2, 180)], 0.0034, second, skin)
			kit.stripe(0.0036, 0.068, -0.124, 0.0062, trim, skin)
		"ring":
			kit.patch([Vector3(-0.060, 96, 264), Vector3(-0.020, 96, 264)], 0.0034, second, skin)
			for high: float in [-0.066, -0.020]:
				kit.patch([Vector3(high, 96, 264), Vector3(high + 0.005, 96, 264)], 0.0040, trim, skin)
			kit.stripe(0.016, 0.068, -0.040, 0.0040, second, skin)


# --- Around their necks ---

static func worn(kit: HeadKit, racer: String) -> void:
	match racer:
		"aeolus_01":
			_scarf(kit, racer, Color("c9d0ce"), Color("9aa8a8"), 1.0)
		"pegasus_01":
			_scarf(kit, racer, Color("f579ae"), Color("c8548c"), -1.0)
			var frame := Color("5a3a34")
			for side: float in [-1.0, 1.0]:
				var at := RacerBody.on_chest(racer, _front(racer, side * 0.036, 0.330, 0.0)) + Vector3(0, 0, -0.050)
				kit.tube(at + Vector3(0, 0, 0.030), at, 0.032, 12, frame, HeadKit.SATIN)
				kit.tube(at, at + Vector3(0, 0, -0.004), 0.024, 12, Color("9ad4ee"), HeadKit.SATIN)
		"ares_01":
			_necklace(kit, racer, 0.270, Color("b4b8c0"))
			for i in 2:
				kit.box(RacerBody.on_chest(racer, _front(racer, -0.010 + i * 0.022, 0.248 - i * 0.008, 0.016 + i * 0.004)), Vector3(0.024, 0.040, 0.004), Color("c4c8d0").darkened(0.12 * i), HeadKit.METAL, Basis(Vector3.BACK, 0.12 - i * 0.24))
		"nike_01":
			for side: float in [-1.0, 1.0]:
				kit.strand([RacerBody.on_chest(racer, Vector3(side * 0.066, 0.356, 0.050)), RacerBody.on_chest(racer, _front(racer, side * 0.066, 0.385, 0.012)), RacerBody.on_chest(racer, _front(racer, side * 0.040, 0.280, 0.022)), RacerBody.on_chest(racer, _front(racer, 0.0, 0.215, 0.026))], [0.010, 0.010, 0.010, 0.010], 0.2, Color("d9a02e"), HeadKit.SATIN, 6, 0.0)
			var at := RacerBody.on_chest(racer, _front(racer, 0.0, 0.185, 0.030))
			kit.tube(at, at + Vector3(0, 0, -0.008), 0.034, 16, GOLD, HeadKit.METAL)
			kit.tube(at + Vector3(0, 0, -0.008), at + Vector3(0, 0, -0.010), 0.024, 14, Color("ffe08a"), HeadKit.METAL)
		"triton_01":
			_necklace(kit, racer, 0.275, Color("6a4a34"))
			var at := RacerBody.on_chest(racer, _front(racer, 0.0, 0.250, 0.018))
			for i in 12:
				var a := i * 0.75
				var r := 0.022 * (1.0 - i / 13.0)
				kit.blob(at + Vector3(cos(a) * r, sin(a) * r, -0.004 - i * 0.0008), Vector3.ONE * (0.0105 * (1.0 - i / 18.0)), Color("e8a88a").lerp(Color("c97860"), i % 2 * 0.6), HeadKit.SATIN, Basis.IDENTITY, 6, 3)
		"orion_01":
			for one: Array in [[0.080, 0.250, Color("4a8a4e")], [0.080, 0.205, Color("e8b838")], [0.080, 0.160, Color("b03a34")], [-0.085, 0.250, Color("f2efe4")], [-0.085, 0.205, Color("7a4a9a")]]:
				var at := RacerBody.on_chest(racer, _front(racer, one[0], one[1], 0.006))
				kit.box(at, Vector3(0.052, 0.024, 0.006), one[2], HeadKit.MATTE, Basis(Vector3.UP, float(one[0]) * -4.5))
				kit.box(at + Vector3(0, 0, -0.002), Vector3(0.034, 0.005, 0.006), (one[2] as Color).lightened(0.5), HeadKit.MATTE, Basis(Vector3.UP, float(one[0]) * -4.5))


## A spot on the front of somebody's chest before it is bent, at a height as on a man's.
static func _front(racer: String, x: float, y: float, lift: float) -> Vector3:
	if not RacerLooks.is_woman(racer):
		return RacerBody._front(x, y, lift)
	var table := PilotBody.WOMAN_CHEST
	y *= 0.865
	var k := 0
	while k < table.size() - 2 and float(table[k + 1][0]) < y:
		k += 1
	var t := inverse_lerp(float(table[k][0]), float(table[k + 1][0]), y)
	var wide := lerpf(table[k][1], table[k + 1][1], t)
	return Vector3(x, y, -lerpf(table[k][2], table[k + 1][2], t) * pow(maxf(1.0 - pow(absf(x) / wide, 2.25), 0.0), 1.0 / 2.25) - lift)


static func _necklace(kit: HeadKit, racer: String, low: float, color: Color) -> void:
	var path := RacerBody._loop(racer, low, 0.007)
	var thick := PackedFloat32Array()
	thick.resize(path.size())
	thick.fill(0.0042)
	kit.strand(path, thick, 1.0, color, HeadKit.METAL, 5, 0.0)


## Wound around the neck, with an end that blows back on one side.
static func _scarf(kit: HeadKit, racer: String, cloth: Color, dark: Color, side: float) -> void:
	var slim := Vector3(0.82, 0.865, 0.86) if RacerLooks.is_woman(racer) else Vector3.ONE
	for ring: Array in [[0.415, 0.092, 0.034], [0.450, 0.082, 0.030], [0.392, 0.104, 0.024]]:
		var path := PackedVector3Array()
		for i in 13:
			var a := TAU * i / 12.0
			path.append(RacerBody.on_chest(racer, slim * Vector3(sin(a) * float(ring[1]), float(ring[0]) - cos(a) * 0.020, -cos(a) * float(ring[1]) * 0.98 + 0.004)))
		var thick := PackedFloat32Array()
		thick.resize(13)
		thick.fill(ring[2])
		kit.strand(path, thick, 0.62, cloth if ring[0] != 0.392 else dark.lerp(cloth, 0.5), HeadKit.MATTE, 7, 0.10, Vector3.UP, 2)
	for k in 2:
		kit.strand([slim * Vector3(side * 0.050, 0.420, 0.090), Vector3(side * (0.110 + k * 0.02), 0.440 - k * 0.05, 0.190), Vector3(side * (0.120 + k * 0.05), 0.400 - k * 0.06, 0.290), Vector3(side * (0.180 + k * 0.03), 0.450 - k * 0.09, 0.370), Vector3(side * (0.170 + k * 0.05), 0.420 - k * 0.10, 0.450)], [0.020, 0.034, 0.036, 0.034, 0.026], 0.16, cloth if k == 0 else dark, HeadKit.MATTE, 6, 0.10, Vector3(0, 0.6, 0.2))
