class_name PilotPerson
extends Node3D
## Somebody in person who moves as people do: recorded moves (PilotMoves) on real bones (PilotRig),
## with one flowing into the next. Their feet stay where they stand, their hands get to what they
## hold (PilotHands), and their head follows what they look at.
##
## All places are in the parent's space. This node is where their body is, and its turn is the way
## their body faces. PilotFigure is the older way to do all this, and still does it for everybody but
## the player in their own shed.

const B := PilotRig.Bone
const FAR_AWAY := Vector3.INF
## The parts of the body that get from one move to the next on their own, and how long that takes (s).
enum Part { BODY, LEFT, RIGHT, LEGS }
const FIRST: Array[int] = [B.HIPS, B.SHOULDER_L, B.SHOULDER_R, B.THIGH_L, PilotRig.COUNT]
## How far a foot may be from where it should be before they take a step, and how long that is.
const OFF := 0.07
const OFF_TURN := 0.3
const STEP := 0.46
const STEP_HIGH := 0.045
## How high a sole is over the floor at least in the middle of a step (m), and for how long before
## it comes down and after it has left it isn't yet or no longer that high (s).
const CLEARS := 0.02
const CLEARS_IN := 0.11
## How far they can look up, down and aside without turning their body (rad).
const LOOKS_UP := 0.55
const LOOKS_DOWN := 0.64
const LOOKS_ASIDE := 1.15
## The moves for each thing they do: the body, and the arms if those are of another one.
const BODY := {"sit": "sit", "aboard": "sit", "work": "stand", "think": "stand"}
const ARMS := {"think": "fold"}
const COVERS := 0.85
## Seconds it takes them to climb up to the seat of a ship, and to sit down in it.
const CLIMBS := 0.72
const SITS_IN := 0.34
## How high what they sit on is (m).
const SEAT := 0.45

## The helmet or mask has come off or is on, after act("cover").
signal cover_changed

var look := {}
var rig := PilotRig.new()
var hands := _hands()
## Which way the ship faces at the spot they work at, or ZERO if it is a wall before them.
var surface := Vector3.ZERO
var bones := PilotBody.bones(false)
## How much bigger or smaller they are than the shapes.
var size := 1.0
## How they walk, one of PilotMoves.GAITS, or "" for easy.
var gait := ""
## The length of a leg as it is drawn, in the space of the body.
var leg := 0.83

var _body := Node3D.new()
var _face := MeshInstance3D.new()
var _cover := MeshInstance3D.new()
var _mask := MeshInstance3D.new()
var _band := MeshInstance3D.new()
var _loose := MeshInstance3D.new()
var _seen: VisibleOnScreenNotifier3D
## Frames until that one can know it after they have been shown again.
var _unsure := 0

# What they do
var _act := "stand"
var _at := FAR_AWAY
var _since := 9.0
var _time := 0.0
var _salt := 0.0
var _walk: PilotWalk
var _then := Callable()
var _stance := "stand"
var _stance_left := 30.0
var _floats := false

# The bones, of the moment and as they were shown: their turns to the bone before, and for what
# is worked out, their turns and places in the space of the body.
var _new: Array[Quaternion] = []
var _shown: Array[Quaternion] = []
var _before: Array[Quaternion] = []
var _gq: Array[Quaternion] = []
var _gp := PackedVector3Array()
var _hips := Vector3.ZERO
## The seat they climb up to: [from where, the seat, its yaw], or nothing.
var _up: Array = []
var _hips_shown := Vector3.ZERO
var _hips_before := Vector3.ZERO
var _snaps := true
# Getting from one move to the next, by Part: since when, for how long, and from what.
var _blend := PackedFloat32Array([9.0, 9.0, 9.0, 9.0])
var _blend_long := PackedFloat32Array([0.3, 0.3, 0.3, 0.3])
var _from: Array[Quaternion] = []
## Where each bone is going while it goes over, so that none turns back to go round the other way.
var _goal: Array[Quaternion] = []
var _from_speed := PackedVector3Array()
var _from_hips := Vector3.ZERO
var _from_hips_speed := Vector3.ZERO
var _asked := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
## Whether the body has begun to go over to another move just now.
var _began := false
var _drop := 0.0
var _lean := Vector3.ZERO
var _lean_speed := Vector3.ZERO
var _look := Vector2.ZERO
var _look_speed := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_left := 6.0

# The feet, each: on the floor or not, where it is shown, what it is off its move, and the floor
# of the move it stands on.
var _down: Array[bool] = [false, false]
var _foot := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _foot_turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _foot_off := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _foot_yaw := PackedFloat32Array([0.0, 0.0])
var _foot_lock := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## How high the floor is under each foot, and the same on the way, where a step of some stairs
## doesn't come at once.
var _ground: Array[float] = [0.0, 0.0]
var _rise: Array[float] = [0.0, 0.0]
## Tells how high a step is, see PilotWalk.treads.
var treads := Callable()
var _foot_face := PackedFloat32Array([0.0, 0.0])
## How a foot that stands was turned in the world a moment ago, and how high one in the air has to be.
var _foot_rolls: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _foot_clear := PackedFloat32Array([0.0, 0.0])
var _foot_since := PackedFloat32Array([0.0, 0.0])
var _foot_left := PackedFloat32Array([0.0, 0.0])
var _foot_fix := PackedFloat32Array([0.0, 0.0])
var _foot_high := PackedFloat32Array([0.0, 0.0])
var _step := PackedFloat32Array([1.0, 1.0])
## How their feet are set for their work.
var _set := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _step_from := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _step_yaw := PackedFloat32Array([0.0, 0.0])
var _foot_bit: PilotWalk.Bit
var _raw_foot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _raw_from: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]


static func make(who: Dictionary) -> PilotPerson:
	var made := PilotPerson.new()
	made.wear(who)
	return made


