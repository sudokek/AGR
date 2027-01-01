extends SceneTree
## Makes data/moves.res: every move the people in the game have, out of the packs in
## D:\Claude\Shared Assets\Character motion. Run it again when LIST changes:
##   godot --headless --path . --script tools/make_moves.gd
## Each move is an Animation of a PilotRig: a turn for every bone, then where the hips and both ankles
## are (in lengths of their legs, as no two bodies are alike), then where the body goes.

const B := PilotRig.Bone
const PACKS := "D:/Claude/Shared Assets/Character motion/"
const ALSO := {
	"m": PACKS + "Mesh2Motion Human Animations/animations/%s.glb",
	"q": PACKS + "Quaternius Universal Animation Library/Universal Animation Library[Source]/Unreal-Godot/UAL1.glb",
	"q2": PACKS + "Quaternius Universal Animation Library 2/Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb",
	"s": PACKS + "100STYLE/%s.bvh",
}
const BIND := PACKS + "Mesh2Motion Human Animations/skeleton.glb"
const FPS := 30.0

static var _open := {}


static func source(pack: String, file: String) -> MoveSource:
	var path: String = ALSO[pack]
	if "%s" in path:
		path = path % file
	if not _open.has(path):
		_open[path] = MoveSource.from_bvh(path) if pack == "s" else MoveSource.from_glb(path, BIND if pack == "m" else "")
	return _open[path]


## One clip just as it is, without going anywhere: for looking through them.
static func plain(pack: String, file: String, clip: String, from := 0.0, till := -1.0) -> Animation:
	var src := source(pack, file)
	if pack != "s" and clip == "":
		clip = src.clips()[0]
	var long := (src.frames / 60.0 if pack == "s" else src.long(clip))
	if till < 0.0:
		till = long
	var n := maxi(roundi((till - from) * FPS), 1)
	var made := blank(n / FPS)
	for k in n + 1:
		var t := minf(from + k / FPS, till)
		src.pose(t * 60.0 if pack == "s" else t, clip)
		put(made, k / FPS, src)
	return made


static func blank(long: float) -> Animation:
	var made := Animation.new()
	made.length = long
	for i in PilotRig.COUNT:
		made.add_track(Animation.TYPE_ROTATION_3D)
		made.track_set_path(i, PilotRig.NAMES[i])
	for what: String in ["hips", "ankle_l", "ankle_r", "goes"]:
		made.track_set_path(made.add_track(Animation.TYPE_POSITION_3D), what)
	return made


## Writes the pose the source has now down as the one at `time`.
static func put(made: Animation, time: float, src: MoveSource) -> void:
	var turns: Array[Quaternion] = []
	for bone in PilotRig.COUNT:
		var p := PilotRig.PARENTS[bone]
		var own := src.bone_turn(bone) if src.joint[bone] >= 0 else (turns[p] if p >= 0 else Quaternion.IDENTITY)
		turns.append(own)
		made.rotation_track_insert_key(bone, time, (turns[p].inverse() * own).normalized() if p >= 0 else own)
	var floor_ := Vector3(0.0, src.ankle, 0.0)
	made.position_track_insert_key(PilotRig.COUNT, time, (src.hips_at() - floor_) / src.leg)
	made.position_track_insert_key(PilotRig.COUNT + 1, time, (src.bone_at(B.FOOT_L) - floor_) / src.leg)
	made.position_track_insert_key(PilotRig.COUNT + 2, time, (src.bone_at(B.FOOT_R) - floor_) / src.leg)
	made.position_track_insert_key(PilotRig.COUNT + 3, time, Vector3.ZERO)


# --- The moves of the game ---

