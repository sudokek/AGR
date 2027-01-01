class_name PilotFigure
extends Node3D
## Somebody in person, out of few faces: the player in the shed and in the hall, and the crew
## around their ship. The feet are at the origin and they look along -z.
##
## The body is a set of pieces (PilotBody) that only ever turn round their joints. What an act
## looks like is written down as a pose: where the hips, hands and feet are and which way things
## point, see the enum below. Elbows and knees follow from that, and so going from one act to
## another is only going from one pose to the other. The feet stay where they were put down and
## step after the body when it is moved, by walk_to() or by whatever this is a child of.

## What there is to do. "sit" is the only one whose origin is not between the feet: there it is
## the floor under the seat.
const ACTS: Array[String] = ["stand", "think", "weld", "kneel", "wrench", "lift", "wipe", "tablet", "sit", "fly", "cover", "wave",
	"easy", "lean", "guard", "lounge", "nap", "floor", "crouch", "stretch", "touch", "rest"]
## How long one act takes to go over into the next, and how long the helmet takes (s).
const BLEND := 0.25
## The longest it takes from one thing to the next, as from the floor to their feet.
const BLEND_MOST := 1.3
const COVER := 0.85
const WALK := 1.35
const SPEED_UP := 3.2
const TURNING := 5.0
## The share of a double step that a foot is in the air.
const SWING := 0.4
## How far ahead of them and behind them a foot gets at most (m, with legs of the usual length), so
## that nobody sinks into a step. Whoever is faster than that has both feet off the ground at times.
const STEP := 0.36
## How fast the head turns at most (radians per second), and how far it goes back from the chest.
const HEAD_SPEED := 2.8
const NECK_BACK := 0.75
const FAR_AWAY := Vector3.INF

## What a pose is made of, all in the space of the body. Turns are pitch, yaw and roll, and a
## hand has where its wrist is, where the fingers point and where the thumb points.
enum { HIPS, HIPS_TURN, CHEST_TURN, HEAD_TURN, HAND_L, HAND_R, POINT_L, POINT_R, THUMB_L, THUMB_R, ELBOW_L, ELBOW_R, FOOT_L, FOOT_R, FOOT_TURN_L, FOOT_TURN_R, KNEE_L, KNEE_R, POSE }
enum Fist { LOOSE, GRIP, FLAT }
## How the left and the right hand are held in each act.
const FISTS := {
	"stand": [Fist.LOOSE, Fist.LOOSE], "think": [Fist.LOOSE, Fist.LOOSE], "weld": [Fist.GRIP, Fist.GRIP], "kneel": [Fist.LOOSE, Fist.GRIP], "wrench": [Fist.LOOSE, Fist.GRIP],
	"lift": [Fist.FLAT, Fist.FLAT], "wipe": [Fist.LOOSE, Fist.FLAT], "tablet": [Fist.FLAT, Fist.LOOSE], "sit": [Fist.LOOSE, Fist.LOOSE], "fly": [Fist.GRIP, Fist.GRIP], "cover": [Fist.FLAT, Fist.FLAT], "wave": [Fist.LOOSE, Fist.FLAT],
}
## The women who have more to take off than a mask, and hold it under the arm as the men do.
const CARRIED: Array[String] = ["pilot_braid", "pilot_braid_white", "pilot_valkyrie", "pilot_outlaw", "pilot_queen"]
## Where the middle of a closed hand is, as a right one.
const PALM := Vector3(-0.032, -0.084, 0.0)

static var _spark: BoxMesh

## The helmet or mask has come off or is on, after act("cover"). look.covered says which.
signal cover_changed

## Who it is: {"pilot": id of Portraits.PILOTS, "woman": bool, "covered": bool} for the player,
## with "head" if they have picked another face (PilotLooks.FULL), or
## {"crew": Color, "woman": bool, "seed": int} for somebody of their crew, or
## {"racer": id of RacerLooks.FACES, "covered": bool} for one of the other racers.
var look := {}
## What they stand on, if it moves and carries them along. Without it that is the world, and
## they walk along when what they are a child of turns.
var ground: Node3D

var _bones := PilotBody.bones(false)
## How much bigger or smaller than its shapes the body is.
var _size := 1.0
var _body := Node3D.new()
var _parts: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []
var _shapes: Array[ArrayMesh] = []
var _face := MeshInstance3D.new()
var _cover := MeshInstance3D.new()
var _mask := MeshInstance3D.new()
var _band := MeshInstance3D.new()
var _tool := MeshInstance3D.new()
## What their hands do besides the act and what is in them, see hold(). Then which hand has it, or
## -1 for both, how it is turned, and how far from that hand or, for both, where it is.
var _does := ""
var _held: Mesh
var _held_by := 1
var _held_turn := Basis.IDENTITY
var _held_off := Vector3.ZERO
## What they point at, in the space of the body.
var _look_at_ship := FAR_AWAY
## A second thing they use, which stands beside them in between, and the smoke of whoever smokes.
var _second: MeshInstance3D
var _second_at := Transform3D.IDENTITY
var _smoke: CPUParticles3D
var _breathes_out := false
var _from_lips := false
var _flame: MeshInstance3D
var _light: OmniLight3D
var _sparks: CPUParticles3D
var _seen: VisibleOnScreenNotifier3D

## How far they lie back to "fly", in radians.
var lean := 0.4

## Which way what they work at faces there (in the parent's space), so that a flat hand lies on
## it. ZERO is a wall in front of them.
var surface := Vector3.ZERO

var _act := "stand"
var _at := FAR_AWAY
var _spot := Vector3.ZERO
var _salt := 0.0
var _time := 0.0
var _since := 9.0
var _blend := BLEND
## Whether it is still open how long the change takes, and whether they were on a seat before it.
var _measures := false
## Frames left in which it isn't known yet whether anybody sees them, see _mind_screen().
var _unsure := 0
var _sat := false
## The pose they are in, the one it comes from, and the one the act wants.
var _pose := PackedVector3Array()
var _from := PackedVector3Array()
var _goal := PackedVector3Array()
var _step_pose := PackedVector3Array()
## How they looked in the last frame.
var _shown := PackedVector3Array()
var _gaze := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_left := 2.0
## For acts that aren't always the same: which way of it, and until when.
var _way := 0
var _way_left := 8.0
var _weight := 1.0
var _stroke := 0.0
var _burning := false
var _burn_left := 0.6
var _mask_up := 1.0
## What comes off, in their hands: how wide that is to each side, and whether it is only a mask.
var _loose := MeshInstance3D.new()
var _loose_half := 0.12
var _loose_low := -0.135
var _is_mask := false
var _wears_mask := false
var _putting_on := false
var _tucked := false

var _goal_yaw := INF
var _veer := 0.0
var _end := FAR_AWAY
var _then := Callable()
var _pace := 0.0
## How the body moves over the ground, and how much of that is a walk.
var _was := FAR_AWAY
var _flow := Vector3.ZERO
var _walk := 0.0
var _phase := 0.0
var _on_the_way := false
var _feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_yaw: Array[float] = [0.0, 0.0]
var _yaw_from: Array[float] = [0.0, 0.0]
var _lifted: Array[float] = [1.0, 1.0]
var _ahead: Array[float] = [0.0, 0.0]
## Who walks for them, if they are one of the racers with a walk of their own, and whether they do just now.
var _gait: PilotGait
## Tells how high a step of some stairs is at a spot, see PilotWalk.treads.
var treads := Callable()
var _lent := false


static func make(who: Dictionary) -> PilotFigure:
	var made := PilotFigure.new()
	made.wear(who)
	return made


## Makes the shapes ahead, on any thread, and what these people wear. Each of them is what
## wear() takes.
static func make_ahead(people: Array[Dictionary] = []) -> void:
	PilotBody.make_ahead()
	PilotGear.make_ahead()
	for who in people:
		_outfit(who, false)


## The pieces of somebody's body in their colors, then their bare head and their cover. The one
## slow part of dressing them, kept once it is made.
static func _outfit(who: Dictionary, masked: bool) -> Array:
	if who.has("racer"):
		return RacerLooks.outfit(str(who.racer))
	var crew := who.has("crew")
	var woman := _is_woman(who)
	var tones := PackedColorArray()
	if crew:
		return [PilotBody.dressed(woman, true, crew_tones(who)), PilotGear.crew_head(woman, int(who.get("seed", 0)), who.crew, masked), null]
	var pilot := str(who.get("pilot", Portraits.MASKED))
	var head := str(who.get("head", ""))
	var colors := PilotLooks.of(pilot, woman, head)
	for part: String in ["suit", "second", "trim", "gloves", "boots", "skin", "", "neck", "sleeves", "metal"]:
		var color: Color = colors[part] if part != "" else PilotBody.SOLE
		tones.append(color)
	var cover := PilotLooks.cover(pilot)
	if cover == null:
		cover = PilotGear.plain_helmet(tones[PilotBody.Tone.SUIT], tones[PilotBody.Tone.TRIM])
	var bare := PilotLooks.bare(pilot, woman, head)
	if bare == null:
		var hair: Color = colors.hair
		bare = PilotGear.plain_head(woman, tones[PilotBody.Tone.SKIN], hair)
	return [PilotBody.dressed(woman, false, tones), bare, cover]


## The colors of somebody of a crew, see PilotBody.Tone.
static func crew_tones(who: Dictionary) -> PackedColorArray:
	var color: Color = who.crew
	var skin := PilotGear.skin_of(_is_woman(who), int(who.get("seed", 0)))
	return PackedColorArray([color, Color("2e323c"), Color("d5dade"), Color("4a4038"), Color("2b2724"), skin, PilotBody.SOLE, skin, color, PilotGear.IRON])


