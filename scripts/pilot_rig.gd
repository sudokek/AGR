class_name PilotRig
extends Skeleton3D
## The bones of somebody in person, with the pieces of PilotBody on them as one skin, so that
## knees, elbows, backs and fingers bend like those of people.
##
## At rest they stand straight with their arms hanging down, and no bone is turned: every limb
## points along -y and everything looks along -z, as in PilotBody. So the turn of a bone is always
## how far it is from that, whoever it is, and a move fits every body, see PilotMoves.

enum Bone { HIPS, SPINE, CHEST, UPPER_CHEST, NECK, HEAD,
	SHOULDER_L, ARM_L, FOREARM_L, HAND_L, THUMB_L, THUMB_TIP_L, FINGERS_L, FINGERS_TIP_L, OUTER_L, OUTER_TIP_L,
	SHOULDER_R, ARM_R, FOREARM_R, HAND_R, THUMB_R, THUMB_TIP_R, FINGERS_R, FINGERS_TIP_R, OUTER_R, OUTER_TIP_R,
	THIGH_L, SHIN_L, FOOT_L, TOES_L, THIGH_R, SHIN_R, FOOT_R, TOES_R }
const COUNT := 34
## How many bones there are from one of the left arm to the same one of the right, and for legs.
const ARM := 10
const LEG := 4
const NAMES: Array[String] = ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftThumbProximal", "LeftThumbDistal", "LeftIndexProximal", "LeftIndexDistal", "LeftRingProximal", "LeftRingDistal",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "RightThumbProximal", "RightThumbDistal", "RightIndexProximal", "RightIndexDistal", "RightRingProximal", "RightRingDistal",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes", "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes"]
const PARENTS: Array[int] = [-1, 0, 1, 2, 3, 4,
	3, 6, 7, 8, 9, 10, 9, 12, 9, 14,
	3, 16, 17, 18, 19, 20, 19, 22, 19, 24,
	0, 26, 27, 28, 0, 30, 31, 32]
## Where the ball of the foot is ahead of the ankle, on a man (m).
const BALL := 0.115
## The pieces that make up the skin, and the bone in whose place each of them is made.
const ON := {
	PilotBody.Piece.HIPS: Bone.HIPS, PilotBody.Piece.CHEST: Bone.SPINE,
	PilotBody.Piece.ARM_L: Bone.ARM_L, PilotBody.Piece.ARM_R: Bone.ARM_R, PilotBody.Piece.FOREARM_L: Bone.FOREARM_L, PilotBody.Piece.FOREARM_R: Bone.FOREARM_R,
	PilotBody.Piece.THIGH_L: Bone.THIGH_L, PilotBody.Piece.THIGH_R: Bone.THIGH_R, PilotBody.Piece.SHIN_L: Bone.SHIN_L, PilotBody.Piece.SHIN_R: Bone.SHIN_R,
	PilotBody.Piece.BOOT_L: Bone.FOOT_L, PilotBody.Piece.BOOT_R: Bone.FOOT_R, PilotBody.Piece.OPEN_L: Bone.HAND_L, PilotBody.Piece.OPEN_R: Bone.HAND_R,
}

static var _lock := Mutex.new()
## Which bones move each corner, by body and dress, and the finished skins by what they wear.
static var _holds := {}
static var _skins := {}

var bones := PilotBody.bones(false)
## Where each joint is at rest, in the space of the body.
var rest := PackedVector3Array()
var _skin := MeshInstance3D.new()
var _neck := MeshInstance3D.new()


func _init() -> void:
	for one in [_skin, _neck]:
		one.material_override = GarageKit.paint()
		add_child(one)
		one.skeleton = NodePath("..")
	for i in COUNT:
		add_bone(NAMES[i])
		if PARENTS[i] >= 0:
			set_bone_parent(i, PARENTS[i])


## Puts somebody else's body on the bones. `skins` is what dressed() gave.
func wear(body: PilotBody.Bones, skins: Array) -> void:
	bones = body
	rest = joints(body)
	var binds := Skin.new()
	for i in COUNT:
		var parent := PARENTS[i]
		set_bone_rest(i, Transform3D(Basis.IDENTITY, rest[i] - (rest[parent] if parent >= 0 else Vector3.ZERO)))
		set_bone_pose_position(i, rest[i] - (rest[parent] if parent >= 0 else Vector3.ZERO))
		binds.add_bind(i, Transform3D(Basis.IDENTITY, -rest[i]))
	_skin.mesh = skins[0]
	_skin.skin = binds
	_neck.skin = binds
	_skins_of_neck = [skins[1], skins[2]]
	cover_neck(false)


var _skins_of_neck: Array = []


## A helmet has its own neck under it.
func cover_neck(covered: bool) -> void:
	_neck.mesh = _skins_of_neck[1 if covered else 0]


