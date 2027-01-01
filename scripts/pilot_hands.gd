class_name PilotHands
extends Node3D
## What the hands of a PilotPerson do, and what is in them: a coffee, something to write on, a
## tablet, tools. It says where both hands are, and the arms, the back and the head go along. None
## of it is in a hurry: there are long breaks between two sips and two lines.
##
## What there is to do: "" (the arms do what the body's move has), sip, write, read, tablet, wrench,
## weld, wipe, lift and cover. "put" puts what is in the right hand down where they look.

const B := PilotRig.Bone
const FAR_AWAY := Vector3.INF
## The middle of a closed hand, as a right one.
const PALM := Vector3(-0.03, -0.088, -0.004)
## Seconds until a cup stands on the floor, and until they are up again.
const PUTS := 0.95
const PUTS_ALL := 1.35
const WORKS: Array[String] = ["wrench", "weld", "wipe", "lift"]
## How a hand is closed: how far the thumb comes over to the palm and how it bends, then the same
## for the fingers next to it and for the other two, each at the knuckles and further on.
const FISTS := {
	"easy": [0.25, 0.25, 0.3, 0.45, 0.42, 0.5],
	"grip": [0.75, 0.7, 1.25, 1.5, 1.3, 1.5],
	"mug": [1.05, 0.6, 0.85, 0.95, 0.9, 1.0],
	"pen": [0.55, 0.45, 0.72, 0.75, 1.15, 1.35],
	"flat": [0.1, 0.1, 0.06, 0.1, 0.08, 0.12],
	"hold": [0.15, 0.2, 0.3, 0.3, 0.35, 0.35],
	"tap": [0.3, 0.4, 0.25, 0.4, 0.95, 1.1],
}

static var _spark: BoxMesh
static var _pen: ArrayMesh

var p: PilotPerson
var does := ""
var thing: Mesh
var masked := false
## 1 while the welding mask is up, 0 while it is down.
var mask_up := 1.0
## How far the head goes up or down for what the hands do (rad).
var nod := 0.0

var _tool := MeshInstance3D.new()
var _stick := MeshInstance3D.new()
var _time := 0.0
var _closed: Array[PackedFloat32Array] = []
var _fists: Array[String] = ["easy", "easy"]
## When the next sip or break is, and how long this one has been going on, or -1.
var _next := 5.0
var _busy := -1.0
var _long := 1.0
## Where the writing has got to.
var _line := 0.0
var _row := 0
var _taps := 0
var _tap_at := Vector2.ZERO
var _tap_from := Vector2.ZERO
## How far the wrench is pulled.
var _pulls := 0
## Which hand has the tool, and how it lies in it. The same for the pen, in the right hand.
var _tool_by := 1
var _tool_in := Transform3D.IDENTITY
var _stick_in := Transform3D.IDENTITY
var _flame: MeshInstance3D
var _light: OmniLight3D
var _sparks: CPUParticles3D
var _burning := false
## How far the torch is from the seam while it doesn't burn, from 0 to 1.
var _away := 1.0
var _burn_left := 0.6
## Whether they are putting the welding mask on, and how long that takes.
var _dons := false
const DONS := 1.35
## What somebody brings along who walks for a PilotFigure, see carry_on(): for each hand where it is
## before the chest, how it is turned and where the elbow is, or nothing, and what they have between
## their lips.
var _carried: Array = [null, null]
var _lips := MeshInstance3D.new()
var _lips_in := Transform3D.IDENTITY


func _init(who: PilotPerson) -> void:
	p = who
	for node: MeshInstance3D in [_tool, _stick, _lips]:
		node.material_override = GarageKit.paint()
		node.hide()
		add_child(node)
	for side in 2:
		_closed.append(PackedFloat32Array(FISTS.easy))


static func palm(side: int, much: float) -> Vector3:
	return PALM * Vector3(1.0 if side else -1.0, 1.0, 1.0) * much