## The shapes stand 1.81 and 1.71 m tall. People are as tall as they are on average: 1.75 m for
## men and 1.62 m for women, without hair or a helmet.
static func _tall(woman: bool) -> float:
	return 1.62 / 1.71 if woman else 1.75 / 1.81


## How high the middle of their head is while they stand (m).
static func eyes_of(woman: bool) -> float:
	return (1.6 if woman else 1.7) * _tall(woman)


static func _is_woman(who: Dictionary) -> bool:
	if who.has("racer"):
		return RacerLooks.is_woman(str(who.racer))
	return who.get("woman", false) if who.has("crew") else Portraits.is_woman(who)


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_body)
	for i in PilotBody.Piece.HAND_L:
		_parts.append(_piece())
	for i in 2:
		_hands.append(_piece())
	for node: MeshInstance3D in [_face, _cover, _loose, _mask, _band, _tool]:
		node.material_override = GarageKit.paint()
		_body.add_child(node)
	_loose.hide()
	_mask.hide()
	_band.hide()
	_tool.hide()
	for pose: PackedVector3Array in [_pose, _from, _goal, _step_pose]:
		pose.resize(POSE)
	_mind_screen()


## Finds out from now on whether anybody sees them. One that has been in the tree before never
## tells again, so there is a new one whenever they are put under another node.
func _mind_screen() -> void:
	if _unsure:
		_unsure = 4
	if _seen:
		_seen.queue_free()
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(Vector3(-1.0, -0.1, -1.0), Vector3(2.0, 2.5, 2.0))
	_seen.screen_entered.connect(_wake)
	_seen.screen_exited.connect(_wake)
	add_child(_seen)


func _piece() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.material_override = GarageKit.paint()
	_body.add_child(made)
	return made


func _ready() -> void:
	# Whatever they were told before they got here, they have been doing for a while.
	if _at != FAR_AWAY:
		_face_to(_at)
	if _goal_yaw != INF and _end == FAR_AWAY:
		rotation.y = _goal_yaw
	_was = FAR_AWAY
	_since = maxf(_since, BLEND)
	_process(0.0)
	_wake()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_wake()
	elif what == NOTIFICATION_EXIT_TREE and is_processing():
		# Under another node in a moment, and they go on with what they do until then.
		_unsure = 4
	elif what == NOTIFICATION_ENTER_TREE and is_node_ready():
		_mind_screen.call_deferred()


## Nobody moves whom nobody sees, unless they are on their way somewhere or have the helmet
## in their hands.
func _wake() -> void:
	if _lent:
		set_process(false)
		return
	var busy := _end != FAR_AWAY or _act == "cover" and _since < COVER or _unsure > 0
	set_process(busy or _seen.is_on_screen() and is_visible_in_tree())
	if not is_processing() and (_since < _blend or _walk > 0.0 or _goal_yaw != INF and absf(angle_difference(rotation.y, _goal_yaw)) > 0.05):
		_settle.call_deferred()


## Whoever is out of sight gets to where they should be at once, so that nobody is ever found
## halfway between two things, such as standing in what they sit on.
func _settle() -> void:
	if is_processing() or not is_inside_tree() or _lent:
		return
	if _goal_yaw != INF:
		rotation.y = _goal_yaw
	_walk = 0.0
	_was = FAR_AWAY
	_since = maxf(_since, _blend)
	_process(0.0)


# --- Who it is ---

## Dresses them as somebody else, or puts the helmet on or takes it off.
func wear(who: Dictionary) -> void:
	look = who.duplicate()
	_bones = PilotBody.bones(_is_woman(who))
	_size = _tall(_bones.woman)
	if who.has("racer"):
		_bones = RacerBody.bones(str(who.racer))
		_size *= RacerBody.build(str(who.racer), "tall")
		# So that they stand in the way they like, see act().
		_salt = RacerBody.build(str(who.racer), "way") * 0.33 + 0.02
		_way = int(RacerBody.build(str(who.racer), "way"))
	_body.scale = Vector3.ONE * _size
	if who.has("crew"):
		var number: int = who.get("seed", 0)
		_salt = number * 1.7 + 0.4
	var outfit := _outfit(who, _wears_mask)
	_shapes = outfit[0]
	_face.mesh = outfit[1]
	_cover.mesh = outfit[2]
	for i in _parts.size():
		_parts[i].mesh = _shapes[i]
	_tucked = false
	if _act == "weld":
		_take_mask()
	_show_head()
	_show_fists()
	if is_inside_tree():
		_since = maxf(_since, _blend)
		_process(0.0)


## Whether their helmet or mask is on. It is unless somebody says otherwise: a bare face is only
## for the player's own shed.
func _is_covered() -> bool:
	return look.get("covered", true) and not look.has("crew")


func _show_head() -> void:
	var covered := _is_covered()
	_face.visible = not covered
	_cover.visible = covered
	_loose.visible = _tucked
	_parts[PilotBody.Piece.NECK].mesh = _shapes[PilotBody.Piece.COVERED_NECK if covered else PilotBody.Piece.NECK]
	var masked := _wears_mask and not covered
	_mask.visible = masked
	_band.visible = masked and not look.has("crew")


func _show_fists() -> void:
	var fists: Array = PilotPoses.FISTS.get(_does, FISTS.get(_act, [Fist.LOOSE, Fist.LOOSE])) if _walk < 0.5 else [Fist.LOOSE, Fist.GRIP if _tool.visible else Fist.LOOSE]
	if _act == "cover" and _since >= COVER:
		fists = [Fist.LOOSE, Fist.LOOSE]
	for side in 2:
		var fist: int = fists[side]
		_hands[side].mesh = _shapes[PilotBody.Piece.HAND_L + fist * 2 + side]


# --- What they do ---

## Starts doing something, at a spot in the parent's space if it is done to something. Their
## pose goes over into it by itself. See ACTS for what there is.
func act(what: String, at := FAR_AWAY) -> void:
	if not what in ACTS:
		what = "stand"
	var same := what == _act and what != "cover"
	_at = at
	if not same:
		_go_over(BLEND)
		_sat = _act in ["sit", "rest", "lounge"]
		_measures = is_node_ready() and what != "cover"
		if not is_node_ready():
			_since = BLEND
		_act = what
		_way = posmod(int(_salt * 3.1), 3)
		_stroke = 0.0
		_burn_left = 0.5
		_tucked = false
		if what == "cover":
			_putting_on = not _is_covered()
			if look.has("crew") or look.get("pilot", "") in Portraits.OWN_HEAD:
				_act = "stand"
			else:
				var pilot := str(look.get("pilot", Portraits.MASKED))
				_loose.mesh = RacerLooks.loose(str(look.racer)) if look.has("racer") else PilotLooks.loose(pilot)
				var box := _loose.mesh.get_aabb()
				_loose_half = clampf(box.size.x * 0.5, 0.07, 0.15) * _bones.head
				_loose_low = box.position.y * _bones.head
				_is_mask = pilot in Portraits.WOMEN and not pilot in CARRIED
		if what == "weld":
			_take_mask()
		elif what != "weld" and not look.has("crew"):
			_wears_mask = false
		_show_head()
		_show_tool()
		_show_fists()
	if at != FAR_AWAY and _end == FAR_AWAY:
		_face_to(at)
	if is_node_ready():
		_wake()


## Whoever has nothing over their face yet gets a welding mask.
## Gives their hands something of their own to do, whatever the body is at. See PilotPoses.hands()
## for what there is. Nothing ends it.
func hold(what: String, thing: Mesh = null) -> void:
	if what != _does or thing != _held:
		_go_over(BLEND if is_node_ready() else 0.001)
		_measures = is_node_ready()
	_does = what
	_held = thing
	if what == "pour" and _second == null:
		_second = MeshInstance3D.new()
		_second.mesh = PilotProps.mesh("whiskey")
		_second.material_override = GarageKit.paint()
		_second.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(_second)
	if what in ["smoke", "pipe"]:
		_add_smoke()
	_show_tool()
	_show_fists()


## Has something between the lips from now on that burns, whatever the hands do.
func light_up(thing: Mesh) -> void:
	_from_lips = true
	if _second == null:
		_second = MeshInstance3D.new()
		_second.material_override = GarageKit.paint()
		_second.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(_second)
	_second.mesh = thing
	_add_smoke()


func _add_smoke() -> void:
	if _smoke == null:
		_smoke = PilotProps.smoke()
		_body.add_child(_smoke)


func _take_mask() -> void:
	if _is_covered() or _wears_mask:
		return
	_wears_mask = true
	_mask_up = 1.0
	_mask.mesh = PilotGear.mask()
	if look.has("crew"):
		_face.mesh = _outfit(look, true)[1]
	else:
		_band.mesh = PilotGear.band()


## Walks there (in the parent's space), and calls `then` on arriving.
func walk_to(at: Vector3, then := Callable()) -> void:
	_end = at
	_then = then
	_pace = maxf(_pace, 0.2)
	if is_node_ready():
		_wake()


## Walks along these corners, and then looks that way (rad, or INF for however they come).
func walk_along(route: Array[Vector3], face := INF, then := Callable()) -> void:
	if PilotGait.of(look) != "":
		if _gait == null:
			_gait = PilotGait.new(self)
			add_child(_gait)
		_gait.go(route, face, then)
	elif route.is_empty():
		if then.is_valid():
			then.call()
	else:
		walk_to(route[0], walk_along.bind(route.slice(1), face, then))