## Where the joints of a body are while it stands straight.
static func joints(body: PilotBody.Bones) -> PackedVector3Array:
	var at := PackedVector3Array()
	at.resize(COUNT)
	var hips := Vector3(0.0, body.hip, 0.0)
	var waist := hips + Vector3(0.0, body.waist, 0.0)
	at[Bone.HIPS] = hips
	at[Bone.SPINE] = waist
	at[Bone.CHEST] = waist + Vector3(0.0, body.neck.y * 0.33, 0.0)
	at[Bone.UPPER_CHEST] = waist + Vector3(0.0, body.neck.y * 0.62, 0.0)
	at[Bone.NECK] = waist + body.neck
	at[Bone.HEAD] = at[Bone.NECK] + Vector3(0.0, body.throat, 0.0)
	var s := body.hand
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var arm := side * ARM
		at[Bone.SHOULDER_L + arm] = waist + Vector3(out * 0.03, body.shoulder.y + 0.01, -0.02)
		at[Bone.ARM_L + arm] = waist + body.shoulder * Vector3(out, 1.0, 1.0)
		at[Bone.FOREARM_L + arm] = at[Bone.ARM_L + arm] + Vector3(0.0, -body.arm, 0.0)
		var wrist := at[Bone.FOREARM_L + arm] + Vector3(0.0, -body.forearm, 0.0)
		at[Bone.HAND_L + arm] = wrist
		at[Bone.THUMB_L + arm] = wrist + Vector3(out * -0.006, -0.028, -0.032) * s
		at[Bone.THUMB_TIP_L + arm] = wrist + Vector3(out * -0.016, -0.06, -0.056) * s
		at[Bone.FINGERS_L + arm] = wrist + Vector3(out * 0.002, -0.088, -0.022) * s
		at[Bone.FINGERS_TIP_L + arm] = wrist + Vector3(out * 0.002, -0.1265, -0.022) * s
		at[Bone.OUTER_L + arm] = wrist + Vector3(out * 0.002, -0.088, 0.021) * s
		at[Bone.OUTER_TIP_L + arm] = wrist + Vector3(out * 0.002, -0.123, 0.021) * s
		var leg := side * LEG
		at[Bone.THIGH_L + leg] = hips + Vector3(out * body.hip_side, 0.0, 0.0)
		at[Bone.SHIN_L + leg] = at[Bone.THIGH_L + leg] + Vector3(0.0, -body.thigh, 0.0)
		at[Bone.FOOT_L + leg] = at[Bone.SHIN_L + leg] + Vector3(0.0, -body.shin, 0.0)
		at[Bone.TOES_L + leg] = at[Bone.FOOT_L + leg] + Vector3(0.0, 0.025 - body.ankle, -BALL * (0.86 if body.woman else 1.0))
	return at


# --- The skin ---

## Somebody's body in these colors (see PilotBody.Tone) as one skin, then their neck, bare and
## under a helmet. Slow the first time, on any thread.
static func dressed(woman: bool, crew: bool, tones: PackedColorArray) -> Array:
	var id := "%s %s" % [woman, crew]
	var whole := id
	for tone in tones:
		whole += " " + tone.to_html(false)
	PilotBody.make_ahead()
	_lock.lock()
	if not _skins.has(whole):
		var shapes: Array = PilotBody._shapes(woman, crew)
		var at := joints(PilotBody.bones(woman))
		if not _holds.has(id):
			_holds[id] = [_held(shapes, ON.keys(), PilotBody.bones(woman)), _held(shapes, [PilotBody.Piece.NECK], PilotBody.bones(woman))]
		var made := []
		for pieces: Array in [ON.keys(), [PilotBody.Piece.NECK], [PilotBody.Piece.COVERED_NECK]]:
			made.append(_sewn(shapes, pieces, at, _holds[id][mini(made.size(), 1)], tones))
		_skins[whole] = made
	_lock.unlock()
	return _skins[whole]


## The same for one of the racers, out of the pieces RacerBody has made for them in their colors.
static func racer(pieces: Array[ArrayMesh], body: PilotBody.Bones) -> Array:
	var shapes := pieces.map(func(piece: ArrayMesh) -> Array: return piece.surface_get_arrays(0))
	var at := joints(body)
	var made := []
	for some: Array in [ON.keys(), [PilotBody.Piece.NECK], [PilotBody.Piece.COVERED_NECK]]:
		made.append(_sewn(shapes, some, at, _held(shapes, some, body), []))
	return made


static func _place(piece: int) -> int:
	return ON.get(piece, Bone.NECK)