## Does something else from now on.
func take(what: String, with: Mesh) -> void:
	does = what
	thing = with
	_time = 0.0
	_busy = -1.0
	_line = 0.0
	_row = 0
	_pulls = 0
	_taps = 0
	_burn_left = 0.9
	match what:
		"sip": _next = randf_range(3.0, 8.0)
		"write": _next = randf_range(7.0, 13.0)
		"tablet": _next = randf_range(1.5, 3.0)
		"wrench": _next = 0.9
		"wipe": _next = randf_range(6.0, 10.0)
	# They put the mask on first, and have it pushed up while they do something else.
	_dons = what == "weld" and not p.is_covered() and not masked
	var mesh := with
	match what:
		"wrench": mesh = PilotGear.wrench()
		"weld": mesh = PilotGear.mask() if _dons else PilotGear.torch()
		"wipe": mesh = PilotGear.rag()
		"tablet": mesh = PilotGear.tablet()
		"cover": mesh = p._cover.mesh
	_tool.mesh = mesh
	_tool.visible = mesh != null
	_stick.visible = what == "write"
	if what == "write":
		_stick.mesh = _pen_mesh()
	if what == "weld" and _light == null:
		_add_fire()


static func _pen_mesh() -> ArrayMesh:
	if _pen == null:
		var kit := PlaceKit.new()
		# Its tip is at the origin.
		kit.tube(Vector3(0, 0.012, 0), Vector3(0, 0.145, 0), 0.0045, 6, Color("23262e"), PlaceKit.SATIN)
		kit.tube(Vector3.ZERO, Vector3(0, 0.014, 0), 0.0012, 6, Color("9aa3ad"), PlaceKit.METAL, 0.0045)
		_pen = kit.mesh()
	return _pen


## Gets going slowly and comes to rest slowly, as hands do.
static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (6.0 * t - 15.0) + 10.0)


static func _during(t: float, from: float, till: float) -> float:
	return _ease((t - from) / (till - from))


# --- What the rest of the body needs to know ---

## Where they look for what they do, or FAR_AWAY if that isn't up to the hands.
func looks_at() -> Vector3:
	match does:
		"write":
			if _busy < 0.0:
				return p.transform * (_pad().origin * p.size)
		"read":
			return p.transform * (_paper().origin * p.size)
		"tablet":
			if fposmod(p._time * 0.055 + 0.1, 1.0) < 0.8:
				return p.transform * (_pad().origin * p.size)
	return FAR_AWAY


func may_glance() -> bool:
	return does in ["", "sip"]


## How far they lean: down, round and aside.
func lean() -> Vector3:
	match does:
		"write", "tablet", "read":
			return Vector3(-0.06, 0.0, 0.0)
		"cover":
			return Vector3(-0.05, 0.0, 0.0)
		"put":
			# As far down as the arm is too short.
			var far := p.into(p._at)
			var bows := _during(_time, 0.0, PUTS * 0.85) * (1.0 - _during(_time, PUTS, PUTS + 0.9))
			return Vector3(-1.15 if p._act == "sit" else -0.85, clampf(-far.x, -0.4, 0.4) * 1.2, 0.0) * bows
	if does not in WORKS or p._at == FAR_AWAY:
		return Vector3.ZERO
	var at := p.into(p._at)
	var shoulder := Vector3(p.bones.shoulder.x, p.bones.hip + p.bones.waist + p.bones.shoulder.y, 0.0)
	if does == "lift":
		return Vector3(clampf((at.y - shoulder.y) * 0.1, -0.1, 0.07), 0.0, 0.0)
	var need := shoulder.distance_to(at) - (0.56 if does == "wrench" else 0.62) * (p.bones.arm + p.bones.forearm) / 0.55
	var made := Vector3(-clampf(need, -0.05, 0.3) * 1.5 - clampf((shoulder.y - at.y) * 0.3, -0.05, 0.25), 0.0, 0.0)
	# The back goes along with the arm.
	if does == "wrench":
		made += Vector3(-0.025, -0.13, -0.05) * _pulled(_time - 0.06) + Vector3(0.0, 0.05, 0.0)
	elif does == "wipe":
		var rub := _rub(_time - 0.1)
		made += Vector3(rub.y * 0.25, -rub.x * 0.5, -rub.x * 0.2)
	return made


## How far their hips go down for it, when they aren't sitting (m).
func squat() -> float:
	if does != "put" or p._act == "sit":
		return 0.0
	return 0.46 * _during(_time, 0.0, PUTS * 0.9) * (1.0 - _during(_time, PUTS, PUTS_ALL + 0.25))