## Whether they are done with getting from one thing to the next.
func is_settled() -> bool:
	return not is_processing() or _since >= _blend and _goal_yaw == INF and _end == FAR_AWAY and _walk <= 0.0


## While a PilotPerson walks for them, nobody sees this body.
func lend(away: bool) -> void:
	_lent = away
	_body.visible = not away
	_wake()


## Is just as that PilotPerson is now, which has walked for them, and goes on from there.
func go_on_like(other: PilotPerson) -> void:
	_body.rotation.y = 0.0
	_veer = 0.0
	_walk = 0.0
	_flow = Vector3.ZERO
	_on_the_way = false
	_end = FAR_AWAY
	_goal_yaw = INF
	_lifted = [1.0, 1.0]
	_was = FAR_AWAY
	var at := other._gp
	var turn := other._gq
	var pose := _pose.duplicate()
	pose[HIPS] = at[PilotRig.Bone.HIPS]
	pose[HIPS_TURN] = Basis(turn[PilotRig.Bone.HIPS]).get_euler()
	pose[CHEST_TURN] = Basis(turn[PilotRig.Bone.CHEST]).get_euler()
	pose[HEAD_TURN] = Basis(turn[PilotRig.Bone.HEAD]).get_euler()
	_gaze = Vector2(pose[HEAD_TURN].x, pose[HEAD_TURN].y)
	for side in 2:
		var arm := PilotRig.Bone.ARM_L + side * PilotRig.ARM
		var leg := PilotRig.Bone.THIGH_L + side * PilotRig.LEG
		pose[HAND_L + side] = at[arm + 2]
		pose[POINT_L + side] = turn[arm + 2] * Vector3.DOWN
		pose[THUMB_L + side] = turn[arm + 2] * Vector3.FORWARD
		pose[ELBOW_L + side] = at[arm + 1] - (at[arm] + at[arm + 2]) * 0.5 + turn[arm + 1] * Vector3.BACK * 0.02
		pose[FOOT_L + side] = (at[leg + 2] - Vector3(0.0, _bones.ankle, 0.0)) * Vector3(1.0, 0.0, 1.0)
		pose[FOOT_TURN_L + side] = Basis(turn[leg + 2]).get_euler()
		pose[KNEE_L + side] = at[leg + 1] - (at[leg] + at[leg + 2]) * 0.5 + turn[leg] * Vector3.FORWARD * 0.05
	_pose = pose
	_goal = pose.duplicate()
	_shown = pose.duplicate()
	_from = pose.duplicate()
	_since = 0.0
	_blend = 0.6
	if is_inside_tree():
		var now := _to_ground()
		_was = now.origin
		_set_down(now)


func _go_over(time: float) -> void:
	_from = _pose.duplicate()
	if _walk > 0.0 and _shown.size() == POSE:
		# On from how they look in the middle of a step. The feet see to themselves.
		for i in POSE:
			if not i in [FOOT_L, FOOT_R, FOOT_TURN_L, FOOT_TURN_R]:
				_from[i] = _shown[i]
	_since = 0.0
	_blend = time


## How long it takes from what they did to what they do now, by how far the body has to go.
func _time_over() -> float:
	var hips := absf(_from[HIPS].y - _goal[HIPS].y)
	var hands := maxf(_from[HAND_L].distance_to(_goal[HAND_L]), _from[HAND_R].distance_to(_goal[HAND_R]))
	return clampf(0.3 + hips * 1.5 + hands * 0.5, BLEND, BLEND_MOST)


## How fast somebody can go yet who was told to walk (0 to 1). From the floor they get up first,
## and off a seat they come forward while they rise.
func readiness() -> float:
	if not is_processing() or _since >= _blend or _from[HIPS].y > _bones.hip * 0.88:
		return 1.0
	var up := smoothstep(0.6, 1.0, _since / _blend)
	return maxf(up, 0.45) if _sat else up


## A pose on the way from one to another. Hands turn over instead of going through themselves.
static func _between(from: PackedVector3Array, to: PackedVector3Array, share: float) -> PackedVector3Array:
	var made := from.duplicate()
	for i in POSE:
		made[i] = from[i].lerp(to[i], share)
	for side in 2:
		var turn := _hand_basis(from[POINT_L + side], from[THUMB_L + side]).slerp(_hand_basis(to[POINT_L + side], to[THUMB_L + side]), share)
		made[POINT_L + side] = -turn.y
		made[THUMB_L + side] = -turn.z
	return made


func _face_to(at: Vector3) -> void:
	var way := at - position
	if Vector2(way.x, way.z).length() > 0.15:
		_goal_yaw = atan2(-way.x, -way.z)


func _show_tool() -> void:
	var mesh: ArrayMesh = null
	match _act:
		"weld": mesh = PilotGear.torch()
		"wrench", "kneel": mesh = PilotGear.wrench()
		"wipe": mesh = PilotGear.rag()
		"tablet": mesh = PilotGear.tablet()
	if _does:
		mesh = _held
	_tool.mesh = mesh
	_tool.visible = mesh != null
	if _act == "weld" and _light == null:
		_add_fire()


# --- Every frame ---

func _process(delta: float) -> void:
	if _unsure > 0:
		_unsure -= 1
		if _unsure == 0:
			_wake()
	_time += delta
	_since += delta
	_travel(delta)
	_feel(delta)
	_spot = _body.transform.affine_inverse() * (transform.affine_inverse() * _at) if _at != FAR_AWAY else FAR_AWAY
	_choose(delta)
	_wish(delta)
	if _measures:
		_measures = false
		if is_processing():
			_blend = _time_over()
	var share := smoothstep(0.0, 1.0, minf(_since / _blend, 1.0))
	_pose = _goal.duplicate() if share >= 1.0 else _between(_from, _goal, share)
	if share < 1.0:
		# Hands go round the body and not through it.
		for side in 2:
			var far := _from[HAND_L + side].distance_to(_goal[HAND_L + side])
			_pose[HAND_L + side] += Vector3(0.12 if side else -0.12, 0.0, -0.3) * minf(far, 0.8) * sin(PI * share)
	var shown := _pose
	if _walk > 0.0:
		_stride()
		shown = _between(_pose, _step_pose, smoothstep(0.0, 1.0, _walk))
	_put_feet(delta, shown)
	_pose_body(shown)
	_shown = shown
	_work(delta)


## Goes on towards where walk_to() leads, and turns to what they do.
func _travel(delta: float) -> void:
	if _end != FAR_AWAY:
		var left := _end - position
		var far := Vector2(left.x, left.z).length()
		if far > 0.02:
			_goal_yaw = atan2(-left.x, -left.z)
			var off := absf(angle_difference(rotation.y, _goal_yaw))
			var most := minf(WALK, sqrt(2.0 * SPEED_UP * far) + 0.05) * clampf(1.3 - off, 0.1, 1.0)
			_pace = move_toward(_pace, most * readiness(), SPEED_UP * delta)
			position += left * minf(_pace * delta / far, 1.0)
		else:
			position = _end
			_end = FAR_AWAY
			_pace = 0.0
			_goal_yaw = rotation.y
			if _at != FAR_AWAY:
				_face_to(_at)
			var then := _then
			_then = Callable()
			if then.is_valid():
				then.call()
			_wake()
	if _goal_yaw != INF:
		var off := angle_difference(rotation.y, _goal_yaw)
		rotation.y += clampf(off * minf(9.0 * delta, 1.0), -TURNING * delta, TURNING * delta)
		if absf(off) < 0.002 and _end == FAR_AWAY:
			rotation.y = _goal_yaw
			_goal_yaw = INF


## Stands on this from now on, with their feet where they are.
func stand_on(what: Node3D) -> void:
	if what == ground:
		return
	var before := ground.global_transform if is_instance_valid(ground) else Transform3D.IDENTITY
	ground = what
	keep_feet(before)


## Their feet stay where they are although the ground has moved under them, which was there `before`.
func keep_feet(before: Transform3D) -> void:
	if _was == FAR_AWAY or not is_inside_tree():
		return
	var turned := (ground.global_transform.affine_inverse() if is_instance_valid(ground) else Transform3D.IDENTITY) * before
	var yaw := turned.basis.get_euler().y
	_was = turned * _was
	_flow = turned.basis * _flow
	for side in 2:
		_feet[side] = turned * _feet[side]
		_foot_from[side] = turned * _foot_from[side]
		_foot_yaw[side] += yaw
		_yaw_from[side] += yaw


func _to_ground() -> Transform3D:
	var world := _body.global_transform
	return ground.global_transform.affine_inverse() * world if is_instance_valid(ground) else world


## How they are moved over the ground, whoever does it. From a slow walk on they turn to where
## they are going.
func _feel(delta: float) -> void:
	if not is_inside_tree():
		return
	var now := _to_ground()
	if _was == FAR_AWAY or now.origin.distance_to(_was) > 0.1 + 14.0 * delta:
		_was = now.origin
		_flow = Vector3.ZERO
		_lifted = [1.0, 1.0]
		_set_down(now)
	if delta <= 0.0:
		return
	var flow := (now.origin - _was) / delta
	_was = now.origin
	flow.y = 0.0
	_flow = _flow.lerp(flow, 1.0 - exp(-14.0 * delta))
	var fast := _flow.length()
	var walks := fast > (0.3 if _walk > 0.0 else 0.4)
	_walk = move_toward(_walk, 1.0 if walks else 0.0, delta / 0.4)
	if _walk > 0.0 and _walk < 0.6:
		_show_fists()
	var veer := 0.0
	if walks:
		var way := now.basis.inverse() * _flow
		veer = wrapf(_veer + atan2(-way.x, -way.z), -PI, PI)
	_veer = wrapf(_veer + angle_difference(_veer, veer) * (1.0 - exp(-7.0 * delta)), -PI, PI)
	_body.rotation.y = _veer