## What the game gets: [pack, file, clip, from s, till s, how, whether it goes round].
## How the body goes in it:
##   stay  it doesn't, such as standing and sitting
##   line  straight ahead
##   turn  round on the spot
##   rise  from where they sit to where they stand, or back
##   climb up and ahead, with the hips always as high over where the body is
const LIST := {
	"stand": ["s", "Neutral_ID", "", 11.0, 24.0, "stay", true],
	"stand_wide": ["s", "Proud_ID", "", 11.5, 19.0, "stay", true],
	"start": ["s", "Neutral_ID", "", 28.35, 31.1, "line", false],
	"walk": ["s", "Neutral_FW", "", 9.0, 10.333, "line", true],
	"stop": ["s", "Neutral_FW", "", 2.2, 4.0, "line", false],
	"stop_long": ["s", "Neutral_FW", "", 128.2, 131.4, "line", false],
	"turn_l": ["m", "turn-left-90", "", 0.0, -1.0, "turn", false],
	"turn_r": ["m", "turn-right-90", "", 0.0, -1.0, "turn", false],
	"turn_l_far": ["m", "turn-left-180", "", 0.0, -1.0, "turn", false],
	"turn_r_far": ["m", "turn-right-180", "", 0.0, -1.0, "turn", false],
	"sit": ["q", "", "Sitting_Idle_Loop", 0.0, -1.0, "stay", true],
	"sit_look": ["q", "", "Sitting_Idle02_Loop", 0.0, -1.0, "stay", true],
	"rise": ["m", "sitting-exit", "", 0.0, -1.0, "rise", false],
	"climb": ["m", "climbup-1m-rm", "", 0.03, 0.47, "climb", false],
	"fold": ["m", "idle-foldarms", "", 0.0, -1.0, "stay", true],
	# What people do in the race hall, see GaragePerson.
	"pockets": ["s", "HandsInPockets_ID", "", 10.0, 24.0, "stay", true],
	"folded": ["s", "ArmsFolded_ID", "", 9.0, 23.0, "stay", true],
	"stout": ["s", "Heavyset_ID", "", 9.5, 23.5, "stay", true],
	"hip": ["m", "idle-listening", "", 0.0, -1.0, "stay", true],
	"talk": ["m", "idle-talking", "", 0.0, -1.0, "stay", true],
	"phone": ["m", "idle-talkingphone", "", 0.0, -1.0, "stay", true],
	"sit_talk": ["m", "sitting-talking", "", 0.0, -1.0, "stay", true],
	"sit_nod": ["q", "", "Sitting_Nodding_Loop", 0.0, -1.0, "stay", true],
	"ground": ["q", "", "GroundSit_Idle_Loop", 0.0, -1.0, "stay", true],
	"ground_back": ["m", "sit-ground-idle", "", 0.0, -1.0, "stay", true],
	"cross": ["m", "meditate", "", 0.0, -1.0, "stay", true],
	"lie": ["m", "sleeping", "", 0.0, -1.0, "stay", true],
	"crouch": ["m", "crouch-idle", "", 0.0, -1.0, "stay", true],
	"kneel": ["m", "fixing-kneeling", "", 1.3, 4.8, "stay", true],
}
## The other ways to walk, see PilotMoves.GAITS. They start and stop as everybody does, but with
## their own back, shoulders and arms.
const GAITS := {
	"feminine": ["m", "walk-female", "", 0.0, -1.0, "line", true],
	"runway": ["s", "CrossOver_FW", "", 12.933, 14.5, "line", true],
	"swagger": ["s", "SwingShoulders_FW", "", 10.467, 11.933, "line", true],
	"upright": ["s", "Proud_FW", "", 11.467, 12.7, "line", true],
	"heavy": ["s", "Heavyset_FW", "", 13.733, 15.033, "line", true],
}
## Some were played up for the recording. How much of their own back, arms and hips those keep, as
## the rest is from "walk", how far the chest turns and dips against the hips on top of that
## (degrees), how much the head goes along, and how long the steps are.
const CALMED := {
	"swagger": [0.34, 0.32, 0.5, 0.0, 0.0, 0.35, 1.0],
	"upright": [0.9, 0.3, 1.0, 11.0, 2.5, 0.4, 0.92],
	"heavy": [1.0, 0.68, 1.0, 0.0, 0.0, 0.6, 1.0],
}
## How long their first and last steps are beside everybody's, so that those aren't wider than the rest.
const GAIT_STEPS := {"feminine": 0.88, "runway": 0.8, "swagger": 1.0, "upright": 1.0, "heavy": 1.0}
## Seconds over which the way of the body is evened out.
const EVEN := 0.3
## How far the ankles are behind the hips of somebody who stands, in legs.
const OVER := 0.03