## How their feet are set for it, aside from how they stand.
func stance(side: int) -> Vector3:
	if does not in WORKS or does == "lift":
		return Vector3.ZERO
	return Vector3(-0.03, 0.0, -0.13) if side == 0 else Vector3(0.03, 0.0, 0.11)


# --- Where the hands are ---

## The space before the chest, as far as it is upright, from where the back begins.
func _front() -> Transform3D:
	var ahead := p._gq[B.CHEST] * Vector3.FORWARD
	return Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z)), p._gp[B.SPINE])


func _much() -> float:
	return 0.89 if p.bones.woman else 1.0


## Something flat to write on or read from, which lies on the left hand.
func _pad() -> Transform3D:
	var front := _front()
	return front * Transform3D(Basis.from_euler(Vector3(-0.95, 0.16, 0.0)), Vector3(-0.02, 0.1, -0.31) * _much())


func _paper() -> Transform3D:
	return _front() * Transform3D(Basis.from_euler(Vector3(-0.72, 0.0, 0.0)), Vector3(0.0, 0.15, -0.34) * _much())


## How a hand is turned whose fingers and thumb point there.
static func turned(point: Vector3, thumb: Vector3) -> Basis:
	return PilotFigure._hand_basis(point, thumb)


## Puts a closed hand round something that is there.
func _grab(side: int, at: Vector3, turn: Basis, elbow: Vector3, share := 1.0) -> void:
	p.bend_arm(side, at - turn * palm(side, p.bones.hand), turn.get_rotation_quaternion(), elbow, share)


## What is in a hand lies in it as it will once the hand is there, and goes along with it until then.
func _keep(by: int, wrist: Vector3, turn: Basis, at: Transform3D) -> Transform3D:
	_tool_by = by
	return Transform3D(turn, wrist).affine_inverse() * at


## Brings along what a PilotFigure has in its hands and between its lips, with the arms as they are.
func carry_on(other: PilotFigure) -> void:
	_carried = [null, null]
	does = ""
	thing = null
	_stick.hide()
	_tool.visible = other._does != "" and other._held != null and other._tool.visible
	if _tool.visible:
		does = "carry"
		thing = other._held
		_tool.mesh = other._tool.mesh
		var chest := Transform3D(Basis(p._gq[B.UPPER_CHEST]), p._gp[B.UPPER_CHEST]).affine_inverse()
		for side in 2:
			if other._held_by < 0 or other._held_by == side:
				var arm := B.ARM_L + side * PilotRig.ARM
				_carried[side] = [chest * p._gp[arm + 2], (chest.basis * Basis(p._gq[arm + 2])).get_rotation_quaternion(), chest.basis * (p._gp[arm + 1] - (p._gp[arm] + p._gp[arm + 2]) * 0.5)]
		_tool_by = maxi(other._held_by, 0)
		var hand := B.HAND_L + _tool_by * PilotRig.ARM
		_tool_in = Transform3D(Basis(p._gq[hand]), p._gp[hand]).affine_inverse() * (Transform3D(Basis(Vector3.UP, other._body.rotation.y)) * other._tool.transform)
	_lips.visible = other._from_lips and other._second != null
	if _lips.visible:
		_lips.mesh = other._second.mesh
		_lips_in = other._face.transform.orthonormalized().affine_inverse() * other._second.transform


func _carry() -> void:
	var chest := Transform3D(Basis(p._gq[B.UPPER_CHEST]), p._gp[B.UPPER_CHEST])
	for side in 2:
		if _carried[side]:
			_fists[side] = "grip"
			p.bend_arm(side, chest * (_carried[side][0] as Vector3), chest.basis.get_rotation_quaternion() * (_carried[side][1] as Quaternion), chest.basis * (_carried[side][2] as Vector3))