## Makes what these people wear ahead, and reads their moves in, on any thread.
static func make_ahead(people: Array[Dictionary] = []) -> void:
	PilotMoves.make_ahead()
	PilotGear.make_ahead()
	for who in people:
		_outfit(who, false)


## Their skins (see PilotRig.dressed), their bare head and their helmet or mask.
static func _outfit(who: Dictionary, masked: bool) -> Array:
	if who.has("racer"):
		return [RacerLooks.skin(str(who.racer)), RacerLooks.bare(str(who.racer)), RacerLooks.cover(str(who.racer))]
	var made := PilotFigure._outfit(who, masked)
	var woman := PilotFigure._is_woman(who)
	if who.has("crew"):
		return [PilotRig.dressed(woman, true, PilotFigure.crew_tones(who)), made[1], made[2]]
	var colors := PilotLooks.of(str(who.get("pilot", Portraits.MASKED)), woman, str(who.get("head", "")))
	var tones := PackedColorArray()
	for part: String in ["suit", "second", "trim", "gloves", "boots", "skin", "", "neck", "sleeves", "metal"]:
		tones.append(colors[part] if part != "" else PilotBody.SOLE)
	return [PilotRig.dressed(woman, false, tones), made[1], made[2]]


## What they can do with their hands, see GaragePerson for more of it.
func _hands() -> PilotHands:
	return PilotHands.new(self)


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_body)
	_body.add_child(rig)
	for node: MeshInstance3D in [_face, _cover, _mask, _band, _loose]:
		node.material_override = GarageKit.paint()
		node.hide()
		_body.add_child(node)
	_loose.top_level = false
	for list: Array in [_new, _shown, _before, _gq, _from, _goal]:
		list.resize(PilotRig.COUNT)
		list.fill(Quaternion.IDENTITY)
	_gp.resize(PilotRig.COUNT)
	_from_speed.resize(PilotRig.COUNT)
	_body.add_child(hands)
	_mind_screen()


## Finds out from now on whether anybody sees them. One that has been in the tree before never
## tells again, so there is a new one whenever they are put under another node.
func _mind_screen() -> void:
	if _seen:
		_seen.queue_free()
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(Vector3(-1.0, -0.1, -1.0), Vector3(2.0, 2.5, 2.0))
	add_child(_seen)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE and is_node_ready():
		_mind_screen.call_deferred()


func _ready() -> void:
	_process(0.0)


func is_seen() -> bool:
	return (_unsure > 0 or _seen.is_on_screen()) and is_visible_in_tree()


# --- Who it is ---

## Dresses them as somebody else, or puts the helmet on or takes it off.
func wear(who: Dictionary) -> void:
	look = who.duplicate()
	var woman := PilotFigure._is_woman(who)
	var outfit := _outfit(who, false)
	if bones.woman != woman or rig.rest.is_empty():
		_snaps = true
	bones = PilotBody.bones(woman)
	size = PilotFigure._tall(woman)
	if who.has("racer"):
		bones = RacerBody.bones(str(who.racer))
		size *= RacerBody.build(str(who.racer), "tall")
	leg = bones.thigh + bones.shin
	_body.scale = Vector3.ONE * size
	rig.wear(bones, outfit[0])
	_face.mesh = outfit[1]
	_cover.mesh = outfit[2]
	_band.mesh = PilotGear.band()
	_mask.mesh = PilotGear.mask()
	_show_head()
	if is_inside_tree() and _snaps:
		_process(0.0)


func is_covered() -> bool:
	return look.get("covered", true) and not look.has("crew")


func _show_head() -> void:
	var covered := is_covered()
	_face.visible = not covered
	_cover.visible = covered
	_loose.hide()
	rig.cover_neck(covered)
	_mask.visible = hands.masked and not covered
	_band.visible = _mask.visible


# --- What they do ---

## Starts doing something, at a spot if it is done to something, or looking there. What there is:
## stand, sit, think, work (with hands), cover (helmet on), aboard (in the seat of a ship).
func act(what: String, at := FAR_AWAY) -> void:
	var same := what == _act
	_at = at
	_act = what
	if same:
		return
	_since = 0.0
	_snaps = _snaps or _floats
	_floats = what == "aboard"
	if _floats:
		_ask(0.3, 0.3)
	else:
		_ask(0.6, 0.9)
	_show_head()


## Climbs up there from where they stand and sits down, looking that way (rad).
func climb(to: Vector3, yaw: float) -> void:
	_walk = null
	_then = Callable()
	_up = [transform, to, yaw]
	act("aboard")


## Where they have got to while they climb, and while they sit down.
func _climbs() -> Transform3D:
	var from: Transform3D = _up[0]
	var to: Vector3 = _up[1]
	var move := PilotMoves.of("climb")
	var share := PilotMoves.gone(move, minf(_since / CLIMBS, 1.0) * move.length, false) / PilotMoves.gone(move, move.length, false)
	var sits := smoothstep(0.0, 1.0, (_since - CLIMBS) / SITS_IN)
	# Their hips are a bit over the seat before they sit down on it.
	var at := from.origin.lerp(to, lerpf(share.z * 0.9, 1.0, sits))
	at.y = lerpf(from.origin.y, to.y + (SEAT + 0.22 - leg) * size, share.y)
	at.y = lerpf(at.y, to.y, sits)
	var turned := lerp_angle(from.basis.get_euler().y, _up[2], smoothstep(0.75 * CLIMBS, CLIMBS + SITS_IN, _since))
	return Transform3D(Basis(Vector3.UP, turned).scaled_local(Vector3.ONE * size), at)


## What their hands do and what they have in them, see PilotHands.
func hold(what: String, thing: Mesh = null) -> void:
	if what == hands.does and thing == hands.thing:
		return
	hands.take(what, thing)
	_ask(0.6, 0.95 if what != "cover" and not hands._dons else 0.4)
	_show_head()