func _initialize() -> void:
	var library := AnimationLibrary.new()
	for move: String in LIST:
		library.add_animation(move, callv("bake", LIST[move]))
	for gait: String in GAITS:
		var walk: Animation = callv("bake", GAITS[gait])
		library.add_animation("walk_" + gait, callv("calmed", [walk, library.get_animation("walk")] + CALMED[gait]) if gait in CALMED else walk)
		for move: String in ["start", "stop"]:
			library.add_animation(move + "_" + gait, shortened(library.get_animation(move), GAIT_STEPS[gait]))
		join(library, "start_" + gait, "walk_" + gait, 1.2, true)
		join(library, "stop_" + gait, "walk_" + gait, 0.9, false)
		for move: String in ["start_", "stop_"]:
			swing(library.get_animation(move + gait), library.get_animation("walk_" + gait), library.get_animation("stand"), move == "start_", true)
		library.get_animation("start_" + gait).set_meta("short", short(library.get_animation("start_" + gait), library.get_animation("stop_" + gait)))
	join(library, "start", "walk", 1.2, true)
	for stop: String in ["stop", "stop_long"]:
		join(library, stop, "walk", 0.9, false)
	for move: String in ["start", "stop", "stop_long"]:
		swing(library.get_animation(move), library.get_animation("walk"), library.get_animation("stand"), move == "start")
	library.get_animation("start").set_meta("short", short(library.get_animation("start"), library.get_animation("stop")))
	ResourceSaver.save(library, "res://data/moves.res", ResourceSaver.FLAG_COMPRESS)
	for move in library.get_animation_list():
		var made := library.get_animation(move)
		print("MOVE %s %.2f s, goes %s legs, down %s %s %s" % [move, made.length, made.get_meta("goes"), made.get_meta("down")[0], made.get_meta("down")[1], made.get_meta("joins", "")])
	quit()


static func _evened(all: PackedFloat32Array, much: float) -> PackedFloat32Array:
	var made := PackedFloat32Array()
	var wide := ceili(much * FPS * 2.5)
	for i in all.size():
		var sum := 0.0
		var weights := 0.0
		for k in range(-wide, wide + 1):
			var weight := exp(-0.5 * pow(k / (much * FPS), 2.0))
			# Beyond its ends it goes on as it was there.
			var at := i + k
			var value := all[clampi(at, 0, all.size() - 1)]
			if at < 0:
				value = 2.0 * all[0] - all[mini(-at, all.size() - 1)]
			elif at >= all.size():
				value = 2.0 * all[-1] - all[maxi(2 * all.size() - 2 - at, 0)]
			sum += value * weight
			weights += weight
		made.append(sum / weights)
	return made


