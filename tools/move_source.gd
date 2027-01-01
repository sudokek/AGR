class_name MoveSource
extends RefCounted
## Somebody's recorded or animated moves, out of a .glb or a .bvh file, as turns of the bones of a
## PilotRig. Only tools/make_moves.gd uses it: the game has the result, data/moves.res.
##
## Both kinds of files have a pose with the arms straight out to the sides. How far each bone is
## turned from that is what counts, so it doesn't matter how long or how turned the bones of
## the other skeleton are.

const B := PilotRig.Bone
const FACE := Quaternion(0.0, 1.0, 0.0, 0.0)
## Which joint moves which of our bones, those of the left side and the middle. The right ones have the
## same names with another end or start.
const GLB := {B.HIPS: "pelvis", B.SPINE: "spine_01", B.CHEST: "spine_02", B.UPPER_CHEST: "spine_03", B.NECK: "neck_01", B.HEAD: "head",
	B.SHOULDER_L: "clavicle", B.ARM_L: "upperarm", B.FOREARM_L: "lowerarm", B.HAND_L: "hand", B.THUMB_L: "thumb_01", B.THUMB_TIP_L: "thumb_02",
	B.FINGERS_L: "middle_01", B.FINGERS_TIP_L: "middle_02", B.OUTER_L: "ring_01", B.OUTER_TIP_L: "ring_02",
	B.THIGH_L: "thigh", B.SHIN_L: "calf", B.FOOT_L: "foot", B.TOES_L: "ball"}
const BVH := {B.HIPS: "Hips", B.SPINE: "Chest", B.CHEST: "Chest3", B.UPPER_CHEST: "Chest4", B.NECK: "Neck", B.HEAD: "Head",
	B.SHOULDER_L: "Collar", B.ARM_L: "Shoulder", B.FOREARM_L: "Elbow", B.HAND_L: "Wrist", B.THIGH_L: "Hip", B.SHIN_L: "Knee", B.FOOT_L: "Ankle", B.TOES_L: "Toe"}
## The bones whose direction counts, and the one it goes to.
const TO := {B.ARM_L: B.FOREARM_L, B.FOREARM_L: B.HAND_L, B.FINGERS_L: B.FINGERS_TIP_L, B.OUTER_L: B.OUTER_TIP_L, B.THIGH_L: B.SHIN_L, B.SHIN_L: B.FOOT_L}

var names: Array[String] = []
var parents: PackedInt32Array = []
## The joint for each of our bones, or -1.
var joint := PackedInt32Array()
## What turns a joint's turn into that of our bone.
var _off: Array[Quaternion] = []
var _rest_at := PackedVector3Array()
var _rest_turn: Array[Quaternion] = []
## Where the joints are in the pose with the arms out, and how long the legs are and how high the ankles.
var _bind_at := PackedVector3Array()
var _bind_turn: Array[Quaternion] = []
var leg := 1.0
var ankle := 0.1
## The joints now.
var at := PackedVector3Array()
var turn: Array[Quaternion] = []

# A .glb
var _clips := {}
var _bytes := PackedByteArray()
var _json := {}
# A .bvh
var frames := 0
var _values := PackedFloat32Array()
var _wide := 0
var _orders: Array[PackedStringArray] = []


# --- Files ---

static func from_glb(path: String, bind := "") -> MoveSource:
	var made := MoveSource.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	var long := bytes.decode_u32(12)
	made._json = JSON.parse_string(bytes.slice(20, 20 + long).get_string_from_utf8())
	made._bytes = made._unpacked(bytes.slice(28 + long))
	var nodes: Array = made._json.nodes
	var parent := PackedInt32Array()
	parent.resize(nodes.size())
	parent.fill(-1)
	for i in nodes.size():
		for child: float in nodes[i].get("children", []):
			parent[int(child)] = i
	made.parents = parent
	for node: Dictionary in nodes:
		made.names.append(str(node.get("name", "")).to_lower())
		var spot: Array = node.get("translation", [0, 0, 0])
		var way: Array = node.get("rotation", [0, 0, 0, 1])
		made._rest_at.append(Vector3(spot[0], spot[1], spot[2]))
		made._rest_turn.append(Quaternion(way[0], way[1], way[2], way[3]))
	for clip: Dictionary in made._json.get("animations", []):
		made._clips[str(clip.name)] = clip
	var other := from_glb(bind) if bind else null
	made._find(GLB, "_l", "_r", false)
	if other:
		# The same skeleton in another file, which has the right pose.
		for i in made.names.size():
			var k := other.names.find(made.names[i])
			if k >= 0:
				made._rest_at[i] = other._rest_at[k]
				made._bind_at[i] = other._bind_at[k]
				made._bind_turn[i] = other._bind_turn[k]
		made._measure()
	return made