## Small decisions that keep them from doing the same thing all the time.
func _choose(delta: float) -> void:
	_way_left -= delta
	if _way_left <= 0.0:
		_way_left = randf_range(25.0, 50.0)
		if _act in ["stand", "sit"] and _walk <= 0.0 and _since > 1.0:
			_way = (_way + randi_range(1, 2)) % 3
			_go_over(0.9)
			_weight = -_weight
		elif _act == "think" and _since > 1.0:
			_go_over(0.7)
			_weight = -_weight
	_glance_left -= delta
	if _glance_left <= 0.0:
		var away := _glance == Vector2.ZERO
		_glance_left = randf_range(0.7, 1.5) if away else randf_range(2.5, 6.0)
		_glance = Vector2(randf_range(-0.12, 0.08), randf_range(0.2, 0.55) * (1.0 if randf() < 0.5 else -1.0)) if away else Vector2.ZERO


## A slow wander between -1 and 1 that doesn't come round again.
func _drift(speed: float, salt: float) -> float:
	var t := _time * speed + _salt * 5.0 + salt * 2.3
	return (sin(t) + sin(t * 1.618 + salt) * 0.7 + sin(t * 0.377) * 0.5) / 2.2


# --- Poses ---

## The pose the act wants now goes into _goal.
func _wish(delta: float) -> void:
	_rest()
	match _act:
		"stand": _stand()
		"think": _think()
		"weld": _weld()
		"wrench": _wrench(delta)
		"kneel": _kneel(delta)
		"lift": _lift()
		"wipe": _wipe()
		"tablet": _tablet()
		"sit": _sit()
		"fly": _fly()
		"cover": _change_cover()
		"wave": _wave()
		_: PilotPoses.body(self, _act)
	if _does:
		PilotPoses.hands(self, _does)
	_look_there(delta)


## Standing easy with the arms down, which all others start from.
func _rest() -> void:
	var her := _bones.woman
	var breath := sin(_time * 1.55 + _salt)
	var sway := _drift(0.45, 1.0)
	_goal[HIPS] = Vector3(sway * 0.008, _bones.hip - 0.006, _drift(0.37, 2.0) * 0.006)
	_goal[HIPS_TURN] = Vector3(0.0, _drift(0.3, 3.0) * 0.03, sway * 0.012)
	_goal[CHEST_TURN] = Vector3(0.015 + breath * 0.008, _drift(0.33, 4.0) * 0.045, -sway * 0.012)
	var stance := 0.075 if her else 0.135
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_goal[FOOT_L + side] = Vector3(out * stance, 0.0, -0.01 * out)
		_goal[FOOT_TURN_L + side] = Vector3(0.0, -out * (0.16 if her else 0.24), 0.0)
		_goal[KNEE_L + side] = Vector3(out * 0.12, 0.0, -1.0)
		_hang(side, 0.0)


func _hang(side: int, forward: float) -> void:
	var out := -1.0 if side == 0 else 1.0
	var long := _bones.arm + _bones.forearm
	var swing := forward + _drift(0.6, 6.0 + side) * 0.02
	_goal[HAND_L + side] = _shoulder(_goal, side) + Vector3(out * (0.075 if _bones.woman else 0.07), -long * 0.965 * cos(swing), -0.045 - long * sin(swing))
	_goal[POINT_L + side] = Vector3(-out * 0.08, -1.0, -0.2 - swing)
	_goal[THUMB_L + side] = Vector3(-out * 0.35, 0.0, -1.0)
	_goal[ELBOW_L + side] = Vector3(out * 0.45, 0.0, 1.0)


static func _waist_of(pose: PackedVector3Array, bones: PilotBody.Bones) -> Transform3D:
	return Transform3D(Basis.from_euler(pose[CHEST_TURN]), pose[HIPS] + Basis.from_euler(pose[HIPS_TURN]) * Vector3(0.0, bones.waist, 0.0))


func _shoulder(pose: PackedVector3Array, side: int) -> Vector3:
	return _waist_of(pose, _bones) * (_bones.shoulder * Vector3(-1.0 if side == 0 else 1.0, 1.0, 1.0))


## The middle of the head, if it is held straight.
func _head_spot(pose: PackedVector3Array) -> Vector3:
	return _waist_of(pose, _bones) * (_bones.neck + Vector3(0.0, _bones.throat + 0.13 * _bones.head, -0.012))


## Puts the weight on one leg: that hip goes out and up, and the other foot rests.
func _lean_on(side: float, much: float) -> void:
	_goal[HIPS] += Vector3(side * 0.035 * much, -0.004, 0.0)
	_goal[HIPS_TURN] += Vector3(0.0, -side * 0.08 * much, side * 0.095 * much)
	_goal[CHEST_TURN] += Vector3(0.0, side * 0.04 * much, -side * 0.045 * much)
	var free := 0 if side > 0.0 else 1
	_goal[FOOT_L + free] += Vector3(-side * 0.04 * much, 0.0, -0.09 * much)
	_goal[FOOT_TURN_L + free] += Vector3(0.0, side * 0.3 * much, 0.0)
	_goal[KNEE_L + free] += Vector3(-side * 0.2 * much, 0.0, 0.0)


func _hand_on_hip(side: int) -> void:
	var out := -1.0 if side == 0 else 1.0
	var turn := Basis.from_euler(_goal[HIPS_TURN])
	_goal[HAND_L + side] = _goal[HIPS] + turn * Vector3(out * (_bones.side + 0.034), _bones.waist * (0.62 if _bones.woman else 0.72), 0.045)
	_goal[POINT_L + side] = turn * Vector3(-out * 0.32, -0.42, -1.0)
	_goal[THUMB_L + side] = Vector3(-out * 0.2, 1.0, -0.2)
	_goal[ELBOW_L + side] = Vector3(out * 1.0, -0.15, 0.42)


func _stand() -> void:
	var her := _bones.woman
	if her:
		_lean_on(_weight, 1.0)
		var free := 0 if _weight > 0.0 else 1
		if _way == 0:
			_hand_on_hip(1 - free)
		elif _way == 1:
			_hand_on_hip(0)
			_hand_on_hip(1)
	else:
		_lean_on(_weight, 0.35)
		if _way == 0:
			_hand_on_hip(0)
			_hand_on_hip(1)
		elif _way == 1:
			_cross_arms()


func _cross_arms() -> void:
	var chest := _waist_of(_goal, _bones)
	var s := 0.86 if _bones.woman else 1.0
	_goal[CHEST_TURN] += Vector3(0.03, 0.0, 0.0)
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var upper := side == 1
		_goal[HAND_L + side] = chest * (Vector3(-out * (0.115 if upper else 0.085), 0.205 if upper else 0.15, (-0.215 if upper else -0.185) - _bones.front) * s)
		_goal[POINT_L + side] = Vector3(-out, 0.18 if upper else 0.3, 0.32 if upper else 0.1)
		_goal[THUMB_L + side] = Vector3(-out * 0.2, 1.0, 0.0)
		_goal[ELBOW_L + side] = Vector3(out * 0.8, -0.75, 0.05)


func _think() -> void:
	_lean_on(_weight, 1.0 if _bones.woman else 0.5)
	_goal[CHEST_TURN] += Vector3(-0.05, 0.0, 0.0)
	var chest := _waist_of(_goal, _bones)
	var s := 0.88 if _bones.woman else 1.0
	# One arm across, the other elbow on it.
	_goal[HAND_L] = chest * (Vector3(0.05, 0.07, -0.2) * s)
	_goal[POINT_L] = Vector3(1.0, 0.05, -0.1)
	_goal[THUMB_L] = Vector3(0.0, 1.0, -0.1)
	_goal[ELBOW_L] = Vector3(-0.8, -0.8, 0.1)
	var chin := _head_spot(_goal) + Vector3(0.0, -0.125 * _bones.head, -0.085 * _bones.head)
	var tap := maxf(_drift(1.9, 7.0) - 0.5, 0.0) * 0.02
	_goal[HAND_R] = chin + Vector3(0.05, -0.128, -0.022 - tap) * s
	_goal[POINT_R] = Vector3(-0.42, 0.85, 0.12)
	_goal[THUMB_R] = Vector3(-0.35, 0.2, 1.0)
	_goal[ELBOW_R] = Vector3(0.15, -1.0, -0.25)


## Where the work is, and leaning towards it if it is far. `reach` is how far from the shoulder
## the wrist is that works at it.
func _work_at(high: float, reach: float) -> Vector3:
	var a := _spot
	if a == FAR_AWAY:
		a = Vector3(0.0, high * _bones.hip / 0.92, -0.6)
	var from := _shoulder(_goal, 1) * Vector3(0.0, 1.0, 1.0)
	var need := (a - from).length() - reach
	var lean := clampf(need, -0.06, 0.26)
	_goal[HIPS] += Vector3(0.0, -0.01, -0.3 * lean)
	var down := clampf((from.y - a.y) * 0.22, -0.06, 0.2)
	_goal[CHEST_TURN] += Vector3(-0.07 - maxf(lean, 0.0) * 1.7 - down, 0.0, 0.0)
	_goal[HIPS_TURN] += Vector3(-0.03 - maxf(lean, 0.0) * 0.5, 0.0, 0.0)
	return a