## Says where both hands are now. The body is where it will be already.
func reach(delta: float) -> void:
	_time += delta
	nod = 0.0
	_fists = ["easy", "easy"]
	# On the way they only carry it: a cup before them, and everything else at their side.
	var goes := p._walk != null
	if not goes or does in ["sip", "write", "read", "tablet", "cover", "carry", "lift"]:
		match does:
			"carry": _carry()
			"sip": _sip(delta)
			"write": _write(delta)
			"read": _read()
			"tablet": _tablet(delta)
			"wrench": _wrench()
			"weld": _weld(delta)
			"wipe": _wipe(delta)
			"lift": _lift()
			"put": _put()
			"cover": _put_cover()
			_: _also(delta)
	elif _tool.visible:
		_fists[1] = "grip"
	for side in 2:
		var want: Array = FISTS[_fists[side]]
		for i in 6:
			_closed[side][i] = lerpf(_closed[side][i], want[i], 1.0 if p._snaps else 1.0 - exp(-7.0 * delta))
		_close(side, _closed[side])


## More that hands can do, see GarageHands.
func _also(_delta: float) -> void:
	pass


## Bends the fingers of a hand.
func _close(side: int, by: PackedFloat32Array) -> void:
	var out := 1.0 if side == 0 else -1.0
	var hand := B.HAND_L + side * PilotRig.ARM
	p._new[hand + 1] = Quaternion.from_euler(Vector3(-0.25 * by[0], out * by[0] * 0.9, out * by[0] * 0.9))
	p._new[hand + 2] = Quaternion(Vector3.BACK, out * by[1])
	for i in 4:
		p._new[hand + 3 + i] = Quaternion(Vector3.BACK, out * by[2 + i])


# --- A coffee ---

func _sip(delta: float) -> void:
	_fists[1] = "mug"
	_next -= delta
	if _next <= 0.0 and _busy < 0.0 and p._walk == null and p._since > 1.5:
		_busy = 0.0
	if _busy >= 0.0:
		_busy += delta
		if _busy > 5.6:
			_busy = -1.0
			_next = randf_range(14.0, 32.0)
	var t := maxf(_busy, 0.0)
	var up := _during(t, 0.0, 1.35) * (1.0 - _during(t, 3.7, 5.4))
	var drinks := _during(t, 1.05, 1.7) * (1.0 - _during(t, 2.9, 3.6))
	nod = drinks * 0.13 - _during(t, 0.5, 1.2) * (1.0 - _during(t, 1.3, 1.8)) * 0.06
	var low: Vector3
	var low_turn := turned(Vector3(-0.62, -0.05, -0.78), Vector3(0.0, 1.0, 0.1))
	var elbow := Vector3(0.55, -1.0, 0.35)
	if p._act == "sit":
		# It stands on the thigh.
		var knee := p._gp[B.THIGH_R].lerp(p._gp[B.SHIN_R], 0.66)
		low = knee + Vector3(-0.015, 0.125, 0.0)
	else:
		low = _front() * (Vector3(0.14, 0.055, -0.3) * _much())
	var head := p.mouth()
	var level := Basis(Vector3.UP, head.basis.get_euler().y)
	var tilt := Basis(Vector3.RIGHT, 0.12 * up + 0.78 * drinks)
	var high := head.origin + level * Vector3(0.0, -0.004, -0.012) - level * tilt * Vector3(0.0, 0.05, 0.043)
	var high_turn := level * tilt * turned(Vector3(-0.74, 0.42, -0.52), Vector3(0.35, 0.9, 0.1))
	var at := low.lerp(high, up) + Vector3(0.03, 0.0, -0.05) * sin(up * PI)
	var turn := Basis(low_turn.get_rotation_quaternion().slerp(high_turn.get_rotation_quaternion(), up))
	_grab(1, at, turn, elbow.lerp(Vector3(0.7, -1.0, 0.1), up))
	_tool_in = _keep(1, at - turn * palm(1, p.bones.hand), turn, Transform3D(Basis.IDENTITY.slerp(level * tilt, up), at))