static func from_bvh(path: String) -> MoveSource:
	var made := MoveSource.new()
	var lines := FileAccess.get_file_as_string(path).split("\n", false)
	var open: Array[int] = []
	var n := 0
	while not lines[n].begins_with("MOTION"):
		var words := lines[n].strip_edges().split(" ", false)
		match words[0]:
			"ROOT", "JOINT":
				made.parents.append(open.back() if open else -1)
				made.names.append(words[1])
				open.append(made.names.size() - 1)
			"End":
				# The end of a limb, which has no name and isn't turned.
				made.parents.append(open.back())
				made.names.append("end")
				made._orders.append(PackedStringArray())
				open.append(made.names.size() - 1)
			"OFFSET":
				made._rest_at.append(Vector3(float(words[1]), float(words[2]), float(words[3])) * 0.01)
				made._rest_turn.append(Quaternion.IDENTITY)
			"CHANNELS":
				made._orders.append(words.slice(2))
			"}":
				open.pop_back()
		n += 1
	made.frames = int(lines[n + 1].split(":")[1])
	for k in range(n + 3, n + 3 + made.frames):
		for value in lines[k].strip_edges().split_floats(" ", false):
			made._values.append(value)
	made._wide = made._values.size() / made.frames
	made._find(BVH, "Left", "Right", true)
	# How high an ankle is over the floor, from all the feet that stand on it.
	var highs := PackedFloat32Array()
	for k in range(0, made.frames, 12):
		made.pose(k)
		highs.append(minf(made.bone_at(B.FOOT_L).y, made.bone_at(B.FOOT_R).y))
	highs.sort()
	made.ankle = highs[highs.size() / 4]
	return made


func _find(table: Dictionary, left: String, right: String, ahead: bool) -> void:
	joint.resize(PilotRig.COUNT)
	joint.fill(-1)
	for bone: int in table:
		var what: String = table[bone]
		if bone < B.SHOULDER_L:
			joint[bone] = names.find(what)
			continue
		joint[bone] = names.find(left + what if ahead else what + left)
		joint[bone + (PilotRig.LEG if bone >= B.THIGH_L else PilotRig.ARM)] = names.find(right + what if ahead else what + right)
	_reset()
	_solve()
	_bind_at = at.duplicate()
	_bind_turn = turn.duplicate()
	_measure()


func _reset() -> void:
	_now_at = _rest_at.duplicate()
	_now_turn = _rest_turn.duplicate()


## Both pictures have the same pose, so what is left is how our bones are turned in it.
func _measure() -> void:
	_off.resize(PilotRig.COUNT)
	for bone in PilotRig.COUNT:
		_off[bone] = Quaternion.IDENTITY
		if joint[bone] < 0:
			continue
		var side := 0 if bone < B.SHOULDER_R or bone >= B.THIGH_L and bone < B.THIGH_R else 1
		var first := bone if side == 0 else bone - (PilotRig.LEG if bone >= B.THIGH_L else PilotRig.ARM)
		var own := Quaternion.IDENTITY
		if first >= B.ARM_L and first <= B.OUTER_TIP_L:
			own = Quaternion(Vector3.BACK, PI * 0.5 if side else -PI * 0.5)
		if TO.has(first):
			var next: int = TO[first] + bone - first
			if joint[next] >= 0:
				var way := (FACE * (_bind_at[joint[next]] - _bind_at[joint[bone]])).normalized()
				own = Quaternion(own * Vector3.DOWN, way) * own
		_off[bone] = (FACE * _bind_turn[joint[bone]]).inverse() * own
	var thigh := _bind_at[joint[B.THIGH_L]]
	var knee := _bind_at[joint[B.SHIN_L]]
	var foot := _bind_at[joint[B.FOOT_L]]
	leg = thigh.distance_to(knee) + knee.distance_to(foot)
	ankle = foot.y