## Is on the way along these corners from now on, and then looks that way (rad, or INF). Calls
## `then` once they are there.
func go(route: Array[Vector3], face := INF, hurry := 1.0, then := Callable()) -> void:
	# Who turned the other way just now takes a moment.
	var turned := _walk != null and _walk.bit().turn != 0.0
	_walk = PilotWalk.new(position, rotation.y, route, face, leg * size, hurry, _act == "sit", _steps(), gait)
	_walk.treads = treads
	_then = then
	_act = "stand"
	_at = FAR_AWAY
	_since = 0.0
	_snaps = _snaps or _floats
	_floats = false
	_ask(0.6 if turned else 0.3, 0.6 if turned else 0.45)
	_foot_bit = null
	if _walk.bits.is_empty():
		# They are there.
		_walk = null
		if then.is_valid():
			_then = Callable()
			then.call()


## How long it would take them to get there along these corners, if they went right now.
func takes(route: Array[Vector3], hurry: float) -> float:
	return PilotWalk.new(position, rotation.y, route, INF, leg * size, hurry, _act == "sit", _steps(), gait).arrives()


## Where in the recorded walk they are now: [the time in it, whether it is mirrored], or nothing if
## they aren't walking along.
func _steps() -> Array:
	if _walk and _walk.bit().goes_on():
		return [fposmod(_walk.at(), _walk.bit().move.length), _walk.bit().mirrored]
	return []


## Where they are once they have got up from where they sit.
func up_at() -> Vector3:
	var far: Vector3 = PilotMoves.of("rise").get_meta("goes") * leg * size
	return position + Basis(Vector3.UP, rotation.y) * Vector3(far.x, 0.0, far.z)


func is_going() -> bool:
	return _walk != null


## Stays where they have got to.
func stops() -> void:
	_walk = null
	_then = Callable()
	_ask(0.4, 0.5)


## Is there at once, without a way.
func be_at(at: Vector3, yaw: float) -> void:
	_walk = null
	_then = Callable()
	position = at
	rotation.y = yaw
	_snaps = true


## Is where a PilotFigure is, just as that one looks now, and goes on from there.
func begin_like(other: PilotFigure) -> void:
	var parts := other._parts
	var into_body := Transform3D(Basis(Vector3.UP, other._body.rotation.y))
	var whole: Array[Quaternion] = []
	whole.resize(PilotRig.COUNT)
	var of := func(part: Node3D) -> Quaternion: return (into_body.basis * part.transform.basis.orthonormalized()).get_rotation_quaternion()
	var chest: Quaternion = of.call(parts[PilotBody.Piece.CHEST])
	var move := PilotMoves.of("stand")
	_hips = into_body * parts[PilotBody.Piece.HIPS].transform.origin
	for bone in PilotRig.COUNT:
		var turn := chest
		match bone:
			B.HIPS: turn = of.call(parts[PilotBody.Piece.HIPS])
			B.NECK: turn = of.call(parts[PilotBody.Piece.NECK])
			B.HEAD: turn = of.call(other._face)
			_:
				if bone >= B.THIGH_L:
					var side := (bone - B.THIGH_L) / PilotRig.LEG
					var part := mini((bone - B.THIGH_L) % PilotRig.LEG, 2)
					turn = of.call(parts[[PilotBody.Piece.THIGH_L, PilotBody.Piece.SHIN_L, PilotBody.Piece.BOOT_L][part] + side])
				elif bone >= B.SHOULDER_L:
					var side := (bone - B.SHOULDER_L) / PilotRig.ARM
					var part := (bone - B.SHOULDER_L) % PilotRig.ARM
					if part > 3:
						turn = whole[PilotRig.PARENTS[bone]] * move.rotation_track_interpolate(bone, 0.0)
					elif part > 0:
						turn = of.call(other._hands[side] if part == 3 else parts[[PilotBody.Piece.ARM_L, PilotBody.Piece.FOREARM_L][part - 1] + side])
		whole[bone] = turn
		var parent := PilotRig.PARENTS[bone]
		_new[bone] = turn if parent < 0 else (whole[parent].inverse() * turn).normalized()
	_find(B.HIPS, PilotRig.COUNT - 1)
	for bone in PilotRig.COUNT:
		_shown[bone] = _new[bone]
		_before[bone] = _new[bone]
	_hips_shown = _hips
	_hips_before = _hips
	_lean = Vector3.ZERO
	_lean_speed = Vector3.ZERO
	_drop = 0.0
	for side in 2:
		var foot := B.FOOT_L + side * PilotRig.LEG
		_foot[side] = transform * (_gp[foot] * size)
		_ground[side] = position.y
		_rise[side] = position.y
		_foot_turn[side] = _gq[foot]
		_raw_from[side] = _gq[foot]
		_foot_yaw[side] = 0.0
		_foot_off[side] = Vector3.ZERO
		_foot_lock[side] = _foot[side]
		_foot_face[side] = rotation.y
		_foot_rolls[side] = Quaternion(Vector3.UP, rotation.y) * _gq[foot]
		_foot_high[side] = 0.0
		_foot_fix[side] = 0.0
		_foot_clear[side] = 0.0
		_step[side] = 1.0
		_down[side] = true
	_foot_bit = null
	_act = "stand"
	_at = FAR_AWAY
	_floats = false
	_snaps = false
	_unsure = 4
	hands.carry_on(other)
	_put_on(0.0)
	hands.show_things(0.0)


## What is all around them has been moved like this: their feet and everything else go along.
func moved(by: Transform3D) -> void:
	var yaw := by.basis.get_euler().y
	for side in 2:
		_foot[side] = by * _foot[side]
		_foot_lock[side] = by * _foot_lock[side]
		_step_from[side] = by * _step_from[side]
		_foot_off[side] = by.basis * _foot_off[side]
		_foot_face[side] += yaw
		_foot_rolls[side] = Quaternion(Vector3.UP, yaw) * _foot_rolls[side]
		_step_yaw[side] += yaw
	if _at != FAR_AWAY:
		_at = by * _at
	surface = by.basis * surface
	if _walk:
		stops()