## Puts the cup down on the floor and comes up again. It stays there from PUTS on.
func _put() -> void:
	var t := _time / PUTS
	_fists[1] = "mug" if t < 1.0 else "hold"
	var low := p.into(p._at) + Vector3.UP * 0.005
	var knee := p._gp[B.THIGH_R].lerp(p._gp[B.SHIN_R], 0.66) + Vector3(-0.015, 0.125, 0.0)
	if p._act != "sit":
		knee = p._gp[B.HIPS] + Vector3(0.17, 0.12, -0.3)
	var down := _ease(t)
	var at := knee.lerp(low, down) + Vector3(0.0, 0.0, -0.12) * sin(down * PI)
	if t > 1.0:
		at += Vector3(0.06, 0.03, 0.04) * _ease((t - 1.0) * 4.0)
	var turn := turned(Vector3(-0.62, -0.05 - 0.45 * down, -0.78), Vector3(0.0, 1.0, 0.1 - 0.3 * down))
	_grab(1, at, turn, Vector3(0.7, -0.6, 0.35))
	if p._act != "sit":
		# The other hand leans on the knee.
		var leans := squat() / 0.46
		var on := p._gp[B.SHIN_L] + Vector3(0.0, 0.1, 0.06)
		var flat := turned(Vector3(0.12, -0.35, -1.0), Vector3(0.0, 1.0, -0.35)).get_rotation_quaternion()
		p.bend_arm(0, p._gp[B.HAND_L].lerp(on, leans), p._gq[B.HAND_L].slerp(flat, leans), Vector3(-0.8, -0.4, 0.4))
	if t < 1.0:
		_tool_in = _keep(1, at - turn * palm(1, p.bones.hand), turn, Transform3D(Basis.IDENTITY, at))
	else:
		_tool.hide()


# --- Something to write, to read and to tap on ---

func _hold_pad() -> Transform3D:
	var pad := _pad()
	_fists[0] = "hold"
	var turn := pad.basis * turned(Vector3(1.0, 0.12, -0.12), Vector3(-0.1, 1.0, 0.0))
	var wrist := pad * (Vector3(-0.15, -0.025, -0.035) * Vector3(_much(), 1.0, 1.0))
	_tool_in = _keep(0, wrist, turn, pad)
	if p._walk == null:
		p.bend_arm(0, wrist, turn.get_rotation_quaternion(), Vector3(-0.45, -1.0, 0.3))
	return pad


func _write(delta: float) -> void:
	var pad := _hold_pad()
	_fists[1] = "pen"
	_next -= delta
	if p._walk:
		_busy = -1.0
	elif _busy < 0.0:
		if _next <= 0.0:
			# Looks up for a while, and thinks.
			_busy = 0.0
			_long = randf_range(3.0, 7.5)
	else:
		_busy += delta
		if _busy > _long:
			_busy = -1.0
			_next = randf_range(8.0, 18.0)
	var rests := 0.0
	if _busy >= 0.0:
		rests = _during(_busy, 0.0, 0.7) * (1.0 - _during(_busy, _long - 0.7, _long))
	elif _time > 1.0:
		_line += delta * 0.17
	# A line of words, and then back for the next one.
	if _line >= 1.0:
		_line -= 1.0
		_row = (_row + 1) % 5
	var t := clampf(_line / 0.9, 0.0, 1.0)
	var back := _ease((_line - 0.9) / 0.1)
	var word := 0.5 + 0.5 * signf(sin(t * 34.0))
	var tip := Vector3(lerpf(0.015, 0.095, t - back * t), 0.055 - 0.024 * lerpf(_row, (_row + 1) % 5, back), 0.011)
	tip += Vector3(sin(_time * 19.0) * 0.0025, sin(_time * 23.0 + 1.0) * 0.0035, 0.0) * word * (1.0 - back) * (1.0 - rests)
	tip.z += 0.006 * (1.0 - word) + 0.012 * sin(back * PI) + 0.022 * rests
	tip += Vector3(0.025, -0.03, 0.0) * rests
	var lies := (pad.basis * Vector3(0.42, -0.38, 0.82)).normalized()
	var at := pad * tip
	var turn := pad.basis * turned(Vector3(-0.62, 0.55, -0.56), Vector3(-0.72, -0.1, 0.1))
	# The pen is between the thumb and the first finger.
	var pinch := turn * (Vector3(-0.04, -0.105, -0.035) * p.bones.hand)
	var wrist := at + lies * 0.04 - pinch
	_stick_in = Transform3D(turn, wrist).affine_inverse() * Transform3D(Basis(Quaternion(Vector3.UP, lies)), at)
	if p._walk == null:
		p.bend_arm(1, wrist, turn.get_rotation_quaternion(), Vector3(0.5, -1.0, 0.3))


