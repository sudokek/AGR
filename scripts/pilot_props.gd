class_name PilotProps
## What the racers have in their hands in the race hall, and what they sit on. What is held has
## its grip at the origin and stands upright, and what is read shows itself to +z. A seat stands
## on the floor under whoever sits on it, who looks along -z.

## Where the end for the lips is on what is smoked, from the middle of the fist.
const LIPS := Vector3(-0.035, -0.07, -0.01)

static var _lock := Mutex.new()
static var _kept := {}
static var _puff: QuadMesh


static func mesh(id: String) -> ArrayMesh:
	_lock.lock()
	var found: ArrayMesh = _kept.get(id)
	if found == null:
		var kit := PlaceKit.new()
		_draw(kit, id)
		found = kit.mesh()
		_kept[id] = found
	_lock.unlock()
	return found


## A little smoke, for whoever has one.
static func smoke() -> CPUParticles3D:
	if _puff == null:
		_puff = QuadMesh.new()
		_puff.size = Vector2(0.11, 0.11)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.vertex_color_use_as_albedo = true
		var soft := GradientTexture2D.new()
		soft.gradient = Gradient.new()
		soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		soft.width = 32
		soft.height = 32
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		paint.albedo_texture = soft
		paint.albedo_color = Color(0.85, 0.87, 0.9, 0.3)
		_puff.material = paint
	var made := CPUParticles3D.new()
	made.mesh = _puff
	made.amount = 12
	made.lifetime = 2.2
	made.direction = Vector3(0.0, 1.0, -0.4)
	made.spread = 9.0
	made.gravity = Vector3(0.02, 0.06, 0.0)
	made.initial_velocity_min = 0.1
	made.initial_velocity_max = 0.2
	made.scale_amount_min = 0.5
	made.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	made.color_ramp = fade
	made.emitting = false
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