# --- Poses ---

var _now_at := PackedVector3Array()
var _now_turn: Array[Quaternion] = []


func _solve() -> void:
	at.resize(names.size())
	turn.resize(names.size())
	for i in _order_of():
		var p := parents[i]
		if p < 0:
			at[i] = _now_at[i]
			turn[i] = _now_turn[i]
		else:
			at[i] = at[p] + turn[p] * _now_at[i]
			turn[i] = (turn[p] * _now_turn[i]).normalized()


var _order := PackedInt32Array()


## Parents before their children.
func _order_of() -> PackedInt32Array:
	if _order.is_empty():
		var done := {-1: true}
		while _order.size() < names.size():
			for i in names.size():
				if not done.has(i) and done.has(parents[i]):
					done[i] = true
					_order.append(i)
	return _order


func clips() -> Array:
	return _clips.keys()


var _last := ""
var _tracks: Array[Dictionary] = []


func long(clip: String) -> float:
	_open(clip)
	var most := 0.0
	for track in _tracks:
		most = maxf(most, track.times[-1])
	return most


func _open(clip: String) -> void:
	if clip == _last:
		return
	_last = clip
	_tracks.clear()
	for channel: Dictionary in _clips[clip].channels:
		if channel.target.path == "scale":
			continue
		var sampler: Dictionary = _clips[clip].samplers[int(channel.sampler)]
		_tracks.append({"node": int(channel.target.node), "turn": channel.target.path == "rotation", "times": _floats(sampler.input), "values": _floats(sampler.output), "steps": sampler.get("interpolation", "LINEAR") == "STEP"})


func _floats(accessor: int) -> PackedFloat32Array:
	var what: Dictionary = _json.accessors[accessor]
	var view: Dictionary = _json.bufferViews[int(what.bufferView)]
	var from := int(view.get("byteOffset", 0)) + int(what.get("byteOffset", 0))
	var each: int = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[what.type]
	if int(what.componentType) == 5126:
		return _bytes.slice(from, from + int(what.count) * each * 4).to_float32_array()
	# Whole numbers in place of turns.
	var found := PackedFloat32Array()
	for i in int(what.count) * each:
		found.append(_bytes.decode_s16(from + i * 2) / 32767.0)
	return found


## The numbers of a .glb whose buffers are packed with EXT_meshopt_compression, as those of
## Mesh2Motion are, or just the same if they aren't.
func _unpacked(bytes: PackedByteArray) -> PackedByteArray:
	var made := PackedByteArray()
	for view: Dictionary in _json.bufferViews:
		var how: Dictionary = view.get("extensions", {}).get("EXT_meshopt_compression", {})
		if how.is_empty():
			return bytes
		var from := int(how.get("byteOffset", 0))
		var one := _vertices(bytes.slice(from, from + int(how.byteLength)), int(how.count), int(how.byteStride))
		match how.get("filter", "NONE"):
			"QUATERNION": _turns_back(one)
			"EXPONENTIAL":
				# A whole number, and how often it is doubled or halved.
				for i in range(0, one.size(), 4):
					var number := one.decode_s32(i)
					var part := number & 0xffffff
					one.encode_float(i, (part - 0x1000000 if part & 0x800000 else part) * pow(2.0, one.decode_s8(i + 3)))
			"NONE": pass
			_: push_error("Unknown filter: " + str(how.filter))
		var to := int(view.get("byteOffset", 0))
		if made.size() < to + one.size():
			made.resize(to + one.size())
		for i in one.size():
			made[to + i] = one[i]
	return made