func _read() -> void:
	var page := _paper()
	page.origin.y += sin(p._time * 0.5) * 0.004
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_fists[side] = "hold"
		var turn := page.basis * turned(Vector3(-out * 0.25, 0.75, -0.6), Vector3(-out * 0.5, 0.35, 0.8))
		var wrist := page * Vector3(out * 0.1, -0.09, 0.0) - turn * (Vector3(-0.03 * out, -0.085, -0.035) * p.bones.hand)
		if side == 0:
			_tool_in = _keep(0, wrist, turn, page)
		if p._walk == null:
			p.bend_arm(side, wrist, turn.get_rotation_quaternion(), Vector3(out * 0.5, -1.0, 0.25))


func _tablet(delta: float) -> void:
	var pad := _hold_pad()
	_fists[1] = "tap"
	_next -= delta
	if _busy < 0.0 and _next <= 0.0:
		_busy = 0.0
		_taps = randi_range(1, 3)
		_tap_from = Vector2(0.085, -0.055)
		_tap_at = Vector2(randf_range(-0.05, 0.08), randf_range(-0.04, 0.045))
	var tip := Vector3(0.085, -0.055, 0.035)
	if _busy >= 0.0:
		_busy += delta
		# There, a tap, and on to the next one or back.
		var t := _busy / 0.95
		if t >= 1.0:
			_busy = 0.0
			_tap_from = _tap_at
			_taps -= 1
			_tap_at = Vector2(randf_range(-0.05, 0.08), randf_range(-0.04, 0.045)) if _taps > 0 else Vector2(0.085, -0.055)
			if _taps < 0:
				_busy = -1.0
				_next = randf_range(3.5, 9.0)
			t = 0.0
		var on := _tap_from.lerp(_tap_at, _ease(t / 0.55)) if _busy >= 0.0 else _tap_from
		var down := _during(t, 0.55, 0.72) * (1.0 - _during(t, 0.76, 0.95)) if _taps > 0 and _busy >= 0.0 else 0.0
		tip = Vector3(on.x, on.y, 0.035 - 0.026 * down)
	var turn := pad.basis * turned(Vector3(-0.55, 0.62, -0.56), Vector3(-0.8, -0.2, 0.3))
	if p._walk == null:
		p.bend_arm(1, pad * tip - turn * (Vector3(-0.045, -0.158, -0.022) * p.bones.hand), turn.get_rotation_quaternion(), Vector3(0.5, -1.0, 0.3))


# --- Work at the ship ---

## Where they work, in the space of the body, and how what they touch there lies.
func _place_of() -> Transform3D:
	var at := p.into(p._at) if p._at != FAR_AWAY else Vector3(0.0, 1.2 * p.bones.hip / 0.92, -0.6)
	var lies := Basis.IDENTITY
	if p.surface != Vector3.ZERO:
		var way := p.transform.basis.inverse() * p.surface
		if way.z > -0.3:
			lies = Basis(Quaternion(Vector3.BACK, way.normalized()))
	return Transform3D(lies, at)


## Puts a tool in the right hand so that `end` of it, in the tool's space, is there.
func _aim(to: Vector3, end: Vector3, point: Vector3, thumb: Vector3, elbow: Vector3) -> void:
	var turn := turned(point, thumb)
	_fists[1] = "grip"
	_grab(1, to - turn * end, turn, elbow)


## How far the wrench is pulled: a few slow pulls, then a look at it.
func _pulled(time: float) -> float:
	var t := fposmod(time, 13.0)
	if t > 9.3:
		return 0.0
	t = fposmod(t, 2.3)
	return _during(t, 0.35, 1.25) * (1.0 - _during(t, 1.45, 2.2))