static func bake(pack: String, file: String, clip: String, from: float, till: float, how: String, round_: bool) -> Animation:
	var src := source(pack, file)
	if pack != "s" and clip == "":
		clip = src.clips()[0]
	if till < 0.0:
		till = src.long(clip)
	var n := maxi(roundi((till - from) * FPS), 1)
	var hips := PackedVector3Array()
	var feet: Array[PackedVector3Array] = [[], []]
	var balls: Array[PackedVector3Array] = [[], []]
	var yaws := PackedFloat32Array()
	for k in n + 1:
		_pose(src, pack, clip, from, till, k)
		hips.append(src.hips_at())
		var ahead := src.bone_turn(B.HIPS) * Vector3.FORWARD
		var yaw := atan2(-ahead.x, -ahead.z)
		yaws.append(yaw if k == 0 else yaws[-1] + angle_difference(yaws[-1], yaw))
		for side in 2:
			feet[side].append(src.bone_at(B.FOOT_L + side * PilotRig.LEG))
			balls[side].append(src.bone_at(B.TOES_L + side * PilotRig.LEG))

	# Somebody who walks on the spot gets the floor to go away under them.
	var slid := PackedFloat32Array()
	slid.resize(n + 1)
	if how == "line" and pack != "s":
		var speeds := PackedFloat32Array()
		for k in n:
			var side := 0 if minf(feet[0][k].y, balls[0][k].y) + minf(feet[0][k + 1].y, balls[0][k + 1].y) < minf(feet[1][k].y, balls[1][k].y) + minf(feet[1][k + 1].y, balls[1][k + 1].y) else 1
			speeds.append(balls[side][k + 1].z - balls[side][k].z)
		# As fast as the feet on the floor go back on the whole, so that they don't have to slip.
		var each := 0.0
		for speed in speeds:
			each += speed / speeds.size()
		for k in n + 1:
			slid[k] = -each * k
			hips[k].z += slid[k]
			for side in 2:
				feet[side][k].z += slid[k]
				balls[side][k].z += slid[k]

	# Where the body is and which way it looks, without the swaying of the hips.
	var roots: Array[Transform3D] = []
	var goes := PackedVector3Array()
	var flat := Vector3(1.0, 0.0, 1.0)
	match how:
		"line":
			var way := (hips[n] - hips[0]) * flat
			var back := Basis(Vector3.UP, atan2(-way.x, -way.z))
			var far := PackedFloat32Array()
			for k in n + 1:
				far.append((back.inverse() * (hips[k] - hips[0])).z)
			far = _evened(far, EVEN)
			if round_:
				# Always as fast, so that its end goes on with its start.
				for k in n + 1:
					far[k] = way.length() * -k / n
			for k in n + 1:
				roots.append(Transform3D(back, hips[0] * flat + back * Vector3(0.0, 0.0, far[k] - far[0])))
				goes.append(Vector3(0.0, 0.0, far[k] - far[0]) / src.leg)
		"turn":
			var even := _evened(yaws, EVEN * 0.5)
			for k in n + 1:
				roots.append(Transform3D(Basis(Vector3.UP, even[k]), hips[0] * flat))
				goes.append(Vector3(0.0, even[k] - even[0], 0.0))
		"stay":
			var middle := Vector3.ZERO
			var mean := 0.0
			for k in n + 1:
				middle += hips[k] * flat / (n + 1.0)
				mean += yaws[k] / (n + 1.0)
			for k in n + 1:
				roots.append(Transform3D(Basis(Vector3.UP, mean), middle))
				goes.append(Vector3.ZERO)
		"climb":
			for k in n + 1:
				roots.append(Transform3D(Basis.IDENTITY, hips[k] - Vector3.UP * src.leg * 1.05))
				goes.append((hips[k] - hips[0]) / src.leg)
		"rise":
			var sits := 0 if hips[0].y < hips[n].y else n
			for k in n + 1:
				roots.append(Transform3D(Basis.IDENTITY, hips[sits] * flat))
				goes.append(Vector3(0.0, 0.0, 0.0))
			goes[n] = (hips[n] - hips[0]) * flat / src.leg

	var made := blank(n / FPS)
	var floor_ := Vector3(0.0, src.ankle, 0.0)
	var turns: Array[Array] = []
	var spots: Array[PackedVector3Array] = []
	for k in n + 1:
		_pose(src, pack, clip, from, till, k)
		var back := roots[k].basis.get_rotation_quaternion().inverse()
		var whole: Array[Quaternion] = []
		var own: Array[Quaternion] = []
		for bone in PilotRig.COUNT:
			var p := PilotRig.PARENTS[bone]
			whole.append(back * src.bone_turn(bone) if src.joint[bone] >= 0 else whole[p])
			own.append((whole[p].inverse() * whole[bone]).normalized() if p >= 0 else whole[bone])
		turns.append(own)
		var into := roots[k].affine_inverse()
		spots.append(PackedVector3Array([(into * hips[k] - floor_) / src.leg, (into * feet[0][k] - floor_) / src.leg, (into * feet[1][k] - floor_) / src.leg]))
	if how == "rise":
		# Both feet stay where they are, and the body gets over them: no step back, and no wide stand.
		var sits := 0 if hips[0].y < hips[n].y else n
		var ends := n - sits
		var over := (spots[sits][1].z + spots[sits][2].z) * 0.5 - OVER
		for k in n + 1:
			var share := clampf(spots[k][0].z / spots[ends][0].z, -0.2, 1.1)
			spots[k][0] = Vector3(spots[k][0].x * (1.0 - share), spots[k][0].y, over * share)
			spots[k][1] = spots[sits][1]
			spots[k][2] = spots[sits][2]
			for side in 2:
				# The feet lie flat.
				var foot := B.FOOT_L + side * PilotRig.LEG
				var whole: Quaternion = turns[k][B.HIPS] * turns[k][foot - 2] * turns[k][foot - 1]
				var flat_: Quaternion = turns[sits][B.HIPS] * turns[sits][foot - 2] * turns[sits][foot - 1] * turns[sits][foot]
				turns[k][foot] = (whole.inverse() * flat_).normalized()
				turns[k][foot + 1] = turns[sits][foot + 1]
		goes[n] = Vector3(0.0, 0.0, over if sits == 0 else -over)
		for side in 2:
			feet[side].fill(feet[side][sits])
			balls[side].fill(balls[side][sits])
	if round_:
		# What is missing between the end and the start is spread over the whole.
		for bone in PilotRig.COUNT:
			var miss: Quaternion = turns[0][bone] * turns[n][bone].inverse()
			if miss.w < 0.0:
				miss = -miss
			for k in n + 1:
				turns[k][bone] = (Quaternion.IDENTITY.slerp(miss, float(k) / n) * turns[k][bone]).normalized()
		for what in 3:
			var miss := spots[0][what] - spots[n][what]
			for k in n + 1:
				spots[k][what] += miss * k / n
		made.loop_mode = Animation.LOOP_LINEAR
	for k in n + 1:
		for bone in PilotRig.COUNT:
			made.rotation_track_insert_key(bone, k / FPS, turns[k][bone])
		for what in 3:
			made.position_track_insert_key(PilotRig.COUNT + what, k / FPS, spots[k][what])
		made.position_track_insert_key(PilotRig.COUNT + 3, k / FPS, goes[k] if how != "rise" else Vector3.ZERO)
	made.set_meta("goes", goes[n])
	made.set_meta("down", [_down(feet[0], balls[0], how == "line"), _down(feet[1], balls[1], how == "line")])
	return made