## Blocks of up to 256 rows, byte by byte of a row, each as its difference from the row before.
static func _vertices(data: PackedByteArray, count: int, stride: int) -> PackedByteArray:
	assert(data[0] == 0xa0)
	var made := PackedByteArray()
	made.resize(count * stride)
	var last := data.slice(data.size() - stride)
	var most := mini((8192 / stride) & ~15, 256)
	var at := 1
	var row := 0
	while row < count:
		var rows := mini(most, count - row)
		var groups := (rows + 15) / 16
		for k in stride:
			var head := at
			at += (groups + 3) / 4
			var value := last[k]
			for group in groups:
				var kind := (data[head + group / 4] >> (group % 4 * 2)) & 3
				var bits: int = [0, 2, 4, 8][kind]
				var more := at + bits * 2
				for i in 16:
					var code := 0
					if bits == 8:
						code = data[at + i]
					elif bits:
						var each := 8 / bits
						code = (data[at + i / each] >> (8 - bits * (i % each + 1))) & ((1 << bits) - 1)
						if code == (1 << bits) - 1:
							code = data[more]
							more += 1
					if group * 16 + i < rows:
						value = (value + (-(code & 1) ^ (code >> 1))) & 255
						made[(row + group * 16 + i) * stride + k] = value
				at = more if bits < 8 else at + 16
			last[k] = value
		row += rows
	return made


## Turns are kept as their three smaller numbers, and which one is missing.
static func _turns_back(bytes: PackedByteArray) -> void:
	for i in range(0, bytes.size(), 8):
		var kind := bytes.decode_s16(i + 6)
		var one := sqrt(0.5) / float(kind | 3)
		var three := Vector3(bytes.decode_s16(i), bytes.decode_s16(i + 2), bytes.decode_s16(i + 4)) * one
		var all: Array[float] = [three.x, three.y, three.z, sqrt(maxf(1.0 - three.length_squared(), 0.0))]
		for k in 4:
			bytes.encode_s16(i + ((kind & 3) + 1 + k) % 4 * 2, roundi(all[k] * 32767.0))


## Takes the pose at a time of a clip (s), or at a frame of a .bvh.
func pose(time: float, clip := "") -> void:
	if _json:
		_open(clip)
		_reset()
		for track in _tracks:
			var times: PackedFloat32Array = track.times
			var values: PackedFloat32Array = track.values
			var k := clampi(times.bsearch(time) - 1, 0, maxi(times.size() - 2, 0))
			var next := mini(k + 1, times.size() - 1)
			var t := 0.0 if next == k else clampf((time - times[k]) / maxf(times[next] - times[k], 0.0001), 0.0, 1.0)
			if track.steps:
				t = floorf(t)
			if track.turn:
				var a := Quaternion(values[k * 4], values[k * 4 + 1], values[k * 4 + 2], values[k * 4 + 3]).normalized()
				var b := Quaternion(values[next * 4], values[next * 4 + 1], values[next * 4 + 2], values[next * 4 + 3]).normalized()
				_now_turn[track.node] = a.slerp(b, t)
			else:
				_now_at[track.node] = Vector3(values[k * 3], values[k * 3 + 1], values[k * 3 + 2]).lerp(Vector3(values[next * 3], values[next * 3 + 1], values[next * 3 + 2]), t)
	else:
		_reset()
		var n := clampi(roundi(time), 0, frames - 1) * _wide
		for i in names.size():
			var place := Vector3.ZERO
			var way := Quaternion.IDENTITY
			for what in _orders[i]:
				var value := _values[n]
				n += 1
				match what:
					"Xposition": place.x = value * 0.01
					"Yposition": place.y = value * 0.01
					"Zposition": place.z = value * 0.01
					"Xrotation": way *= Quaternion(Vector3.RIGHT, deg_to_rad(value))
					"Yrotation": way *= Quaternion(Vector3.UP, deg_to_rad(value))
					"Zrotation": way *= Quaternion(Vector3.BACK, deg_to_rad(value))
			_now_turn[i] = way
			if i == 0:
				_now_at[i] = place
	_solve()


## How our bone is turned now, in the space of the body.
func bone_turn(bone: int) -> Quaternion:
	return (FACE * turn[joint[bone]] * _off[bone]).normalized()


## Where a joint is now, as they look along -z.
func bone_at(bone: int) -> Vector3:
	return FACE * at[joint[bone]]


func hips_at() -> Vector3:
	return (bone_at(B.THIGH_L) + bone_at(B.THIGH_R)) * 0.5