## A stance to work in, one foot ahead.
func _brace() -> void:
	var her := _bones.woman
	_goal[FOOT_L] = Vector3(-0.09 if her else -0.13, 0.0, -0.13)
	_goal[FOOT_R] = Vector3(0.1 if her else 0.15, 0.0, 0.12)
	_goal[FOOT_TURN_R] = Vector3(0.0, -0.45, 0.0)
	_goal[HIPS] += Vector3(_drift(0.5, 9.0) * 0.012, -0.022, 0.0)
	_goal[HIPS_TURN] += Vector3(0.0, -0.14, 0.03 if her else 0.0)


## Puts a tool in the right hand so that `end` of it, in the tool's space, is at `to`.
func _aim_tool(to: Vector3, end: Vector3, point: Vector3, thumb: Vector3) -> void:
	_goal[POINT_R] = point
	_goal[THUMB_R] = thumb
	_goal[HAND_R] = to - _hand_basis(point, thumb) * (PALM * _bones.hand + end)


static func _hand_basis(point: Vector3, thumb: Vector3) -> Basis:
	var y := -point.normalized()
	var x := y.cross(-thumb)
	x = x.normalized() if x.length_squared() > 0.0001 else y.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	return Basis(x, y, x.cross(y))


func _weld() -> void:
	_brace()
	var a := _work_at(1.2, 0.68)
	var to := a + Vector3(_drift(0.55, 1.0) * 0.035, _drift(0.4, 2.0) * 0.012, 0.012)
	if not _burning:
		to += Vector3(0.015, 0.015, 0.05)
	var from := _shoulder(_goal, 1)
	var way := (to - from).normalized()
	_aim_tool(to, PilotGear.TORCH_TIP, way + Vector3(-0.3, 0.12, 0.0), Vector3(-0.28, 1.0, -0.15))
	_goal[ELBOW_R] = Vector3(0.75, -0.65, 0.3)
	# The other hand steadies it from below.
	_goal[HAND_L] = _goal[HAND_R] + Vector3(-0.1, -0.055, 0.01) * _bones.hand
	_goal[POINT_L] = Vector3(0.62, 0.3, -0.75)
	_goal[THUMB_L] = Vector3(0.1, 1.0, 0.2)
	_goal[ELBOW_L] = Vector3(-0.75, -0.75, 0.2)


## A stroke with the wrench and back, and now and then a look at it. 0 is up and 1 is pulled.
func _pull(delta: float) -> float:
	_stroke += delta * (0.62 + 0.14 * _drift(0.7, 12.0))
	var t := fposmod(_stroke, 1.0)
	var pause := fposmod(_stroke, 5.0) > 4.0
	return 0.0 if pause else smoothstep(0.0, 0.55, t) - smoothstep(0.66, 0.96, t)


func _turn_bolt(a: Vector3, pulled: float) -> void:
	var turn := lerpf(0.5, -0.45, pulled)
	var handle := Vector3(cos(turn), sin(turn), 0.12)
	var lies := _surface_turn()
	_aim_tool(a + lies * Vector3(0, 0, 0.02), PilotGear.WRENCH_TIP, lies * Vector3(-0.1, 0.25, -1.0), lies * -handle)
	_goal[ELBOW_R] = Vector3(0.7, -0.8, 0.35) if surface == Vector3.ZERO else lies * Vector3(0.7, -0.4, 1.0)
	_goal[CHEST_TURN] += Vector3(-0.02 * pulled, -0.05 * pulled, -0.03 * pulled)
	_goal[HAND_L] = a + lies * Vector3(-0.12, -0.07, 0.105) * _bones.hand
	_goal[POINT_L] = lies * Vector3(0.62, 0.38, -0.7)
	_goal[THUMB_L] = lies * Vector3(0.3, 0.75, 0.6)
	_goal[ELBOW_L] = Vector3(-0.7, -0.85, 0.2) if surface == Vector3.ZERO else lies * Vector3(-0.7, -0.4, 1.0)


func _wrench(delta: float) -> void:
	_brace()
	_turn_bolt(_work_at(1.25, 0.56), _pull(delta))


func _kneel(delta: float) -> void:
	var s := _bones.hip / 0.92
	var her := _bones.woman
	_goal[HIPS] = Vector3(_drift(0.5, 9.0) * 0.012, 0.492 * s, 0.1)
	_goal[HIPS_TURN] = Vector3(-0.1, -0.12, 0.02)
	_goal[CHEST_TURN] = Vector3(-0.1 + sin(_time * 1.55 + _salt) * 0.01, 0.03, 0.0)
	_goal[FOOT_L] = Vector3(-0.09 if her else -0.14, 0.0, -0.25 * s)
	_goal[FOOT_TURN_L] = Vector3(0.0, 0.1, 0.0)
	_goal[KNEE_L] = Vector3(-0.12, 0.5, -1.0)
	_goal[FOOT_R] = Vector3(0.1, 0.115 * s, 0.41 * s)
	_goal[FOOT_TURN_R] = Vector3(-1.2, 0.0, 0.0)
	_goal[KNEE_R] = Vector3(0.05, -0.8, -0.6)
	var a := _work_at(0.55, 0.5)
	_goal[HIPS].y += 0.01
	_turn_bolt(a, _pull(delta))
	if a.y < 0.35 or _way == 1:
		# The other arm rests on the knee.
		_goal[HAND_L] = Vector3(-0.1, 0.56 * s, -0.3 * s)
		_goal[POINT_L] = Vector3(0.35, -0.35, -0.8)
		_goal[THUMB_L] = Vector3(0.9, 0.4, 0.1)
		_goal[ELBOW_L] = Vector3(-1.0, 0.1, 0.4)


func _lift() -> void:
	var her := _bones.woman
	_goal[FOOT_L] = Vector3(-0.1 if her else -0.16, 0.0, -0.1)
	_goal[FOOT_R] = Vector3(0.1 if her else 0.16, 0.0, 0.1)
	var a := _spot if _spot != FAR_AWAY else Vector3(0.0, 1.98 * _bones.hip / 0.92, -0.3)
	var push := _drift(0.8, 5.0)
	a += Vector3(_drift(0.5, 3.0) * 0.012, push * 0.01, 0.0)
	_goal[HIPS] += Vector3(0.0, push * 0.004, clampf(a.z * 0.2, -0.08, 0.04))
	_goal[CHEST_TURN] += Vector3(0.05 + clampf((a.z + 0.3) * 0.3, -0.15, 0.1), 0.0, 0.0)
	# Too high for them: up on the toes.
	var tall := _shoulder(_goal, 0).y + (_bones.arm + _bones.forearm) * 0.97 + 0.04
	var up := clampf((a.y - 0.035 - tall) / 0.09, 0.0, 1.0)
	_goal[HIPS].y += up * 0.085
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_goal[FOOT_TURN_L + side].x = -0.45 * up
		_goal[HAND_L + side] = a + Vector3(out * 0.19, -0.035, 0.085)
		_goal[POINT_L + side] = Vector3(out * 0.25, 0.28, -1.0)
		_goal[THUMB_L + side] = Vector3(out, 0.1, 0.2)
		_goal[ELBOW_L + side] = Vector3(out * 0.8, -0.5, -0.5)


## How a hand that lies on a wall in front of them has to turn to lie on the surface there.
func _surface_turn() -> Basis:
	if surface == Vector3.ZERO:
		return Basis.IDENTITY
	var way := ((transform * _body.transform).basis.inverse() * surface).normalized()
	return Basis(Quaternion(Vector3.BACK, way)) if way.z > -0.3 else Basis.IDENTITY


func _wipe() -> void:
	_brace()
	var a := _work_at(1.2, 0.58)
	# Round and round, wider and tighter, and now and then a rub at one spot.
	var t := _time * 4.2 + sin(_time * 0.9 + _salt) * 1.6
	var wide := 0.1 + 0.035 * _drift(0.6, 11.0)
	var rub := Vector3(cos(t) * wide * 1.25, sin(t) * wide, 0.0)
	var lies := _surface_turn()
	var to := a + lies * (rub + Vector3(0.05 * _drift(0.35, 8.0), 0.0, 0.0))
	_goal[POINT_R] = lies * Vector3(-0.3, 0.85, -0.35)
	_goal[THUMB_R] = lies * Vector3(-1.0, -0.2, 0.0)
	_goal[HAND_R] = to - _hand_basis(_goal[POINT_R], _goal[THUMB_R]) * (Vector3(-0.034, -0.08, 0.0) * _bones.hand)
	_goal[ELBOW_R] = Vector3(0.8, -0.8, 0.2) if surface == Vector3.ZERO else lies * Vector3(0.8, -0.3, 1.0)
	_goal[CHEST_TURN] += Vector3(rub.y * 0.12, rub.x * -0.25, rub.x * -0.12)
	_goal[HIPS] += Vector3(rub.x * 0.1, 0.0, 0.0)
	if _way == 1:
		_hand_on_hip(0)


func _tablet_spot() -> Transform3D:
	var chest := _waist_of(_goal, _bones)
	var s := 0.9 if _bones.woman else 1.0
	return Transform3D(Basis.from_euler(Vector3(-0.92, 0.12, 0.0)), chest * (Vector3(-0.01, 0.12, -0.33) * s) + Vector3(0, _drift(0.7, 3.0) * 0.006, 0))