## From one move to the next, the body in this many seconds and the arms in so many.
func _ask(body: float, arms: float) -> void:
	_asked[0] = maxf(_asked[0], body)
	_asked[1] = maxf(_asked[1], arms)
	_asked[2] = maxf(_asked[2], arms)
	_asked[3] = maxf(_asked[3], body)


# --- Every frame ---

func _process(delta: float) -> void:
	# Nobody moves whom nobody sees, and who is on the way then is there soon.
	delta = minf(delta, 0.05)
	if not is_seen() and not _snaps and delta > 0.0:
		if _walk:
			_walk.advance(delta * 7.0)
			_snaps = true
		elif _since > 2.0:
			return
	_unsure = maxi(_unsure - 1, 0)
	_time += delta
	_since += delta
	var old := transform
	var move: Animation
	var at := 0.0
	var mirrored := false
	if _walk:
		var was := _walk.now
		if _walk.advance(delta):
			var bit := _walk.bit()
			if _walk.now != was:
				# Steps go on with steps, but a turn or getting up is something else.
				var steps := _walk.bits[was].along >= 0.0 and bit.along >= 0.0
				_ask((0.28 if gait == "" else 0.42) if steps else 0.5, (0.34 if gait == "" else 0.42) if steps else 0.55)
			move = bit.move
			at = _walk.at()
			mirrored = bit.mirrored
			if bit.goes_on():
				at = fposmod(at, move.length)
			transform = _walk.root()
		else:
			_arrive()
	if _floats and _up:
		if _since < CLIMBS:
			move = PilotMoves.of("climb")
			at = _since / CLIMBS * move.length
		elif _since - delta < CLIMBS:
			_ask(SITS_IN, SITS_IN)
		transform = _climbs()
	if move == null:
		move = PilotMoves.of(_stand(delta))
		at = fposmod(_time, move.length)
	_sample(move, at, mirrored)
	_bend(delta)
	_look_there(delta)
	if old != transform and not _snaps and not _floats:
		_rebase(old)
	_began = false
	_flow(delta, Part.BODY)
	_flow(delta, Part.LEGS)
	_find(B.HIPS, B.HEAD)
	if _floats and not _snaps:
		# There is no floor for their feet.
		_find(B.THIGH_L, PilotRig.COUNT - 1)
	else:
		_legs(move, at, mirrored, delta)
	_find(B.SHOULDER_L, B.HAND_L)
	_find(B.SHOULDER_R, B.HAND_R)
	hands.reach(delta)
	_flow(delta, Part.LEFT)
	_flow(delta, Part.RIGHT)
	_find(B.SHOULDER_L, B.HAND_L)
	_find(B.SHOULDER_R, B.HAND_R)
	_put_on(delta)
	hands.show_things(delta)
	_snaps = false


## They are where they wanted to be.
func _arrive() -> void:
	var last := _walk.bits[-1]
	if last.turn != 0.0:
		position = last.at
	elif last.along >= 0.0:
		position = _walk.goal()
	else:
		var far: Vector3 = last.move.get_meta("goes") * leg * size
		position = last.at + Basis(Vector3.UP, last.looked) * Vector3(far.x, 0.0, far.z)
	rotation.y = _walk.end_yaw
	_walk = null
	_ask(0.5, 0.6)
	if _then.is_valid():
		var then := _then
		_then = Callable()
		then.call()


## The move of somebody who stays where they are. Nobody stands the same way forever.
func _stand(delta: float) -> String:
	if BODY.has(_act) and BODY[_act] != "stand":
		return BODY[_act]
	_stance_left -= delta
	if _stance_left <= 0.0 and _act in ["stand", "think"]:
		_stance_left = randf_range(25.0, 60.0)
		_stance = "stand_wide" if _stance == "stand" else "stand"
		_ask(0.9, 1.1)
	return _stance if _act in ["stand", "think"] else "stand"


## Takes the pose of a move, in the space of the body.
func _sample(move: Animation, at: float, mirrored: bool) -> void:
	for bone in PilotRig.COUNT:
		if mirrored:
			_new[bone] = PilotMoves.flipped(move.rotation_track_interpolate(PilotMoves.other[bone], at))
		else:
			_new[bone] = move.rotation_track_interpolate(bone, at)
	if _walk == null and ARMS.has(_act):
		var arms := PilotMoves.of(ARMS[_act])
		for bone in range(B.SHOULDER_L, B.THIGH_L):
			_new[bone] = arms.rotation_track_interpolate(bone, fposmod(_time, arms.length))
	_hips = move.position_track_interpolate(PilotMoves.HIPS, at) * leg
	if mirrored:
		_hips.x = -_hips.x
	_hips.y += bones.ankle
	if _walk == null and (_act == "sit" or _act == "aboard" and (_since >= CLIMBS or not _up)):
		# However tall they are, the stool is as high.
		_hips.y = SEAT / size + 0.1 * bones.hip / 0.92
	for side in 2:
		var hip := B.THIGH_L + side * PilotRig.LEG
		_raw_foot[side] = _new[B.HIPS] * _new[hip] * _new[hip + 1] * _new[hip + 2]