static func _pose(src: MoveSource, pack: String, clip: String, from: float, till: float, k: int) -> void:
	var t := minf(from + k / FPS, till)
	src.pose(t * 60.0 if pack == "s" else t, clip)


## From when till when a foot is on the floor, with its heel or its ball: pairs of seconds.
static func _down(heel: PackedVector3Array, ball: PackedVector3Array, walks: bool) -> PackedVector2Array:
	var on: Array[bool] = []
	var low := [INF, INF]
	for k in heel.size():
		low[0] = minf(low[0], heel[k].y)
		low[1] = minf(low[1], ball[k].y)
	for k in heel.size():
		var a := maxi(k - 1, 0)
		var b := mini(k + 1, heel.size() - 1)
		var long := (b - a) / FPS
		var stands := false
		var which := 0
		for part: PackedVector3Array in [heel, ball]:
			var speed := (part[b] - part[a]) / long
			# What is as low as it gets is on the floor in a walk, even if the recording lets it slip a little.
			var slips := Vector2(speed.x, speed.z).length()
			stands = stands or part[k].y < low[which] + 0.045 and slips < 0.32 or walks and part[k].y < low[which] + 0.02 and slips < 0.95
			which += 1
		on.append(stands)
	var found := PackedVector2Array()
	for k in on.size():
		if on[k] and (k == 0 or not on[k - 1]):
			found.append(Vector2(k, k) / FPS)
		if on[k]:
			found[-1].y = k / FPS
	# Short gaps and short touches are only noise.
	var i := 0
	while i + 1 < found.size():
		if found[i + 1].x - found[i].y < 0.1:
			found[i].y = found[i + 1].y
			found.remove_at(i + 1)
		else:
			i += 1
	for k in range(found.size() - 1, -1, -1):
		if found[k].y - found[k].x < 0.1 and found[k].x > 0.0 and found[k].y < (on.size() - 1) / FPS:
			found.remove_at(k)
	return found