func _tablet() -> void:
	_lean_on(_weight, 0.9 if _bones.woman else 0.4)
	var slab := _tablet_spot()
	_goal[POINT_L] = slab.basis * Vector3(1.0, 0.1, -0.15)
	_goal[THUMB_L] = slab.basis * Vector3(-0.1, 1.0, 0.0)
	_goal[HAND_L] = slab * Vector3(-0.155, -0.02, -0.03)
	_goal[ELBOW_L] = Vector3(-0.5, -1.0, 0.35)
	# Taps here and there, then waits.
	var beat := _time * 1.7 + _salt
	var here := floorf(beat)
	var spot := Vector2(sin(here * 12.9 + _salt) * 0.08, sin(here * 7.3) * 0.045)
	var before := Vector2(sin((here - 1.0) * 12.9 + _salt) * 0.08, sin((here - 1.0) * 7.3) * 0.045)
	var t := beat - here
	spot = before.lerp(spot, smoothstep(0.0, 0.45, t))
	var tap := smoothstep(0.45, 0.6, t) * (1.0 - smoothstep(0.62, 0.8, t)) if posmod(int(here), 5) < 3 else 0.0
	_goal[POINT_R] = slab.basis * Vector3(-0.5, 0.5, -0.75)
	_goal[THUMB_R] = slab.basis * Vector3(-0.9, -0.2, 0.5)
	_goal[HAND_R] = slab * Vector3(spot.x + 0.09, spot.y - 0.085, 0.165 - 0.028 * tap)
	_goal[ELBOW_R] = Vector3(0.55, -1.0, 0.3)


func _sit() -> void:
	var her := _bones.woman
	var s := _bones.hip / 0.92
	var forward := _way == 1 and not her and _does == ""
	var breath := sin(_time * 1.4 + _salt) * 0.01
	# The seat is 0.45 m high, however tall they are.
	_goal[HIPS] = Vector3(0.0, 0.45 / _size + 0.1 * s, 0.03)
	_goal[HIPS_TURN] = Vector3(-0.22 if forward else 0.06, 0.0, 0.0)
	_goal[CHEST_TURN] = Vector3((-0.62 if forward else -0.06) + breath, _drift(0.3, 4.0) * 0.05, _drift(0.24, 5.0) * 0.02)
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var slant := 0.07 * _weight if her else 0.0
		_goal[FOOT_L + side] = Vector3(out * (0.055 if her else 0.17) + slant, 0.0, (-0.43 + (0.05 * out * _weight if her else 0.03 * out)) * s)
		_goal[FOOT_TURN_L + side] = Vector3(0.0, -out * (0.04 if her else 0.25), 0.0)
		_goal[KNEE_L + side] = Vector3((out * 0.05 + slant * 1.5) if her else out * 0.3, 0.7, -1.0)
		if forward:
			# Elbows on the knees, one hand in the other.
			_goal[HAND_L + side] = Vector3(out * 0.045, 0.56, -0.53)
			_goal[POINT_L + side] = Vector3(-out * 0.45, -0.75, -0.6)
			_goal[THUMB_L + side] = Vector3(-out * 0.3, 0.6, -0.7)
			_goal[ELBOW_L + side] = Vector3(out * 1.0, -0.5, 0.2)
		else:
			_goal[HAND_L + side] = Vector3(out * (0.09 if her else 0.15) + slant * 0.5, 0.45 + 0.225 * s, -0.24 * s)
			_goal[POINT_L + side] = Vector3(-out * 0.3, -0.25, -1.0)
			_goal[THUMB_L + side] = Vector3(-out * 1.0, 0.25, 0.0)
			_goal[ELBOW_L + side] = Vector3(out * 0.8, -0.3, 0.7)


## Puts one of the racers at the controls of their own ship. They have to be in a node where the
## ship's model is, as big as GarageShip.SIZE makes it.
func take_seat() -> void:
	var seat: Array = RacerLooks.SEATS[look.racer]
	lean = seat[0]
	position = Vector3(seat[3] if seat.size() > 3 else 0.0, seat[1], seat[2]) * GarageShip.SIZE
	act("fly")


## At the controls, lying back by `lean`, with the legs out in front and the arms close. Their
## origin is where the hips are in the seat. RacerLooks.SEATS says where that is in a ship.
func _fly() -> void:
	var s := _bones.hip / 0.92
	var breath := sin(_time * 1.4 + _salt) * 0.006
	_goal[HIPS] = Vector3.ZERO
	_goal[HIPS_TURN] = Vector3(lean, 0.0, 0.0)
	_goal[CHEST_TURN] = Vector3(lean + breath, 0.0, 0.0)
	var chest := _waist_of(_goal, _bones)
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_goal[FOOT_L + side] = Vector3(out * 0.07, -0.08 * s, -0.75 * s)
		_goal[FOOT_TURN_L + side] = Vector3(0.0, 0.0, 0.0)
		_goal[KNEE_L + side] = Vector3(out * 0.05, 1.0, -0.3)
		_goal[HAND_L + side] = chest * (Vector3(out * 0.1, 0.09, -0.33 - _bones.front) * s)
		_goal[POINT_L + side] = Vector3(-out * 0.25, 0.1, -1.0)
		_goal[THUMB_L + side] = Vector3(-out * 0.3, 1.0, 0.0)
		_goal[ELBOW_L + side] = Vector3(out * 0.12, -1.0, 0.1)


func _wave() -> void:
	_lean_on(-1.0, 0.8 if _bones.woman else 0.3)
	# A few waves, then the arm rests a little lower.
	var t := fposmod(_time * 0.42 + 0.02, 1.0)
	var much := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.66, 0.8, t))
	var side := sin(_time * 8.4) * much
	var s := _bones.hip / 0.92
	_goal[HAND_R] = _shoulder(_goal, 1) + Vector3(0.17 + side * 0.06, 0.2 + 0.05 * much, -0.13) * s
	_goal[POINT_R] = Vector3(0.08 + side * 0.42, 1.0, -0.05)
	_goal[THUMB_R] = Vector3(-1.0, 0.05, -0.1)
	_goal[ELBOW_R] = Vector3(0.8, -1.0, 0.05)
	_goal[CHEST_TURN] += Vector3(0.0, 0.05, -0.02 + side * 0.012)
	if _bones.woman:
		_hand_on_hip(0)


# --- The helmet or mask ---

## Where it is on its way between the head and the hands: 0 is on the head and 1 is put away,
## under the left arm or at the spot they were told.
func _cover_at(gone: float, head: Vector3) -> Vector3:
	var above := head + (Vector3(0.0, 0.03, -0.17) if _is_mask else Vector3(0.0, 0.24, -0.07))
	var away := _spot
	if away == FAR_AWAY:
		away = _goal[HIPS] + (Vector3(-_bones.side - 0.04, _bones.waist, -0.06) if _is_mask else Vector3(-_bones.side - 0.15, _bones.waist + 0.055, -0.03))
	if gone < 0.35:
		return head.lerp(above, smoothstep(0.0, 0.35, gone))
	var t := smoothstep(0.35, 1.0, gone)
	return above.lerp(away, t) + Vector3(0.0, 0.0, -0.2 * sin(t * PI))


func _cover_gone() -> float:
	var t := clampf((_since - BLEND * 0.8) / (COVER - BLEND * 0.8), 0.0, 1.0)
	return 1.0 - t if _putting_on else t


func _change_cover() -> void:
	var done := _since >= COVER
	_lean_on(_weight, 0.7 if _bones.woman else 0.3)
	var spot := _cover_at(_cover_gone(), _head_spot(_goal))
	if done and _is_covered() != _putting_on:
		look.covered = _putting_on
		_tucked = not _putting_on and not _is_mask and _at == FAR_AWAY
		_show_head()
		_show_fists()
		_go_over(BLEND)
		_since = COVER
		cover_changed.emit()
	if not done:
		for side in 2:
			var out := -1.0 if side == 0 else 1.0
			_goal[HAND_L + side] = spot + Vector3(out * (_loose_half + 0.028), -0.1, -0.06 if _is_mask else 0.02)
			_goal[POINT_L + side] = Vector3(-out * 0.12, 1.0, -0.25)
			_goal[THUMB_L + side] = Vector3(0.0, 0.25, 1.0)
			_goal[ELBOW_L + side] = Vector3(out, -0.7, -0.1)
	elif _tucked:
		_goal[HAND_L] = spot + Vector3(-0.03, _loose_low - 0.005, 0.03)
		_goal[POINT_L] = Vector3(0.45, 0.02, -1.0)
		_goal[THUMB_L] = Vector3(-1.0, 0.1, -0.2)
		_goal[ELBOW_L] = Vector3(-0.8, -0.3, 0.8)
	# On its way the face is there as soon as it has left the head.
	if not done:
		var off := _putting_on or _since > BLEND * 0.8
		_face.visible = off
		_cover.visible = not off
		_loose.visible = off and _since > BLEND * 0.5


# --- Where they look ---