func _wrench() -> void:
	var place := _place_of()
	var lies := place.basis
	var pulled := _pulled(_time)
	var turn := lerpf(0.55, -0.42, pulled)
	_aim(place * Vector3(0, 0, 0.02), PilotGear.WRENCH_TIP, lies * Vector3(-0.1, 0.25, -1.0), lies * -Vector3(cos(turn), sin(turn), 0.12), Vector3(0.7, -0.8, 0.35))
	# The other hand holds on to what it is on.
	var rest := lies * turned(Vector3(0.45, 0.62, -0.6), Vector3(0.75, -0.3, 0.55))
	_fists[0] = "hold"
	p.bend_arm(0, place * Vector3(-0.17, -0.09, 0.07), rest.get_rotation_quaternion(), Vector3(-0.7, -0.85, 0.25))


func _rub(time: float) -> Vector2:
	# From side to side, a little further down each time, and then up again.
	var t := time * 2.1
	return Vector2(sin(t) * 0.13, 0.05 * sin(time * 0.37) + 0.022 * cos(t))


func _wipe(delta: float) -> void:
	_next -= delta
	if _busy < 0.0 and _next <= 0.0:
		_busy = 0.0
		_long = randf_range(2.0, 4.0)
	elif _busy >= 0.0:
		_busy += delta
		_time -= delta * _during(_busy, 0.0, 0.5) * (1.0 - _during(_busy, _long - 0.5, _long))
		if _busy > _long:
			_busy = -1.0
			_next = randf_range(7.0, 14.0)
	var away := _during(_busy, 0.0, 0.8) * (1.0 - _during(_busy, _long - 0.8, _long)) if _busy >= 0.0 else 0.0
	var place := _place_of()
	var lies := place.basis
	var rub := _rub(_time)
	var turn := lies * turned(Vector3(-0.35, 0.88, -0.1), Vector3(-0.9, -0.35, 0.05))
	_fists[1] = "flat"
	p.bend_arm(1, place * Vector3(rub.x + 0.02, rub.y, 0.012 + 0.07 * away) - turn * (Vector3(-0.022, -0.085, 0.0) * p.bones.hand), turn.get_rotation_quaternion(), Vector3(0.75, -0.75, 0.3))


func _weld(delta: float) -> void:
	if _dons:
		_time = minf(_time, DONS)
		_burn_left = 1.1
		var on := p.head_at() * Transform3D(Basis(Vector3.RIGHT, PilotGear.PUSHED_UP), PilotGear.HINGE)
		_put_over(_time / DONS, on, Vector3(0.0, 0.05, -0.14))
		if _time >= DONS:
			_dons = false
			masked = true
			mask_up = 1.0
			_time = 0.0
			_tool.mesh = PilotGear.torch()
			_tool.hide()
			p._show_head()
			p._ask(0.0, 0.8)
		return
	# The torch is where they work.
	_tool.visible = _tool.visible or _time > 0.5
	var place := _place_of()
	_away += ((0.0 if _burning or _burn_left < 0.45 else 1.0) - _away) * (1.0 - exp(-6.0 * delta))
	var along := sin(_time * 0.21) * 0.045
	var to := place * Vector3(along + sin(_time * 1.9) * 0.0025, sin(_time * 2.7) * 0.0015, 0.012)
	to += Vector3(0.012, 0.012, 0.045) * _away
	var from := p._gp[B.ARM_R]
	_aim(to, PilotGear.TORCH_TIP, (to - from).normalized() + Vector3(-0.3, 0.12, 0.0), Vector3(-0.28, 1.0, -0.15), Vector3(0.75, -0.65, 0.3))
	# The other hand steadies it from below.
	_fists[0] = "grip"
	var turn := turned(Vector3(0.62, 0.3, -0.75), Vector3(0.1, 1.0, 0.2))
	p.bend_arm(0, _wrist(1) + Vector3(-0.1, -0.055, 0.01) * p.bones.hand, turn.get_rotation_quaternion(), Vector3(-0.75, -0.75, 0.2))


## Where a wrist will be, after bend_arm().
func _wrist(side: int) -> Vector3:
	var arm := B.ARM_L + side * PilotRig.ARM
	var upper := p._gq[arm - 1] * p._new[arm]
	return p._gp[arm] + upper * Vector3(0.0, -p.bones.arm, 0.0) + upper * p._new[arm + 1] * Vector3(0.0, -p.bones.forearm, 0.0)