static func _sewn(shapes: Array, pieces: Array, at: PackedVector3Array, holds: Array, tones: PackedColorArray) -> ArrayMesh:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var numbers := PackedColorArray()
	var looks := PackedVector2Array()
	for piece: int in pieces:
		var arrays: Array = shapes[piece]
		points.append_array(Transform3D(Basis.IDENTITY, at[_place(piece)]) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		ways.append_array(arrays[Mesh.ARRAY_NORMAL])
		numbers.append_array(arrays[Mesh.ARRAY_COLOR])
		looks.append_array(arrays[Mesh.ARRAY_TEX_UV])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = ways
	all[Mesh.ARRAY_COLOR] = PilotBody.colored(numbers, tones) if not tones.is_empty() else numbers
	all[Mesh.ARRAY_TEX_UV] = looks
	all[Mesh.ARRAY_BONES] = holds[0]
	all[Mesh.ARRAY_WEIGHTS] = holds[1]
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return made


## The four bones that move each corner of these pieces, and how much each of them does.
static func _held(shapes: Array, pieces: Array, body: PilotBody.Bones) -> Array:
	var bones := PackedInt32Array()
	var shares := PackedFloat32Array()
	for piece: int in pieces:
		var points: PackedVector3Array = shapes[piece][Mesh.ARRAY_VERTEX]
		var n := 0
		for point in points:
			var by := _by(piece, point, n, body)
			n += 1
			for i in 4:
				bones.append(int(by[i * 2]) if i * 2 < by.size() else 0)
				shares.append(by[i * 2 + 1] if i * 2 < by.size() else 0.0)
	return [bones, shares]


## What moves a corner of a piece, by where it is on it: a bone, its share, and so on.
static func _by(piece: int, at: Vector3, number: int, body: PilotBody.Bones) -> PackedFloat32Array:
	const P := PilotBody.Piece
	# Of a pair, the left one comes first.
	var right := 1 if piece in [P.ARM_R, P.FOREARM_R, P.THIGH_R, P.SHIN_R, P.BOOT_R, P.OPEN_R] else 0
	var arm := right * ARM
	var leg := right * LEG
	match piece:
		P.HIPS:
			var up := smoothstep(0.05, body.waist + 0.06, at.y) * 0.5
			var down := smoothstep(0.03, -0.09, at.y) * 0.45 * smoothstep(0.02, 0.08, absf(at.x))
			return [Bone.HIPS, 1.0 - up - down, Bone.SPINE, up, Bone.THIGH_L if at.x < 0.0 else Bone.THIGH_R, down]
		P.CHEST:
			var high := at.y / body.neck.y
			if high < 0.1:
				var low := 0.5 * smoothstep(0.1, -0.12, high)
				return [Bone.HIPS, low, Bone.SPINE, 1.0 - low]
			if high < 0.5:
				var t := smoothstep(0.1, 0.5, high)
				return [Bone.SPINE, 1.0 - t, Bone.CHEST, t]
			var t := smoothstep(0.5, 0.85, high)
			var side := smoothstep(0.5, 0.95, absf(at.x) / body.shoulder.x) * smoothstep(0.55, 0.85, high) * 0.6
			return [Bone.CHEST, (1.0 - t) * (1.0 - side), Bone.UPPER_CHEST, t * (1.0 - side), Bone.SHOULDER_L if at.x < 0.0 else Bone.SHOULDER_R, side]
		P.NECK, P.COVERED_NECK:
			var up := smoothstep(0.0, body.throat + 0.03, at.y) * 0.6
			var down := smoothstep(0.01, -0.05, at.y) * 0.7
			return [Bone.NECK, 1.0 - up - down, Bone.HEAD, up, Bone.UPPER_CHEST, down]
		P.ARM_L, P.ARM_R:
			var over := smoothstep(-0.07, 0.06, at.y) * 0.4
			var low := smoothstep(-body.arm + 0.075, -body.arm, at.y) * 0.5
			return [Bone.ARM_L + arm, 1.0 - over - low, Bone.SHOULDER_L + arm, over, Bone.FOREARM_L + arm, low]
		P.FOREARM_L, P.FOREARM_R:
			var up := smoothstep(-0.075, 0.0, at.y) * 0.5
			return [Bone.FOREARM_L + arm, 1.0 - up, Bone.ARM_L + arm, up]
		P.THIGH_L, P.THIGH_R:
			var over := smoothstep(-0.06, 0.12, at.y) * 0.5
			var low := smoothstep(-body.thigh + 0.1, -body.thigh, at.y) * 0.5
			return [Bone.THIGH_L + leg, 1.0 - over - low, Bone.HIPS, over, Bone.SHIN_L + leg, low]
		P.SHIN_L, P.SHIN_R:
			var up := smoothstep(-0.1, 0.0, at.y) * 0.5
			return [Bone.SHIN_L + leg, 1.0 - up, Bone.THIGH_L + leg, up]
		P.BOOT_L, P.BOOT_R:
			var s := 0.86 if body.woman else 1.0
			var toes := smoothstep(-0.1 * s, -0.14 * s, at.z)
			var up := smoothstep(0.0, 0.16, at.y) * 0.8
			return [Bone.FOOT_L + leg, 1.0 - toes - up, Bone.TOES_L + leg, toes, Bone.SHIN_L + leg, up]
	# The hand was made one bar after another, see PilotBody._open_hand().
	return [Bone.HAND_L + arm + PilotBody.open_hand_part(number), 1.0]