## What their work does to their back: they lean into it. Everybody breathes, too.
func _bend(delta: float) -> void:
	var want := hands.lean() if _walk == null else Vector3.ZERO
	if _snaps:
		_lean = want
		_lean_speed = Vector3.ZERO
	else:
		# A spring that doesn't swing.
		var stiff := 9.0
		_lean_speed += ((want - _lean) * stiff * stiff - _lean_speed * 2.0 * stiff) * delta
		_lean += _lean_speed * delta
	var breath := sin(_time * 1.5 + _salt)
	_new[B.HIPS] = Quaternion.from_euler(_lean * 0.3) * _new[B.HIPS]
	_new[B.SPINE] = Quaternion.from_euler(_lean * 0.25) * _new[B.SPINE]
	_new[B.CHEST] = Quaternion.from_euler(_lean * 0.25 + Vector3(breath * 0.006, 0.0, 0.0)) * _new[B.CHEST]
	_new[B.UPPER_CHEST] = Quaternion.from_euler(_lean * 0.2 + Vector3(breath * 0.008, 0.0, 0.0)) * _new[B.UPPER_CHEST]
	_new[B.SHOULDER_L] = Quaternion(Vector3.BACK, -breath * 0.008) * _new[B.SHOULDER_L]
	_new[B.SHOULDER_R] = Quaternion(Vector3.BACK, breath * 0.008) * _new[B.SHOULDER_R]
	# Who leans ahead has their hips go back, so as not to fall over.
	_hips += Vector3(_lean.z * 0.16, -absf(_lean.x) * 0.03, -_lean.x * 0.17)
	var down := hands.squat()
	_hips += Vector3(0.0, -down, down * 0.2)


## Where things are in the space of the body.
func into(at: Vector3) -> Vector3:
	return (transform.affine_inverse() * at) / size


## Turns the head, the neck and a bit of the chest to what they look at.
func _look_there(delta: float) -> void:
	# As the move has it, without them looking anywhere.
	var chest := _new[B.HIPS] * _new[B.SPINE] * _new[B.CHEST]
	var turns: Array[Quaternion] = [chest * _new[B.UPPER_CHEST]]
	turns.append(turns[0] * _new[B.NECK])
	turns.append(turns[1] * _new[B.HEAD])
	var ahead := turns[2] * Vector3.FORWARD
	var now := Vector2(asin(clampf(ahead.y, -1.0, 1.0)), atan2(-ahead.x, -ahead.z))
	var want := Vector2(-0.06, 0.0)
	var eyes := _hips + Vector3(0.0, bones.waist + bones.neck.y + 0.18, 0.0) if _snaps else _gp[B.HEAD] + Vector3(0.0, 0.11, -0.05)
	var to := FAR_AWAY
	if _walk:
		var bit := _walk.bit()
		if bit.along >= 0.0:
			# The way ahead, and what they come for once they are near.
			var far := bit.along + _far_in(bit)
			var ahead_at := _walk.place(far + 1.3).origin
			var near := smoothstep(1.8, 0.7, _walk.length - far)
			var face := Basis(Vector3.UP, _walk.end_yaw) * Vector3(0.0, 0.0, -1.4)
			to = ahead_at + (ahead_at - position).limit_length(1.0) * 2.0
			to = to.lerp(_walk.goal() + face, near)
			# Nobody puts their head back to go up some stairs.
			to.y = lerpf(position.y, to.y, 0.25) + 1.45 * size
		elif bit.turn != 0.0:
			to = bit.at + Basis(Vector3.UP, bit.looked + bit.turn) * Vector3(0.0, 1.5 * size, -2.0)
	else:
		to = hands.looks_at()
		if to == FAR_AWAY:
			to = _at
		_wander(delta)
	if to != FAR_AWAY:
		var way := into(to) - eyes
		want = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
		# What is behind them they don't look at, or the head would go from one shoulder to the other.
		want *= 1.0 - smoothstep(1.5, 2.1, absf(want.y))
	if _walk == null:
		want += _glance
	want += Vector2(hands.nod, 0.0)
	want.x = clampf(want.x, -LOOKS_DOWN, LOOKS_UP)
	want.y = clampf(want.y, -LOOKS_ASIDE, LOOKS_ASIDE)
	var off := want - now
	if _snaps:
		_look = off
		_look_speed = Vector2.ZERO
	elif delta > 0.0:
		var stiff := 5.5
		_look_speed += ((off - _look) * stiff * stiff - _look_speed * 2.0 * stiff) * delta
		_look_speed = _look_speed.limit_length(1.9)
		_look += _look_speed * delta
	# Aside round the axis that stands upright, and up and down round the one from ear to ear.
	var aside := Quaternion(Vector3.UP, now.y + _look.y)
	var all := aside * Quaternion(Vector3.RIGHT, _look.x) * Quaternion(Vector3.UP, -now.y)
	turns[0] = Quaternion.IDENTITY.slerp(all, 0.12) * turns[0]
	turns[1] = Quaternion.IDENTITY.slerp(all, 0.5) * turns[1]
	turns[2] = all * turns[2]
	_new[B.UPPER_CHEST] = chest.inverse() * turns[0]
	_new[B.NECK] = turns[0].inverse() * turns[1]
	_new[B.HEAD] = turns[1].inverse() * turns[2]


func _far_in(bit: PilotWalk.Bit) -> float:
	return clampf((_walk.time * bit.rate) / maxf(bit.till - bit.from, 0.01), 0.0, 1.0) * (_walk.length - bit.along if _walk.now == _walk.bits.size() - 1 else (_walk.bits[_walk.now + 1].along if _walk.bits[_walk.now + 1].along >= 0.0 else _walk.length) - bit.along)


## Now and then they look at something else for a moment.
func _wander(delta: float) -> void:
	_glance_left -= delta
	if _glance_left > 0.0:
		return
	if _glance == Vector2.ZERO and hands.may_glance():
		_glance = Vector2(randf_range(-0.16, 0.08), randf_range(0.2, 0.55) * (1.0 if randf() < 0.5 else -1.0))
		_glance_left = randf_range(1.2, 3.2)
	else:
		_glance = Vector2.ZERO
		_glance_left = randf_range(7.0, 20.0)


# --- From one move to the next ---

## The body is somewhere else than a moment ago: what it came from is put where it was.
func _rebase(old: Transform3D) -> void:
	var by := transform.affine_inverse() * old
	var yaw := by.basis.get_rotation_quaternion()
	var gap := (by * (_hips_shown * size)) / size
	if gap.distance_to(_hips_shown) > 0.05 or _asked[0] > 0.0:
		_hips_before = (by * (_hips_before * size)) / size
		_hips_shown = gap
		_shown[0] = yaw * _shown[0]
		_before[0] = yaw * _before[0]