func _look_there(delta: float) -> void:
	var eyes := _head_spot(_goal)
	var to := _spot
	var glance := Vector2.ZERO
	match _act:
		"weld", "kneel", "wrench", "wipe", "lift":
			if to == FAR_AWAY:
				to = _goal[HAND_R] + Vector3(-0.1, 0.05, -0.1)
			if _act != "weld":
				glance = _glance * 0.25
		"tablet":
			if to == FAR_AWAY or fposmod(_time * 0.17 + _salt, 1.0) < 0.72:
				to = _tablet_spot().origin
		"stand", "sit", "think":
			glance = _glance * (0.5 if to != FAR_AWAY else 1.0)
		"cover":
			to = FAR_AWAY
	if _act == "lounge" and _look_at_ship != FAR_AWAY and fposmod(_time * 0.09 + _salt, 1.0) < 0.85:
		to = _look_at_ship
	if _does in PilotPoses.WATCHED and fposmod(_time * 0.13 + _salt, 1.0) < (0.3 if _does == "wrist" else 0.75):
		to = _held_off if _held_by < 0 else _goal[HAND_L + _held_by] + Vector3(0.0, 0.06, -0.06)
	var want := Vector2(-0.02, 0.0)
	if to != FAR_AWAY:
		var way := to - eyes
		want = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
		# What is behind them they don't look at, or the head would go from one shoulder to the other.
		want *= 1.0 - smoothstep(1.3, 1.9, absf(want.y))
	elif _act == "sit" and _way == 1:
		want.x = -0.35
	want += glance
	if _act == "stretch":
		# Eyes on the shins while they reach for their toes, and ahead before and after.
		want = want.lerp(Vector2(_goal[CHEST_TURN].x - 0.1, 0.0), smoothstep(0.1, 0.7, -_goal[CHEST_TURN].x))
	# The chest does its part of looking down.
	want.x = clampf(want.x, _goal[CHEST_TURN].x - 0.6 if _act == "stretch" else maxf(_goal[CHEST_TURN].x, -0.5) - 0.6, minf(_goal[CHEST_TURN].x + NECK_BACK, 0.5))
	want.y = clampf(want.y, -1.15, 1.15)
	_gaze = _gaze + ((want - _gaze) * (1.0 - exp(-6.0 * delta))).limit_length(HEAD_SPEED * delta) if delta > 0.0 else want
	var roll := _drift(0.4, 14.0) * 0.03 + (0.09 if _act == "think" else 0.0) - (_goal[HIPS_TURN].z * 0.4 if _bones.woman else 0.0)
	_goal[HEAD_TURN] = Vector3(_gaze.x, _gaze.y, roll)
	if _act == "nap":
		_goal[HEAD_TURN] = Vector3(1.2, 0.25 * _weight, 0.0)
	elif _act == "lounge":
		_goal[HEAD_TURN].x = 0.3 + _gaze.x * 0.5


# --- Walking ---

func _cycle(fast: float) -> float:
	return clampf(0.6 + 0.52 * fast, 0.75, 2.8) * _bones.hip / 0.92


## The share of a round that a foot is in the air: more than half of it is a run.
func _swing(cycle: float) -> float:
	return maxf(SWING, 1.0 - 2.0 * STEP * _bones.hip / 0.92 / cycle)


## The pose while walking. The feet are put down by _put_feet().
func _stride() -> void:
	var her := _bones.woman
	var fast := _flow.length()
	var run := smoothstep(1.8, 3.6, fast)
	var part := clampf(_ahead[1] - _ahead[0], -0.9, 0.9)
	var swings := _swing(_cycle(fast))
	var over := cos(_phase * TAU + PI * swings)
	# Highest in the middle of a leap, with both feet off the ground.
	var leap := cos(2.0 * TAU * (_phase - (0.5 + swings) * 0.5)) * 0.022 * run
	_step_pose[HIPS] = Vector3(over * (0.022 if her else 0.014), _bones.hip - 0.01 - 0.03 * run + leap, -0.02 * fast * 0.3)
	_step_pose[HIPS_TURN] = Vector3(-0.03 - 0.06 * run, part * 0.2, over * (0.06 if her else 0.025))
	_step_pose[CHEST_TURN] = Vector3(-0.045 - 0.16 * run, -part * 0.18, -over * (0.03 if her else 0.015))
	_step_pose[HEAD_TURN] = Vector3(-0.04, _gaze.y * 0.25, 0.0)
	var long := _bones.arm + _bones.forearm
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var swing := (part if side == 0 else -part) * lerpf(0.62, 0.95, run)
		var from := _shoulder(_step_pose, side)
		var bent := maxf(swing, 0.0) * 0.4 + 0.04
		var easy := from + Vector3(out * (0.085 if her else 0.075), -long * 0.955 * cos(swing) + bent * 0.12, -long * sin(swing) - 0.04 - bent * 0.12)
		var hard := from + Vector3(out * 0.05, -_bones.arm * cos(swing) + 0.05, -_bones.arm * sin(swing) - _bones.forearm * 0.9)
		_step_pose[HAND_L + side] = easy.lerp(hard, run)
		_step_pose[POINT_L + side] = Vector3(-out * 0.1, -1.0, -0.25 - swing * 0.9).lerp(Vector3(-out * 0.3, 0.2, -1.0), run)
		_step_pose[THUMB_L + side] = Vector3(-out * 0.4, 0.1, -1.0).lerp(Vector3(-out * 0.2, 1.0, 0.0), run)
		_step_pose[ELBOW_L + side] = Vector3(out * 0.35, 0.0, 1.0)
		_step_pose[FOOT_L + side] = Vector3(out * (0.05 if her else 0.095), 0.0, 0.0)
		_step_pose[FOOT_TURN_L + side] = Vector3(0.0, -out * (0.04 if her else 0.12), 0.0)
		_step_pose[KNEE_L + side] = Vector3(out * 0.04, 0.0, -1.0)
		if _does and _held and (_held_by < 0 or _held_by == side):
			# Whatever they have in their hands comes along.
			for row: int in [HAND_L, POINT_L, THUMB_L, ELBOW_L]:
				_step_pose[row + side] = _pose[row + side]


func _set_down(now: Transform3D) -> void:
	for side in 2:
		var turn := _goal[FOOT_TURN_L + side].y
		_feet[side] = now * (_goal[FOOT_L + side] * Vector3(1, 0, 1))
		_foot_yaw[side] = now.basis.get_euler().y + turn


## Feet stay where they are on the ground until it is their turn to step. Kneeling and sitting,
## the pose itself says where they are.
func _put_feet(delta: float, pose: PackedVector3Array) -> void:
	var now := _to_ground()
	var back := now.affine_inverse()
	var yaw := now.basis.get_euler().y
	var fast := _flow.length()
	var walks := _walk > 0.0 and fast > 0.25
	var low := (_act in ["kneel", "sit", "fly"] or _act in PilotPoses.LOW) and _walk < 0.5
	var cycle := _cycle(fast)
	var swings := _swing(cycle)
	var half := cycle * (1.0 - swings) * 0.5
	var way := _flow / fast if fast > 0.05 else Vector3.ZERO
	var starts: Array[bool] = [false, false]
	if walks:
		if not _on_the_way:
			# Off with the foot that is further behind.
			_phase = 0.99999 if (_feet[0] - _feet[1]).dot(way) < 0.0 else 0.49999
		var before := _phase
		_phase = fposmod(_phase + fast * delta / cycle, 1.0)
		starts[0] = _phase < before
		starts[1] = before < 0.5 and _phase >= 0.5
	_on_the_way = walks
	for side in 2:
		var home := now * (pose[FOOT_L + side] * Vector3(1, 0, 1))
		var turn := yaw + pose[FOOT_TURN_L + side].y
		var up := pose[FOOT_L + side].y
		var pitch := pose[FOOT_TURN_L + side].x
		if low:
			# Down to it from wherever they stood.
			var near := 1.0 if _since >= _blend or delta <= 0.0 else 1.0 - exp(-9.0 * delta)
			_feet[side] = _feet[side].lerp(home, near)
			_foot_yaw[side] = lerp_angle(_foot_yaw[side], turn, near)
			_lifted[side] = 1.0
		else:
			if not walks and _lifted[0] >= 1.0 and _lifted[1] >= 1.0:
				starts[side] = _feet[side].distance_to(home) > 0.055 or absf(angle_difference(_foot_yaw[side], turn)) > 0.4
			elif walks and _lifted[1 - side] >= 1.0:
				starts[side] = starts[side] or (home - _feet[side]).dot(way) > half * 1.25
			if starts[side] and _lifted[side] >= 1.0:
				_lifted[side] = 0.0
				_foot_from[side] = _feet[side]
				_yaw_from[side] = _foot_yaw[side]
			if _lifted[side] < 1.0:
				var rate := maxf(fast / (cycle * swings), 3.1)
				_lifted[side] = minf(_lifted[side] + delta * rate, 1.0)
				var t := _lifted[side]
				var land := home + _flow * (1.0 - t) / rate + way * half * smoothstep(0.2, 0.7, fast)
				_feet[side] = _foot_from[side].lerp(land, smoothstep(0.0, 1.0, t) if fast < 0.2 else t * t * (2.2 - 1.2 * t))
				_foot_yaw[side] = lerp_angle(_yaw_from[side], turn, smoothstep(0.1, 0.8, t))
				up += sin(PI * t) * lerpf(0.05, 0.085, smoothstep(0.2, 1.5, fast))
			if walks:
				# Comes along rather than holding them back, as when they turn round a corner.
				_feet[side] = home + (_feet[side] - home).limit_length(maxf(half * 1.3, 0.3))
		var spot := back * _feet[side]
		_ahead[side] = -spot.z if _walk > 0.0 else 0.0
		if _walk > 0.0:
			# The heel comes up behind, and the toes ahead.
			var roll := -0.85 * smoothstep(0.25, 1.15, -_ahead[side] / half) + 0.3 * smoothstep(0.45, 1.0, _ahead[side] / half)
			if _lifted[side] < 1.0:
				var t := _lifted[side]
				roll = lerpf(-0.85, 0.3, smoothstep(0.1, 0.85, t))
			pitch += roll * smoothstep(0.0, 1.0, _walk) * smoothstep(0.2, 1.0, fast)
		pose[FOOT_L + side] = Vector3(spot.x, up, spot.z)
		pose[FOOT_TURN_L + side] = Vector3(pitch, wrapf(_foot_yaw[side] - yaw, -PI, PI), 0.0)


# --- From a pose to the body ---