## Finds out when the start of a walk is so much like the walk itself that it can go on with it, and
## when the walk is so much like the way to a stop. Both are kept with the move: its own time, and
## the time in the walk, and how far it is between them, for the left and the right foot first.
static func join(library: AnimationLibrary, move: String, walk: String, least: float, after: bool) -> void:
	var a := library.get_animation(move)
	var b := library.get_animation(walk)
	var found: Array = []
	for mirrored: bool in [false, true]:
		var best := [INF, 0.0, 0.0]
		var k := 1
		while k < a.length * FPS - 1:
			var t := k / FPS
			k += 1
			if after and t < least or not after and t > a.length - least:
				continue
			for i in roundi(b.length * FPS):
				var miss := _unlike(a, t, b, i / FPS, mirrored)
				if miss < best[0]:
					best = [miss, t, i / FPS]
		found.append(best)
	a.set_meta("joins", found)


## Whoever was recorded holds their arms out to the sides before they start and after they stop, for
## the cameras. Here they hang, and swing as in the walk, more and more or less and less. With
## `back`, their back and shoulders go over to those of the walk in the same way.
static func swing(move: Animation, walk: Animation, stand: Animation, starts: bool, back := false) -> void:
	var joins: Array = move.get_meta("joins")[0]
	var k := 0
	while k / FPS <= move.length + 0.001:
		var t := k / FPS
		var phase := fposmod(joins[2] + t - joins[1], walk.length)
		var much := smoothstep(0.45, maxf(joins[1], 1.2), t) if starts else 1.0 - smoothstep(joins[1] + 0.1, move.length - 0.35, t)
		for bone in range(B.SHOULDER_L, B.THIGH_L):
			var hangs := stand.rotation_track_interpolate(bone, fposmod(t, stand.length))
			move.track_set_key_value(bone, k, hangs.slerp(walk.rotation_track_interpolate(bone, phase), much))
		for bone in range(B.SPINE, B.SHOULDER_L) if back else []:
			var own: Quaternion = move.track_get_key_value(bone, k)
			move.track_set_key_value(bone, k, own.slerp(walk.rotation_track_interpolate(bone, phase), much))
		k += 1


## How far the left ankle is behind the right one.
static func _apart(walk: Animation, t: float) -> float:
	return walk.position_track_interpolate(PilotRig.COUNT + 1, t).z - walk.position_track_interpolate(PilotRig.COUNT + 2, t).z


## When the left foot is furthest ahead.
static func _ahead(walk: Animation) -> float:
	var best := 0
	for k in int(walk.length * FPS * 2.0):
		if _apart(walk, k / FPS * 0.5) < _apart(walk, best / FPS * 0.5):
			best = k
	return best / FPS * 0.5


## A walk mixed with the easy one at the same point of the step, see CALMED.
static func calmed(walk: Animation, easy: Animation, back: float, arms: float, hips: float, turn: float, dip: float, head: float, steps: float) -> Animation:
	var made: Animation = walk.duplicate(true)
	var from := _ahead(walk)
	var to := _ahead(easy)
	for bone in range(0, B.THIGH_L):
		var much := hips if bone == B.HIPS else back if bone < B.SHOULDER_L else arms
		for k in made.track_get_key_count(bone):
			var at := fposmod(to + (made.track_get_key_time(bone, k) - from) / walk.length * easy.length, easy.length)
			made.track_set_key_value(bone, k, easy.rotation_track_interpolate(bone, at).slerp(made.track_get_key_value(bone, k), much))
	var n := made.track_get_key_count(B.CHEST)
	# The shoulder across from the foot that is ahead comes forward.
	var far := PackedFloat32Array()
	var most := 0.0
	for k in n:
		far.append(_apart(walk, k / FPS))
		most = maxf(most, absf(far[-1]))
	for k in n:
		var v := 0.0
		for i in range(-2, 3):
			v -= far[posmod(k + i, n - 1)] / most / 5.0
		for part: Array in [[B.SPINE, 0.35], [B.CHEST, 0.35], [B.UPPER_CHEST, 0.3]]:
			var by := Quaternion(Vector3.UP, v * deg_to_rad(turn) * part[1]) * Quaternion(Vector3.BACK, v * deg_to_rad(dip) * part[1])
			made.track_set_key_value(part[0], k, by * (made.track_get_key_value(part[0], k) as Quaternion))
	# The head stays calm over it, and the neck goes half the way.
	var chests: Array[Quaternion] = []
	var necks: Array[Quaternion] = []
	var heads: Array[Quaternion] = []
	for k in n:
		var q := Quaternion.IDENTITY
		for bone: int in [B.HIPS, B.SPINE, B.CHEST, B.UPPER_CHEST]:
			q *= made.track_get_key_value(bone, k) as Quaternion
		chests.append(q)
		necks.append(q * (made.track_get_key_value(B.NECK, k) as Quaternion))
		heads.append(necks[k] * (made.track_get_key_value(B.HEAD, k) as Quaternion))
	var neck := _middle(necks)
	var middle := _middle(heads)
	for k in n:
		var at_neck := neck.slerp(necks[k], (1.0 + head) * 0.5)
		made.track_set_key_value(B.NECK, k, chests[k].inverse() * at_neck)
		made.track_set_key_value(B.HEAD, k, at_neck.inverse() * middle.slerp(heads[k], head))
	return shortened(made, steps)