static func _draw(k: PlaceKit, id: String) -> void:
	var up := Vector3.UP
	var o := Vector3.ZERO
	var white := Color("ece8dc")
	var wood := Color("8a5a34")
	var steel := Color("9aa3ad")
	var black := Color("1c1e24")
	var gold := GarageKit.GOLD
	match id:
		# --- Held ---
		"mug":
			k.tube(up * -0.05, up * 0.05, 0.042, 10, white, PlaceKit.SATIN)
			k.tube(up * 0.045, up * 0.052, 0.036, 10, Color("4a2c1c"))
		"beer":
			k.tube(up * -0.09, up * 0.05, 0.032, 8, Color("7a4418"), PlaceKit.SATIN)
			k.tube(up * 0.05, up * 0.13, 0.026, 8, Color("7a4418"), PlaceKit.SATIN, 0.012)
			k.tube(up * -0.05, up * 0.02, 0.033, 8, white)
		"wine":
			# Held by the stem.
			k.tube(up * -0.075, up * -0.068, 0.034, 10, Color("cfe0ea"), PlaceKit.SATIN)
			k.tube(up * -0.07, up * 0.03, 0.0045, 6, Color("cfe0ea"), PlaceKit.SATIN)
			k.turned([Vector2(0.004, 0.028), Vector2(0.036, 0.06), Vector2(0.037, 0.075)], o, 10, Color("7a1226"), PlaceKit.SATIN)
			k.turned([Vector2(0.038, 0.075), Vector2(0.03, 0.125), Vector2(0.027, 0.125), Vector2(0.034, 0.075), Vector2(0.001, 0.074)], o, 10, Color("cfe0ea"), PlaceKit.SATIN)
		"glass":
			k.tube(up * -0.045, up * -0.005, 0.034, 9, Color("d88a2a"), PlaceKit.SATIN)
			k.turned([Vector2(0.036, -0.05), Vector2(0.038, 0.045), Vector2(0.033, 0.045), Vector2(0.031, -0.004)], o, 9, Color("cfe0ea"), PlaceKit.SATIN)
		"whiskey":
			# On its bottom, unlike the rest.
			k.box(up * 0.09, Vector3(0.085, 0.18, 0.06), Color("a8621c"), PlaceKit.SATIN, Basis.IDENTITY, 0.01)
			k.box(up * 0.09, Vector3(0.07, 0.09, 0.064), white)
			k.tube(up * 0.18, up * 0.25, 0.016, 8, Color("a8621c"), PlaceKit.SATIN)
			k.tube(up * 0.25, up * 0.3, 0.018, 8, black, PlaceKit.SATIN)
		"cigarette", "joint", "cigar", "pipe":
			var out := Vector3.RIGHT
			if id == "cigarette":
				k.tube(LIPS, LIPS + out * 0.03, 0.0075, 7, Color("d8904a"))
				k.tube(LIPS + out * 0.03, LIPS + out * 0.105, 0.0075, 7, white)
				k.tube(LIPS + out * 0.105, LIPS + out * 0.113, 0.008, 7, Color("ff7a2a"), PlaceKit.glow(3.0))
			elif id == "joint":
				# Rolled by hand: thicker at the end that burns.
				k.tube(LIPS, LIPS + out * 0.018, 0.005, 7, Color("c8a878"))
				k.tube(LIPS + out * 0.018, LIPS + out * 0.1, 0.0055, 7, Color("e4dcc4"), PlaceKit.MATTE, 0.0115)
				k.tube(LIPS + out * 0.1, LIPS + out * 0.108, 0.0115, 7, Color("ff7a2a"), PlaceKit.glow(2.5), 0.006)
			elif id == "cigar":
				k.tube(LIPS, LIPS + out * 0.12, 0.011, 8, Color("5a3820"), PlaceKit.MATTE)
				k.tube(LIPS + out * 0.03, LIPS + out * 0.045, 0.0118, 8, gold, PlaceKit.METAL)
				k.tube(LIPS + out * 0.12, LIPS + out * 0.128, 0.0105, 8, Color("ff7a2a"), PlaceKit.glow(2.0))
			else:
				# Upright while the hand is at the mouth.
				var way := Vector3(0.0, -0.85, -0.53)
				var foot := LIPS + out * 0.12 - way * 0.02
				k.tube(LIPS, foot, 0.006, 7, black, PlaceKit.SATIN, 0.009)
				k.tube(foot - way * 0.012, foot + way * 0.045, 0.019, 9, wood, PlaceKit.SATIN, 0.022)
				k.tube(foot + way * 0.045, foot + way * 0.047, 0.015, 9, Color("ff7a2a"), PlaceKit.glow(1.6))
		"bowl":
			k.turned([Vector2(0.03, -0.03), Vector2(0.075, 0.035)], o, 10, Color("3f6f8a"), PlaceKit.SATIN)
			k.tube(up * 0.015, up * 0.022, 0.06, 10, Color("c8b878"))
		"sandwich":
			for z: float in [-0.022, 0.022]:
				k.box(Vector3(0, 0.03, z), Vector3(0.13, 0.11, 0.02), Color("d8a860"), PlaceKit.MATTE, Basis.IDENTITY, 0.008)
			k.box(Vector3(0, 0.032, 0), Vector3(0.136, 0.116, 0.024), Color("7ab04a"))
		"light":
			k.tube(Vector3(0, 0, 0.09), Vector3(0, 0, -0.08), 0.019, 8, black, PlaceKit.SATIN)
			k.tube(Vector3(0, 0, -0.08), Vector3(0, 0, -0.12), 0.02, 8, steel, PlaceKit.METAL, 0.032)
			k.tube(Vector3(0, 0, -0.12), Vector3(0, 0, -0.124), 0.027, 8, Color("fff6d8"), PlaceKit.glow(4.0))
		"broom":
			# On its bristles, with the stick up.
			k.box(up * 0.05, Vector3(0.38, 0.1, 0.05), Color("c8a050"))
			k.box(up * 0.115, Vector3(0.4, 0.03, 0.06), Color("2f6ab0"), PlaceKit.SATIN)
			k.tube(up * 0.12, up * 1.45, 0.014, 7, wood, PlaceKit.SATIN)
		"clip", "bill", "photo":
			if id == "clip":
				k.box(Vector3(0, 0, -0.006), Vector3(0.23, 0.3, 0.008), wood, PlaceKit.SATIN)
				k.box(Vector3(0, 0.135, 0.004), Vector3(0.09, 0.03, 0.012), steel, PlaceKit.METAL)
			k.box(o, Vector3(0.2, 0.26, 0.004), white)
			if id == "photo":
				k.box(Vector3(0, 0.02, 0.003), Vector3(0.17, 0.17, 0.002), Color("e8b030"))
				k.box(Vector3(0, 0.0, 0.004), Vector3(0.07, 0.12, 0.002), black)
			else:
				for i in 6:
					k.box(Vector3(-0.02, 0.09 - i * 0.032, 0.003), Vector3(0.13, 0.005, 0.002), Color("5a5f6a"))
				k.box(Vector3(0.05, -0.105, 0.003), Vector3(0.07, 0.014, 0.002), Color("c83a30"))
		"phone":
			k.box(o, Vector3(0.075, 0.15, 0.01), black, PlaceKit.SATIN)
			k.box(Vector3(0, 0, 0.006), Vector3(0.066, 0.135, 0.002), Color("8ad0ff"), PlaceKit.glow(1.1))
		"notebook", "sketch", "book", "list":
			var cover: Color = {"notebook": Color("c8a030"), "sketch": Color("2a2c33"), "book": Color("7a3040"), "list": black}[id]
			k.box(Vector3(0, 0, -0.008), Vector3(0.27, 0.19, 0.012), cover, PlaceKit.SATIN)
			for side: float in [-1.0, 1.0]:
				k.box(Vector3(side * 0.065, 0, 0.004), Vector3(0.12, 0.175, 0.01), white, PlaceKit.MATTE, Basis(up, -side * 0.08))
				for i in 5:
					k.box(Vector3(side * 0.065, 0.06 - i * 0.026, 0.011), Vector3(0.085, 0.005, 0.002), Color("b03040") if id == "list" and i < 3 else Color("5a5f6a"))
		"card":
			k.box(o, Vector3(0.1, 0.06, 0.004), white)
			k.box(Vector3(0, 0, 0.003), Vector3(0.07, 0.012, 0.002), black)
		"deck":
			for i in 4:
				k.box(Vector3((i - 1.5) * 0.024, 0.04, 0.004 * i), Vector3(0.07, 0.115, 0.004), [Color("6a3a9a"), Color("4a2a78")][i % 2], PlaceKit.MATTE, Basis(Vector3.BACK, (1.5 - i) * 0.17))
		"watch":
			k.tube(Vector3(0, 0.03, -0.012), Vector3(0, 0.03, 0.012), 0.055, 12, gold, PlaceKit.METAL)
			k.tube(Vector3(0, 0.03, 0.012), Vector3(0, 0.03, 0.015), 0.045, 12, white)
			k.bar(Vector3(0, 0.03, 0.018), Vector3(0, 0.065, 0.018), 0.006, black)
			k.bar(Vector3(0, 0.03, 0.018), Vector3(0.025, 0.03, 0.018), 0.006, black)
			k.cable(Vector3(0, -0.02, 0), Vector3(0.1, -0.1, 0.03), 0.04, 0.006, gold, 5)
		"coin":
			k.tube(Vector3(0, 0, -0.005), Vector3(0, 0, 0.005), 0.035, 12, gold, PlaceKit.METAL)
		"keys":
			k.ring(up * 0.02, 0.055, 0.012, steel, PlaceKit.METAL, 14, 0.0, TAU, 0.01)
			for i in 5:
				k.box(Vector3((i - 2) * 0.022, -0.06, 0.02), Vector3(0.01, 0.11, 0.006), gold if i % 2 else steel, PlaceKit.METAL, Basis(Vector3.BACK, (i - 2) * 0.16))
		"apple":
			k.turned([Vector2(0.015, -0.035), Vector2(0.042, 0.0), Vector2(0.036, 0.03), Vector2(0.001, 0.034)], o, 8, Color("c83a30"), PlaceKit.SATIN)
		"bandage":
			k.tube(Vector3(-0.045, 0.02, 0), Vector3(0.045, 0.02, 0), 0.05, 10, white)
			k.box(Vector3(0, -0.08, 0.045), Vector3(0.085, 0.16, 0.004), white)
		"rope":
			for i in 3:
				k.ring(Vector3(0, -0.06, i * 0.02), 0.1 - i * 0.01, 0.02, Color("c8a86a"), PlaceKit.MATTE, 14, 0.0, TAU, 0.02)
			k.cable(Vector3(0.09, -0.05, 0), Vector3(0.16, -0.32, 0.05), 0.04, 0.018, Color("c8a86a"), 5)
		"chain":
			for i in 7:
				k.box(up * (0.06 - i * 0.055), Vector3(0.05, 0.06, 0.014) if i % 2 else Vector3(0.014, 0.06, 0.05), GarageKit.IRON, PlaceKit.METAL)
		"pad":
			k.box(o, Vector3(0.17, 0.07, 0.035), black, PlaceKit.SATIN, Basis.IDENTITY, 0.01)
			for i in 3:
				k.box(Vector3(0.045 + 0.02 * (i % 2), 0.015 - 0.015 * i, 0.02), Vector3(0.012, 0.012, 0.006), [Color("ff6a50"), Color("6ad88a"), Color("6aa0f0")][i], PlaceKit.glow(1.5))
		"weight":
			k.bar(Vector3(-0.11, 0, 0), Vector3(0.11, 0, 0), 0.03, steel, PlaceKit.METAL)
			for side: float in [-1.0, 1.0]:
				k.tube(Vector3(side * 0.07, 0, 0), Vector3(side * 0.14, 0, 0), 0.07, 10, GarageKit.IRON, PlaceKit.SATIN)
		# --- To sit and lie on, and what stands beside them ---
		"crate": k.box(Vector3(0, 0.225, 0.08), Vector3(0.62, 0.45, 0.55), GarageKit.AMBER, PlaceKit.MATTE, Basis.IDENTITY, 0.03)
		"crates":
			k.box(Vector3(0, 0.225, 0.08), Vector3(0.62, 0.45, 0.55), GarageKit.AMBER, PlaceKit.MATTE, Basis.IDENTITY, 0.03)
			k.box(Vector3(0.52, 0.18, 0.05), Vector3(0.36, 0.36, 0.36), wood, PlaceKit.MATTE, Basis.IDENTITY, 0.02)
		"barrel": k.turned([Vector2(0.24, 0.0), Vector2(0.3, 0.22), Vector2(0.25, 0.44), Vector2(0.001, 0.45)], Vector3(0, 0, 0.08), 12, wood, PlaceKit.SATIN)
		"stool":
			k.tube(up * 0.4, up * 0.45, 0.2, 12, GarageKit.DARK, PlaceKit.SATIN)
			k.tube(o, up * 0.4, 0.035, 8, steel, PlaceKit.METAL)
			k.tube(o, up * 0.03, 0.2, 12, steel, PlaceKit.METAL)
		"tire":
			for y: float in [0.11, 0.33]:
				k.tube(Vector3(0, y - 0.1, 0.17), Vector3(0, y + 0.1, 0.17), 0.36, 14, black, PlaceKit.MATTE)
			k.tube(Vector3(0, 0.43, 0.17), Vector3(0, 0.45, 0.17), 0.34, 14, GarageKit.STEEL)
		"case":
			k.box(Vector3(0, 0.225, 0.08), Vector3(0.75, 0.45, 0.45), white, PlaceKit.SATIN, Basis.IDENTITY, 0.03)
			k.box(Vector3(0, 0.24, -0.15), Vector3(0.24, 0.08, 0.02), Color("d8302a"))
			k.box(Vector3(0, 0.24, -0.15), Vector3(0.08, 0.24, 0.021), Color("d8302a"))
		"chair":
			# A long padded one, as the teams have in their quarters.
			var pad := Color("2b2e37")
			var seam := Color("c8ccd6")
			var back := Basis(Vector3.RIGHT, 0.74)
			var low := Vector3(0, 0.33, 0.22)
			k.box(Vector3(0, 0.3, -0.05), Vector3(0.62, 0.14, 0.62), pad, PlaceKit.SATIN, Basis.IDENTITY, 0.035)
			k.box(Vector3(0, 0.3, -0.72), Vector3(0.58, 0.13, 0.68), pad, PlaceKit.SATIN, Basis.IDENTITY, 0.035)
			k.box(low + back * Vector3(0, 0.32, 0.0), Vector3(0.62, 0.72, 0.13), pad, PlaceKit.SATIN, back, 0.035)
			k.box(low + back * Vector3(0, 0.62, -0.06), Vector3(0.4, 0.16, 0.08), seam, PlaceKit.SATIN, back, 0.03)
			k.box(Vector3(0, 0.215, -0.35), Vector3(0.5, 0.04, 1.3), steel, PlaceKit.METAL)
			for z: float in [-0.85, 0.15]:
				k.box(Vector3(0, 0.1, z), Vector3(0.05, 0.2, 0.05), steel, PlaceKit.METAL)
				k.box(Vector3(0, 0.015, z), Vector3(0.62, 0.03, 0.07), steel, PlaceKit.METAL)
		"mat":
			k.box(Vector3(0, 0.02, 0), Vector3(0.75, 0.04, 1.9), Color("4a6a8a"))
			k.box(Vector3(0, 0.06, 0.74), Vector3(0.44, 0.05, 0.28), white, PlaceKit.MATTE, Basis.IDENTITY, 0.02)
		"rug": k.box(Vector3(0, 0.01, 0), Vector3(1.0, 0.02, 0.9), Color("8a3a4a"))
