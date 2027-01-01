class_name PilotMoves
## The recorded moves of people, made by tools/make_moves.gd, and how to read them. Each is an
## Animation with a turn for every bone of a PilotRig, then where the hips and both ankles are as
## seen from where the body is, and where the body has got to since the move began (x, its turn, z).
## Lengths are in legs, so that a move fits everybody.

const PATH := "res://data/moves.res"
const HIPS := PilotRig.COUNT
const ANKLE_L := HIPS + 1
const GOES := HIPS + 3
## The other ways to walk. Each has moves of its own, such as walk_runway, start_runway and stop_runway.
const GAITS: Array[String] = ["feminine", "runway", "swagger", "upright", "heavy"]
## Each bone's counterpart on the other side.
static var other := PackedInt32Array()

static var _all: AnimationLibrary
static var _lock := Mutex.new()


## Reads them in, on any thread.
static func make_ahead() -> void:
	# Not inside the lock: a thread that loads something may need the main one for it, which could be
	# waiting for this lock.
	var read: AnimationLibrary = load(PATH) if _all == null else null
	_lock.lock()
	if _all == null:
		for bone in PilotRig.COUNT:
			var to := bone
			if bone >= PilotRig.Bone.THIGH_L:
				to = bone + PilotRig.LEG if bone < PilotRig.Bone.THIGH_R else bone - PilotRig.LEG
			elif bone >= PilotRig.Bone.SHOULDER_L:
				to = bone + PilotRig.ARM if bone < PilotRig.Bone.SHOULDER_R else bone - PilotRig.ARM
			other.append(to)
		_all = read
	_lock.unlock()


static func of(move: String) -> Animation:
	if _all == null:
		make_ahead()
	return _all.get_animation(move)


## The same turn on the other side of the body.
static func flipped(turn: Quaternion) -> Quaternion:
	return Quaternion(turn.x, -turn.y, -turn.z, turn.w)


## When a foot is on the floor in it: pairs of seconds.
static func down(move: Animation, side: int, mirrored: bool) -> PackedVector2Array:
	return move.get_meta("down")[1 - side if mirrored else side]


## Where the body has got to by then, in legs, with its turn as y.
static func gone(move: Animation, time: float, mirrored: bool) -> Vector3:
	var at := move.position_track_interpolate(GOES, time)
	return Vector3(-at.x, -at.y, at.z) if mirrored else at