## Lets a part of the body go over from how it was to how it should be now. It doesn't stop for
## that: what it was doing dies down while the new move takes over.
func _flow(delta: float, part: int) -> void:
	if _snaps:
		_blend[part] = 9.0
		_asked[part] = 0.0
	elif _asked[part] > 0.0 and delta > 0.0:
		_blend[part] = 0.0
		_blend_long[part] = _asked[part]
		_asked[part] = 0.0
		_began = _began or part == 0
		for bone in range(FIRST[part], FIRST[part + 1]):
			_from[bone] = _shown[bone]
			_goal[bone] = _new[bone] if _shown[bone].dot(_new[bone]) >= 0.0 else -_new[bone]
			var by := _shown[bone] * _before[bone].inverse()
			if by.w < 0.0:
				by = -by
			_from_speed[bone] = (by.get_axis() * by.get_angle() / delta).limit_length(6.0) if by.get_angle() > 0.00001 else Vector3.ZERO
		if part == 0:
			_from_hips = _hips_shown
			_from_hips_speed = ((_hips_shown - _hips_before) / delta).limit_length(1.5)
	_blend[part] += delta
	var t := _blend[part] / _blend_long[part]
	var share := smoothstep(0.0, 1.0, t)
	share = lerpf(share, t * t * t * (t * (6.0 * t - 15.0) + 10.0), 0.5) if t < 1.0 else 1.0
	# How far it would have gone on by itself.
	var long := 0.12
	var on := long * (1.0 - exp(-_blend[part] / long))
	for bone in range(FIRST[part], FIRST[part + 1]):
		var turn := _new[bone]
		if t < 1.0:
			var speed := _from_speed[bone]
			var from := _from[bone]
			if speed.length_squared() > 0.000001:
				from = Quaternion(speed.normalized(), speed.length() * on) * from
			if turn.dot(_goal[bone]) < 0.0:
				turn = -turn
			_goal[bone] = turn
			turn = from.slerpni(turn, share).normalized()
		_before[bone] = _shown[bone]
		_shown[bone] = turn
		_new[bone] = turn
	if part == 0:
		if t < 1.0:
			_hips = (_from_hips + _from_hips_speed * on).lerp(_hips, share)
		_hips_before = _hips_shown
		_hips_shown = _hips


## Works out where the bones from one to another are, in the space of the body.
func _find(from: int, till: int) -> void:
	for bone in range(from, till + 1):
		var parent := PilotRig.PARENTS[bone]
		if parent < 0:
			_gq[bone] = _new[bone]
			_gp[bone] = _hips
		else:
			_gq[bone] = _gq[parent] * _new[bone]
			_gp[bone] = _gp[parent] + _gq[parent] * (rig.rest[bone] - rig.rest[parent])


# --- The feet ---

func _legs(move: Animation, at: float, mirrored: bool, delta: float) -> void:
	var bit := _walk.bit() if _walk else null
	var gone := _walk.gone() if _walk else Vector3.ZERO
	var changed := bit != _foot_bit
	_foot_bit = bit
	var stretch := bit.stretch * _walk.short() if bit and bit.along >= 0.0 else 1.0
	var yaw := rotation.y
	var wanted: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for side in 2:
		var spot := move.position_track_interpolate(PilotMoves.ANKLE_L + (1 - side if mirrored else side), at) * leg
		if mirrored:
			spot.x = -spot.x
		spot.z *= stretch
		if _walk == null and not _floats:
			_set[side] = hands.stance(side) if _snaps else _set[side].lerp(hands.stance(side), 1.0 - exp(-7.0 * delta))
			spot += _set[side]
		spot.y += bones.ankle
		var turn := _raw_foot[side]
		if _snaps:
			_foot[side] = transform * (spot * size)
			_foot_turn[side] = turn
			_foot_off[side] = Vector3.ZERO
			_foot_yaw[side] = 0.0
			_foot_lock[side] = _foot[side]
			_ground[side] = position.y
			_foot_face[side] = yaw - gone.y
			_foot_high[side] = 0.0
			_foot_rolls[side] = Quaternion(Vector3.UP, yaw) * turn
			_foot_clear[side] = 0.0
			_step[side] = 1.0
			_down[side] = true
			_raw_from[side] = turn
			wanted[side] = spot
			continue
		if changed or _began:
			_foot_high[side] = _foot[side].y - _ground[side] - spot.y * size
			_raw_from[side] = _foot_turn[side]
		_foot_high[side] = move_toward(_foot_high[side] * exp(-9.0 * delta), 0.0, 0.01 * delta)
		var goal := transform * (spot * size)
		# How the foot is turned goes over from one move to the next along with the body.
		var share := clampf(_blend[0] / _blend_long[0], 0.0, 1.0)
		turn = _raw_from[side].slerp(turn, smoothstep(0.0, 1.0, share))
		_foot_turn[side] = turn
		var place: Vector3
		if _walk:
			place = _stride(side, move, at, mirrored, goal, turn, gone.y, yaw, changed, delta)
		else:
			_foot_clear[side] = 0.0
			place = _keep(side, goal, yaw, changed, delta)
		var tilt := Quaternion.IDENTITY
		_ground[side] = position.y
		if _walk and _walk.climbs and bit.along >= 0.0:
			# Up or down a ramp or stairs: the floor is higher or lower there than under the body.
			var there := _walk.ground(-into(place).z * size)
			tilt = Quaternion(Vector3.RIGHT, there.y)
			_rise[side] = lerpf(_rise[side], there.x, 1.0 - exp(-16.0 * delta)) if there.z > 0.0 else there.x
			_ground[side] = _rise[side]
		else:
			_rise[side] = position.y
		place.y = spot.y * size + _foot_high[side] + _lift(side)
		_foot[side] = place + Vector3(0.0, _ground[side], 0.0)
		turn = Quaternion(Vector3.UP, _foot_yaw[side]) * turn
		var above := _on_floor(side, turn, place, delta).y
		wanted[side] = into(Vector3(place.x, _ground[side], place.z)) + tilt * Vector3(0.0, above / size, 0.0)
		turn = tilt * turn
		_raw_foot[side] = turn
	_bear(wanted, delta)
	for side in 2:
		_bend_leg(side, wanted[side])