func _lift() -> void:
	var at := p.into(p._at) if p._at != FAR_AWAY else Vector3(0.0, 1.9, -0.3)
	at.y += sin(_time * 0.8) * 0.004
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_fists[side] = "hold"
		var turn := turned(Vector3(out * 0.2, 0.45, -0.9), Vector3(-out * 0.8, 0.35, 0.3))
		p.bend_arm(side, at + Vector3(out * 0.17, -0.05, 0.09), turn.get_rotation_quaternion(), Vector3(out * 0.8, -0.5, -0.4))


# --- The helmet ---

## Puts the helmet or mask on.
func _put_cover() -> void:
	var t := clampf(p._since / p.COVERS, 0.0, 1.0)
	if t >= 1.0:
		if not p.is_covered():
			p.look.covered = true
			p._show_head()
			p.cover_changed.emit()
		_tool.hide()
		if _busy < 0.0:
			_busy = 0.0
			p._ask(0.0, 0.7)
		return
	var flat := _tool.mesh != null and _tool.mesh.get_aabb().size.z < 0.2
	_put_over(t, p.head_at(), Vector3(0.0, 0.02, -0.16) if flat else Vector3(0.0, 0.24, -0.08))


## Brings what goes on the head from before the belly to `by` off its place, and then there.
func _put_over(t: float, place: Transform3D, by: Vector3) -> void:
	var box := _tool.mesh.get_aabb() if _tool.mesh else AABB(Vector3.ONE * -0.12, Vector3.ONE * 0.24)
	var from := _front() * Vector3(0.0, 0.1, -0.34) - place.basis * box.get_center()
	var at := place
	at.origin = from.lerp(place.origin + by, _during(t, 0.3, 0.74)).lerp(place.origin, _during(t, 0.62, 0.98))
	_tool.transform = at
	# It is in their hands, so there is none to see before those are there.
	_tool.visible = t > 0.42
	var middle := at * box.get_center()
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_fists[side] = "hold"
		var turn := turned(Vector3(-out * 0.12, 1.0, -0.25), Vector3(0.0, 0.25, 1.0))
		p.bend_arm(side, Vector3(at.origin.x + out * (box.size.x * 0.5 + 0.03), middle.y - 0.1, lerpf(at.origin.z, middle.z, 0.5)), turn.get_rotation_quaternion(), Vector3(out, -0.7, -0.1))


# --- What is shown ---

## Puts the tools into the hands, as they are now.
func show_things(delta: float) -> void:
	var still := p._walk == null
	if masked:
		mask_up = move_toward(mask_up, 0.0 if does == "weld" and still and _time > 0.8 else 1.0, delta * 2.6)
		if not p.is_seen() and does != "weld":
			# It is back where it was before anybody looks.
			masked = false
			p._show_head()
	if _tool.visible:
		var hand := Transform3D(Basis(p._gq[B.HAND_R]), p._gp[B.HAND_R])
		if does in ["wrench", "weld", "wipe"] and not _dons:
			_tool.transform = hand * Transform3D(Basis.IDENTITY, palm(1, p.bones.hand))
		elif does != "cover" and not _dons:
			_tool.transform = Transform3D(Basis(p._gq[B.HAND_L + _tool_by * PilotRig.ARM]), p._gp[B.HAND_L + _tool_by * PilotRig.ARM]) * _tool_in
			_stick.transform = hand * _stick_in
	if _lips.visible:
		_lips.transform = p.head_at().orthonormalized() * _lips_in
	_fire(delta, still)


func _fire(delta: float, still: bool) -> void:
	if _light == null:
		return
	_burn_left -= delta
	if does != "weld" or not still or _dons or masked and mask_up > 0.05:
		_burning = false
		_burn_left = maxf(_burn_left, 0.25)
	elif _burn_left <= 0.0:
		_burning = not _burning
		_burn_left = randf_range(2.2, 5.5) if _burning else randf_range(0.8, 2.4)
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


## The torch's light and sparks, as those of PilotFigure.
func _add_fire() -> void:
	_flame = MeshInstance3D.new()
	_flame.mesh = PilotGear.flame()
	_flame.material_override = GarageKit.paint()
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_light = GarageKit.bulb(self, Vector3.ZERO, Color("a9cdff"), 1.0, 2.4)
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
	add_child(_sparks)
	_light.hide()
	_flame.hide()