static func _middle(turns: Array[Quaternion]) -> Quaternion:
	var all := Vector4.ZERO
	for q in turns:
		all += Vector4(q.x, q.y, q.z, q.w) * signf(q.dot(turns[0]))
	all = all.normalized()
	return Quaternion(all.x, all.y, all.z, all.w)


## The same move with steps that many times as long.
static func shortened(move: Animation, much: float) -> Animation:
	var made: Animation = move.duplicate(true)
	for track in range(PilotRig.COUNT + 1, PilotRig.COUNT + 4):
		for k in made.track_get_key_count(track):
			made.track_set_key_value(track, k, (made.track_get_key_value(track, k) as Vector3) * Vector3(1.0, 1.0, much))
	made.set_meta("goes", (move.get_meta("goes") as Vector3) * Vector3(1.0, 1.0, much))
	return made


## Ways to go from a start right to a stop, for when it isn't far: [how unlike they are there, when
## in the start, when in the stop, whether the stop is mirrored], the best for each length.
static func short(start: Animation, stop: Animation) -> Array:
	var best := {}
	for mirrored: bool in [false, true]:
		for k in range(21, int(start.length * FPS) - 1, 2):
			for i in range(3, int(stop.length * FPS) - 12, 2):
				var t := k / FPS
				var u := i / FPS
				var far := -start.position_track_interpolate(PilotRig.COUNT + 3, t).z + stop.position_track_interpolate(PilotRig.COUNT + 3, u).z - stop.position_track_interpolate(PilotRig.COUNT + 3, stop.length).z
				var miss := _unlike(stop, u, start, t, mirrored)
				var about := roundi(far * 5.0)
				if not best.has(about) or miss < best[about][0]:
					best[about] = [miss, t, u, mirrored]
	return best.values()


static func _unlike(a: Animation, t: float, b: Animation, u: float, mirrored: bool) -> float:
	var miss := 0.0
	for side in 2:
		var other := 1 - side if mirrored else side
		var flip := Vector3(-1.0 if mirrored else 1.0, 1.0, 1.0)
		var hip := PilotRig.COUNT
		for what in 2:
			var early := what / FPS
			var p := a.position_track_interpolate(hip + 1 + side, t + early) - a.position_track_interpolate(hip, t + early)
			var q := b.position_track_interpolate(hip + 1 + other, fposmod(u + early, b.length)) - b.position_track_interpolate(hip, fposmod(u + early, b.length))
			miss += p.distance_to(q * flip) * (1.0 if what == 0 else 2.5)
		for bone: int in [B.ARM_L, B.THIGH_L, B.SHIN_L]:
			var step := PilotRig.LEG if bone >= B.THIGH_L else PilotRig.ARM
			var p := a.rotation_track_interpolate(bone + side * step, t)
			var q := b.rotation_track_interpolate(bone + other * step, u)
			miss += p.angle_to(flipped(q) if mirrored else q) * 0.15
	return miss


static func flipped(q: Quaternion) -> Quaternion:
	return Quaternion(q.x, -q.y, -q.z, q.w)