## A foot of somebody who walks. On the floor it rolls over its heel and then over its ball, and
## what it rolls over stays where it is. Through the air it gets to where it has to come down.
func _stride(side: int, move: Animation, at: float, mirrored: bool, goal: Vector3, turn: Quaternion, floor_yaw: float, yaw: float, changed: bool, delta: float) -> Vector3:
	var stands := false
	var next := INF
	for one in PilotMoves.down(move, side, mirrored):
		if at >= one.x and at <= one.y:
			stands = true
		elif one.x > at:
			next = minf(next, one.x - at)
		elif move.loop_mode != Animation.LOOP_NONE:
			next = minf(next, one.x + move.length - at)
	if stands:
		if not _down[side] or changed:
			_foot_lock[side] = _foot[side]
			_foot_face[side] = yaw + _foot_yaw[side] - floor_yaw
			_foot_yaw[side] = wrapf(_foot_face[side] + floor_yaw - yaw, -PI, PI)
			_foot_rolls[side] = Quaternion(Vector3.UP, yaw + _foot_yaw[side]) * turn
		else:
			_foot_yaw[side] = wrapf(_foot_face[side] + floor_yaw - yaw, -PI, PI)
			var turned := Quaternion(Vector3.UP, yaw + _foot_yaw[side]) * turn
			var s := 0.86 if bones.woman else 1.0
			var heel := Vector3(0.0, -bones.ankle, 0.055 * s)
			var ball := Vector3(0.0, -bones.ankle, -PilotRig.BALL * s)
			var on := heel if (_foot_rolls[side] * heel + turned * heel).y < (_foot_rolls[side] * ball + turned * ball).y else ball
			_foot_lock[side] += (_foot_rolls[side] * on - turned * on) * Vector3(1.0, 0.0, 1.0) * size
			_foot_rolls[side] = turned
		_down[side] = true
		_step[side] = 1.0
		_foot_clear[side] = 0.0
		_foot_since[side] = 0.0
		return _foot_lock[side]
	if _down[side] or changed:
		_foot_off[side] = (_foot[side] - goal) * Vector3(1.0, 0.0, 1.0)
		_foot_left[side] = clampf(next, 0.12, 0.5)
	_down[side] = false
	_step[side] = 1.0
	_foot_since[side] += delta
	_foot_clear[side] = CLEARS * smoothstep(0.0, CLEARS_IN, next) * smoothstep(0.0, CLEARS_IN, _foot_since[side])
	# What it is off is gone a little before it comes down.
	_foot_left[side] = maxf(_foot_left[side] - delta * 1.15, 0.0)
	var keep := _foot_left[side] / (_foot_left[side] + delta * 1.15) if _foot_left[side] > 0.0 else 0.0
	_foot_off[side] *= keep
	_foot_yaw[side] *= keep
	return goal + _foot_off[side]


## A foot of somebody who stays where they are. It doesn't move until it is too far from where it
## should be, and then it takes a step, one foot after the other.
func _keep(side: int, goal: Vector3, yaw: float, changed: bool, delta: float) -> Vector3:
	if _step[side] < 1.0:
		_step[side] = minf(_step[side] + delta / STEP, 1.0)
		var t := smoothstep(0.0, 1.0, _step[side])
		_foot_yaw[side] = lerp_angle(_step_yaw[side], yaw, t) - yaw
		var at := _step_from[side].lerp(goal, t)
		if _step[side] >= 1.0:
			_foot_lock[side] = at
			_foot_face[side] = yaw
		return at
	if not _down[side] or changed:
		_foot_lock[side] = _foot[side]
		_foot_face[side] = yaw + _foot_yaw[side]
	_down[side] = true
	_foot_yaw[side] = wrapf(_foot_face[side] - yaw, -PI, PI)
	var off := ((_foot_lock[side] - goal) * Vector3(1.0, 0.0, 1.0)).length()
	if (off > OFF or absf(_foot_yaw[side]) > OFF_TURN) and _step[1 - side] >= 1.0 and _since > 0.12:
		_step[side] = 0.0
		_step_from[side] = _foot_lock[side]
		_step_yaw[side] = _foot_face[side]
	return _foot_lock[side]


func _lift(side: int) -> float:
	return sin(_step[side] * PI) * STEP_HIGH if _step[side] < 1.0 else 0.0


## Keeps the sole on the floor while the foot rolls: never in it, and not over it while they stand on it.
func _on_floor(side: int, turn: Quaternion, place: Vector3, delta: float) -> Vector3:
	var s := 0.86 if bones.woman else 1.0
	var toes := turn * _new[B.TOES_L + side * PilotRig.LEG]
	var ball := Vector3(0.0, 0.025 - bones.ankle, -PilotRig.BALL * s)
	var low := minf((turn * Vector3(0.0, -bones.ankle, 0.055 * s)).y, (turn * Vector3(0.0, -bones.ankle, -PilotRig.BALL * s)).y)
	low = minf(low, (turn * ball + toes * Vector3(0.0, -0.025, -0.07 * s)).y)
	var over := place.y / size + low
	var fix := over if _down[side] and _step[side] >= 1.0 else 0.0
	_foot_fix[side] = lerpf(_foot_fix[side], fix, 1.0 - exp(-20.0 * delta))
	place.y -= maxf(over, 0.0) * size if fix > 0.0 and _foot_fix[side] > over else _foot_fix[side] * size
	if place.y / size + low < _foot_clear[side]:
		place.y = (_foot_clear[side] - low) * size
	return place