## Where the middle joint of a limb goes that reaches from one spot to another.
static func _joint(from: Vector3, to: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var way := to - from
	var far := maxf(way.length(), 0.001)
	way /= far
	far = clampf(far, absf(upper - lower) + 0.01, (upper + lower) * 0.9995)
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	return from + way * along + _aside(pole, way) * sqrt(maxf(upper * upper - along * along, 0.0))


## The part of `pole` that is square to `way`.
static func _aside(pole: Vector3, way: Vector3) -> Vector3:
	var out := pole - way * pole.dot(way)
	return out.normalized() if out.length_squared() > 0.0004 else way.cross(Vector3(0.7, 0.1, 0.7)).normalized()


## A limb that hangs at `from` and points to `to`, its back towards `behind`.
static func _limb(from: Vector3, to: Vector3, behind: Vector3) -> Transform3D:
	var y := (from - to).normalized()
	var z := _aside(behind, y)
	return Transform3D(Basis(y.cross(z), y, z), from)


func _pose_body(pose: PackedVector3Array) -> void:
	var bones := _bones
	# Feet first: the hips can't be higher than the legs are long.
	var hips_turn := Basis.from_euler(pose[HIPS_TURN])
	var hips := pose[HIPS]
	var ankles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var long := (bones.thigh + bones.shin) * 0.997
	for side in 2:
		var turn := pose[FOOT_TURN_L + side]
		var foot := Basis.from_euler(turn)
		# Rolls over the ball of the foot, or over the heel.
		var on := Vector3(0.0, -bones.ankle, -0.115 if turn.x < 0.0 else 0.06)
		var flat := Basis(Vector3.UP, turn.y)
		var ankle := pose[FOOT_L + side] + Vector3(0.0, bones.ankle, 0.0)
		if pose[FOOT_L + side].y < 0.1 or _lifted[side] < 1.0:
			ankle += flat * on - foot * on
		ankles[side] = ankle
		var joint := hips_turn * Vector3(bones.hip_side * (-1.0 if side == 0 else 1.0), 0.0, 0.0)
		var flat_way := Vector2(ankle.x - hips.x - joint.x, ankle.z - hips.z - joint.z).length()
		hips.y = minf(hips.y, ankle.y + sqrt(maxf(long * long - flat_way * flat_way, 0.04)) - joint.y)
		_parts[PilotBody.Piece.BOOT_L + side].transform = Transform3D(foot, ankle)
	pose[HIPS] = hips
	_parts[PilotBody.Piece.HIPS].transform = Transform3D(hips_turn, hips)
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var top := hips + hips_turn * Vector3(bones.hip_side * out, 0.0, 0.0)
		var pole := pose[KNEE_L + side]
		var knee := _joint(top, ankles[side], bones.thigh, bones.shin, pole)
		_parts[PilotBody.Piece.THIGH_L + side].transform = _limb(top, knee, -pole)
		_parts[PilotBody.Piece.SHIN_L + side].transform = _limb(knee, ankles[side], -pole)
	var chest := _waist_of(pose, bones)
	var breath := 1.0 + 0.007 * sin(_time * 1.55 + _salt)
	_parts[PilotBody.Piece.CHEST].transform = chest * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, breath)), Vector3.ZERO)
	for side in 2:
		_pose_arm(pose, side, chest)
	var neck := chest * bones.neck
	var head_turn := Basis.from_euler(pose[HEAD_TURN])
	var top := neck + (chest.basis.y * 1.5 + head_turn.y).normalized() * bones.throat
	var middle := top + head_turn * Vector3(0.0, 0.13, -0.012) * bones.head
	var along := (top - neck).normalized()
	_parts[PilotBody.Piece.NECK].transform = Transform3D(Basis(along.cross(chest.basis.z).normalized(), along, chest.basis.z).orthonormalized(), neck)
	var head := Transform3D(head_turn.scaled_local(Vector3.ONE * bones.head), middle)
	_face.transform = head
	_cover.transform = head
	_loose.transform = head
	if _mask.visible:
		_band.transform = head
		_mask.transform = head * Transform3D(Basis(Vector3.RIGHT, PilotGear.PUSHED_UP * smoothstep(0.0, 1.0, _mask_up)), PilotGear.HINGE)
	if _act == "cover" and (_since < COVER or _tucked):
		var gone := _cover_gone() if _since < COVER else 1.0
		var spot := _cover_at(gone, middle)
		var tilt := smoothstep(0.35, 1.0, gone) if _at == FAR_AWAY else 0.0
		_loose.transform = Transform3D(head_turn.slerp(Basis.from_euler(Vector3(0.0, 0.35 * tilt, 0.12 * tilt)), smoothstep(0.0, 0.4, gone)).scaled_local(Vector3.ONE * bones.head), spot)


func _pose_arm(pose: PackedVector3Array, side: int, chest: Transform3D) -> void:
	var bones := _bones
	var out := -1.0 if side == 0 else 1.0
	var from := chest * (bones.shoulder * Vector3(out, 1.0, 1.0))
	var to := pose[HAND_L + side]
	# The shoulder goes along with an arm that reaches up or out.
	var way := (to - from) / (bones.arm + bones.forearm)
	from += chest.basis * Vector3(-out * 0.022 * clampf(way.y, 0.0, 1.0), 0.05 * smoothstep(-0.2, 1.0, way.y), -0.03 * clampf(-way.z, 0.0, 1.0))
	var pole := pose[ELBOW_L + side]
	var elbow := _joint(from, to, bones.arm, bones.forearm, pole)
	var wrist := elbow + (to - elbow).normalized() * bones.forearm
	_parts[PilotBody.Piece.ARM_L + side].transform = _limb(from, elbow, pole)
	_parts[PilotBody.Piece.FOREARM_L + side].transform = _limb(elbow, wrist, pole)
	_hands[side].transform = Transform3D(_hand_basis(pose[POINT_L + side], pose[THUMB_L + side]), wrist)


# --- Tools, fire and the mask ---

func _work(delta: float) -> void:
	var still := _walk <= 0.0 and _since > _blend
	if _wears_mask:
		var down := _act == "weld" and still
		_mask_up = move_toward(_mask_up, 0.0 if down else 1.0, delta * 3.6)
	if _tool.visible:
		var hand := 0 if _act == "tablet" else 1
		var held := _hands[hand].transform
		if _does:
			var palm := PALM * Vector3(1.0 if _held_by else -1.0, 1.0, 1.0) * _bones.hand
			_tool.transform = Transform3D(_held_turn, _held_off + (_hands[_held_by].transform * palm if _held_by >= 0 else Vector3.ZERO))
			if _does == "write":
				_tool.transform = _tablet_spot()
		elif _act == "tablet":
			# It lies on the left hand, as _tablet() holds it.
			var slab := Transform3D(_hand_basis(Vector3(1.0, 0.1, -0.15), Vector3(-0.1, 1.0, 0.0)), Vector3(-0.155, -0.02, -0.03))
			_tool.transform = held * slab.affine_inverse()
		else:
			_tool.transform = held * Transform3D(Basis.IDENTITY, PALM * _bones.hand)
	if _second:
		_second.transform = PilotPoses.lips(self) if _from_lips else _second_at
	if _smoke:
		# Up from the end that burns, and out of the mouth after a while.
		var held := _second if _from_lips else _tool
		var burns := _from_lips and _since > 1.0 or _does in ["smoke", "pipe"] and _walk < 0.5 and _since > 1.0
		_smoke.emitting = burns
		_smoke.position = PilotPoses._mouth(self) + Vector3(0.0, 0.0, -0.03) if _breathes_out else held.transform * (PilotProps.LIPS + Vector3(0.1, 0.0, 0.0))
	if _light == null:
		return
	_burn_left -= delta
	if _act != "weld" or not still or _mask_up > 0.05 and _wears_mask:
		_burning = false
		_burn_left = maxf(_burn_left, 0.15)
	elif _burn_left <= 0.0:
		_burning = not _burning
		_burn_left = randf_range(1.4, 4.2) if _burning else randf_range(0.35, 1.1)
	_sparks.emitting = _burning
	_flame.visible = _burning
	_light.visible = _burning
	if _burning:
		var tip := _tool.transform * PilotGear.TORCH_TIP
		var flicker := randf()
		_light.position = tip + Vector3(0.0, 0.03, 0.07)
		_light.light_energy = 0.3 + 0.75 * flicker
		_flame.transform = Transform3D(_tool.basis.scaled_local(Vector3.ONE * (0.7 + 0.8 * flicker)), tip)
		_sparks.position = tip


## The torch's light and sparks, for whoever welds.
func _add_fire() -> void:
	_flame = MeshInstance3D.new()
	_flame.mesh = PilotGear.flame()
	_flame.material_override = GarageKit.paint()
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(_flame)
	_light = GarageKit.bulb(_body, Vector3.ZERO, Color("a9cdff"), 1.0, 2.4)
	if _spark == null:
		_spark = BoxMesh.new()
		_spark.size = Vector3(0.007, 0.007, 0.022)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(4.0, 2.2, 0.7)
		_spark.material = paint
	_sparks = CPUParticles3D.new()
	_sparks.mesh = _spark
	_sparks.amount = 12
	_sparks.lifetime = 0.45
	_sparks.randomness = 0.7
	_sparks.direction = Vector3(0.0, 0.5, 1.0)
	_sparks.spread = 55.0
	_sparks.gravity = Vector3(0, -7, 0)
	_sparks.initial_velocity_min = 0.6
	_sparks.initial_velocity_max = 1.9
	_sparks.emitting = false
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(_sparks)
	_light.hide()
	_flame.hide()