## The hips can't be higher than the legs are long.
func _bear(feet: Array[Vector3], delta: float) -> void:
	var long := leg * 0.998
	var need := 0.0
	for side in 2:
		var top := _gp[B.HIPS] + _gq[B.HIPS] * (rig.rest[B.THIGH_L + side * PilotRig.LEG] - rig.rest[B.HIPS])
		var way := feet[side] - top
		var flat := Vector2(way.x, way.z).length()
		need = maxf(need, top.y - feet[side].y - sqrt(maxf(long * long - flat * flat, 0.04)))
	if need > _drop and not _snaps and _walk and _walk.climbs:
		# Down a high step nobody falls, they go down with the foot.
		_drop = minf(need, _drop + delta * 1.3)
	else:
		_drop = need if _snaps or need > _drop else maxf(need, _drop - delta * 0.12)
	if _drop > 0.0:
		for bone in range(B.HIPS, B.SHOULDER_L):
			_gp[bone].y -= _drop
		_hips.y -= _drop


## Bends a leg so that its ankle is there, with the knee the way the move has it.
func _bend_leg(side: int, ankle: Vector3) -> void:
	var thigh := B.THIGH_L + side * PilotRig.LEG
	var top := _gp[B.HIPS] + _gq[B.HIPS] * (rig.rest[thigh] - rig.rest[B.HIPS])
	var upper := _gq[B.HIPS] * _new[thigh]
	# The knee points where the thigh looks, between where the hips and the foot do.
	var pole := upper * Vector3.FORWARD
	var way := ankle - top
	var far := clampf(way.length(), 0.1, leg * 0.9995)
	way = way.normalized()
	pole = pole.slide(way).normalized()
	var part := clampf((bones.thigh * bones.thigh + far * far - bones.shin * bones.shin) / (2.0 * bones.thigh * far), -1.0, 1.0)
	var knee := top + way * bones.thigh * part + pole * bones.thigh * sqrt(1.0 - part * part)
	var end := top + way * far
	var hinge := way.cross(pole).normalized()
	_gp[thigh] = top
	_gp[thigh + 1] = knee
	_gp[thigh + 2] = end
	_gq[thigh] = _limb((knee - top).normalized(), hinge)
	_gq[thigh + 1] = _limb((end - knee).normalized(), hinge)
	_gq[thigh + 2] = _raw_foot[side]
	_new[thigh] = _gq[B.HIPS].inverse() * _gq[thigh]
	_new[thigh + 1] = _gq[thigh].inverse() * _gq[thigh + 1]
	_new[thigh + 2] = _gq[thigh + 1].inverse() * _gq[thigh + 2]


## How a bone is turned that goes this way, and bends round this axis.
static func _limb(way: Vector3, hinge: Vector3) -> Quaternion:
	var y := -way
	var x := hinge.slide(y).normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()


# --- The arms ---

## Bends an arm so that the hand is there and turned like this, with the elbow to one side.
## `share` is how much of it is done, over what the move has.
func bend_arm(side: int, wrist: Vector3, hand: Quaternion, elbow: Vector3, share := 1.0) -> void:
	var arm := B.ARM_L + side * PilotRig.ARM
	var top := _gp[arm]
	var way := wrist - top
	var long := bones.arm + bones.forearm
	var far := clampf(way.length(), 0.12, long * 0.998)
	way = way.normalized()
	var pole := elbow.slide(way).normalized()
	var part := clampf((bones.arm * bones.arm + far * far - bones.forearm * bones.forearm) / (2.0 * bones.arm * far), -1.0, 1.0)
	var bend := top + way * bones.arm * part + pole * bones.arm * sqrt(1.0 - part * part)
	var end := top + way * far
	var hinge := way.cross(-pole).normalized()
	var upper := _limb((bend - top).normalized(), hinge)
	var lower := _limb((end - bend).normalized(), hinge)
	# The forearm takes half of the turn of the hand, as its two bones do.
	var along := (end - bend).normalized()
	var x := (hand * Vector3.RIGHT).slide(along)
	if x.length_squared() > 0.01:
		var twist := (lower * Vector3.RIGHT).signed_angle_to(x.normalized(), along)
		lower = Quaternion(along, clampf(twist, -1.9, 1.9) * 0.5) * lower
	var shoulder := _gq[arm - 1]
	var turns: Array[Quaternion] = [shoulder.inverse() * upper, upper.inverse() * lower, lower.inverse() * hand]
	for i in 3:
		_new[arm + i] = _new[arm + i].slerp(turns[i], share) if share < 1.0 else turns[i]


# --- What is shown ---

func _put_on(_delta: float) -> void:
	for bone in PilotRig.COUNT:
		rig.set_bone_pose_rotation(bone, _new[bone])
	rig.set_bone_pose_position(B.HIPS, _hips)
	var head := head_at()
	_face.transform = head
	_cover.transform = head
	if _mask.visible:
		_band.transform = head
		_mask.transform = head * Transform3D(Basis(Vector3.RIGHT, PilotGear.PUSHED_UP * smoothstep(0.0, 1.0, hands.mask_up)), PilotGear.HINGE)


## Where the middle of their head is, as big as it is, in the space of the body.
func head_at() -> Transform3D:
	return Transform3D(Basis(_gq[B.HEAD]).scaled_local(Vector3.ONE * bones.head), _gp[B.HEAD] + _gq[B.HEAD] * (Vector3(0.0, 0.13, -0.012) * bones.head))


## Where their mouth is, and how their head is turned, in the space of the body.
func mouth() -> Transform3D:
	return Transform3D(Basis(_gq[B.HEAD]), _gp[B.HEAD] + _gq[B.HEAD] * (Vector3(0.0, 0.055, -0.13) * bones.head))


## The middle of a closed hand, in the parent's space.
func hand_at(side: int) -> Vector3:
	return transform * ((_gp[B.HAND_L + side * PilotRig.ARM] + _gq[B.HAND_L + side * PilotRig.ARM] * PilotHands.palm(side, bones.hand)) * size)
