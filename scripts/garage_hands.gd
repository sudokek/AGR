class_name GarageHands
extends PilotHands
## What the racers and their crews do with their hands in the race hall, on top of what PilotHands
## has. Each is one thing somebody can be at for a whole visit, so most of the time next to nothing
## happens: a coin goes up now and then, and nobody draws card after card.
##
## What there is: talk, point, call, hold, swirl, toss, fiddle, cards, pad, lap, radio, wrist, sweep,
## pour, smoke, pipe, curl, touch and stretch.

## Seconds between two times of it, and how long one of them takes.
const PAUSES := {"toss": Vector2(3.0, 9.0), "cards": Vector2(6.0, 15.0), "radio": Vector2(9.0, 22.0), "wrist": Vector2(12.0, 30.0), "point": Vector2(9.0, 20.0),
	"smoke": Vector2(9.0, 17.0), "pipe": Vector2(10.0, 20.0), "swirl": Vector2(14.0, 30.0), "pour": Vector2(20.0, 40.0), "stretch": Vector2(16.0, 34.0), "fiddle": Vector2(5.0, 12.0), "sweep": Vector2(8.0, 16.0), "curl": Vector2(9.0, 18.0), "wave": Vector2(5.0, 9.0), "hold": Vector2(8.0, 18.0)}
const LONG := {"toss": 1.25, "cards": 4.2, "radio": 7.0, "wrist": 3.6, "point": 4.0, "smoke": 4.6, "pipe": 5.2, "swirl": 5.2, "pour": 11.0, "stretch": 7.5, "fiddle": 3.4, "sweep": 6.0, "curl": 15.0, "wave": 3.6, "hold": 4.5}
## Where the lips go on what somebody drinks or eats, from the middle of the fist, and how far it is
## tipped for that (rad).
const RIMS := {"beer": [Vector3(0.0, 0.13, 0.012), 1.0], "bowl": [Vector3(0.0, 0.035, 0.078), 0.6], "sandwich": [Vector3(0.0, 0.085, 0.0), 0.05], "wine": [Vector3(0.0, 0.125, 0.027), 0.8], "glass": [Vector3(0.0, 0.045, 0.033), 0.8]}
## What they look at while they have it in their hands.
const WATCHED: Array[String] = ["fiddle", "cards", "pad"]
## Where a bottle stands beside whoever sits on the crates (m).
const BOTTLE := Vector3(0.47, 0.36, 0.02)

## Which of PilotProps they have.
var prop := ""
## What they point at, in the space of the parent.
var shows := Vector3.INF
## Something big they carry before them with both hands, and how far up to its place it is (0 to 1).
var carried: Node3D
var _raised := 0.0
var _second: MeshInstance3D
var _smoke: CPUParticles3D
var _looks := Vector3.INF
## When the next time of a thing is, and how long it has been going on, or -1.
var _wait := 4.0
var _goes := -1.0
## How long this pause is.
var _rested := 0.0


func take(what: String, with: Mesh) -> void:
	super(what, with)
	_goes = -1.0
	if PAUSES.has(what):
		_wait = randf_range(0.3, 1.0) * (PAUSES[what] as Vector2).y * 0.6
	if what == "pour" and _second == null:
		_second = _extra(PilotProps.mesh("whiskey"))
	if _second:
		_second.visible = what == "pour"
	if what == "wave":
		_wait = randf_range(0.0, 0.5)
	if what in ["smoke", "pipe"]:
		_add_smoke()


func _extra(mesh: Mesh) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = GarageKit.paint()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made


func _add_smoke() -> void:
	if _smoke == null:
		_smoke = PilotProps.smoke()
		add_child(_smoke)


## Has something between the lips from now on that burns, with both hands free.
func light_up(with: Mesh) -> void:
	_lips.mesh = with
	_lips.show()
	var ahead := Vector3(0.3, -0.12, -1.0).normalized()
	var up := Vector3.UP.slide(ahead).normalized()
	var aside := ahead.cross(up)
	var turn := Basis(ahead, up * -0.85 + aside * 0.53, aside * -0.85 - up * 0.53)
	_lips_in = Transform3D(turn, Vector3(0.016, -0.077, -0.114) - turn * PilotProps.LIPS)
	_add_smoke()


# --- What the rest of the body needs to know ---

func looks_at() -> Vector3:
	if does in WATCHED or does == "hold" and prop == "phone" or does in ["hold", "wrist", "sweep", "pour"] and _goes >= 0.0:
		return p.transform * (_looks * p.size) if _looks != FAR_AWAY else FAR_AWAY
	if does == "point" and _goes >= 0.0 and shows != FAR_AWAY:
		return shows
	return super()


func may_glance() -> bool:
	return super() or does in ["talk", "toss", "smoke", "pipe", "swirl", "hold", "wrist", "curl", "lap", "call"]


func lean() -> Vector3:
	match does:
		"fiddle", "cards", "hold": return Vector3(-0.04, 0.0, 0.0)
		"sweep": return Vector3(-0.14, 0.0, 0.0)
		"stretch":
			var t := maxf(_goes, 0.0) / LONG.stretch
			return Vector3(0.05, 0.0, 0.2 * sin(_during(t, 0.25, 0.8) * TAU)) * _during(t, 0.05, 0.3) * (1.0 - _during(t, 0.75, 1.0))
		"lap", "pad":
			var turn := sin(p._time * 0.5) * 0.6 + sin(p._time * 0.83 + 1.0) * 0.4
			return Vector3(-0.05, 0.0, -turn * 0.09)
	if p._act == "kneel":
		return Vector3.ZERO
	if p._act == "lean":
		return Vector3(0.17, 0.0, 0.0)
	if does == "touch":
		return Vector3(-0.05, -0.08, 0.0)
	return super()


func stance(side: int) -> Vector3:
	if p._act == "lean":
		return Vector3(0.0, 0.0, -0.3 if side == 0 else -0.24)
	if p._act == "kneel":
		return Vector3.ZERO
	return super(side)


# --- Where the hands are ---

## How far into it they are, in seconds, or -1 in between.
func _now(delta: float) -> float:
	if _goes < 0.0:
		_wait -= delta
		if _wait <= 0.0 and p._since > 1.0:
			_goes = 0.0
	else:
		_goes += delta
		if _goes > float(LONG[does]):
			_goes = -1.0
			var pause: Vector2 = PAUSES[does]
			_wait = randf_range(pause.x, pause.y)
			_rested = _wait
	return _goes


## How far up something is that goes up, stays there and comes down again (0 to 1).
static func _up(t: float, long: float, rises: float) -> float:
	return 0.0 if t < 0.0 else _during(t, 0.0, rises) * (1.0 - _during(t, long - rises, long))


## Puts a hand somewhere before the chest. Returns where its closed fist is and how it is turned.
func _arm(side: int, where: Vector3, point: Vector3, thumb: Vector3, elbow: Vector3, share := 1.0) -> Transform3D:
	var front := _front()
	var turn := front.basis * turned(point, thumb)
	var at := front * (where * _much())
	_grab(side, at, turn, front.basis * elbow, share)
	return Transform3D(turn, at)


## What is in a hand, standing this way in the space before the chest.
func _in(by: int, hand: Transform3D, turn := Basis.IDENTITY, off := Vector3.ZERO) -> void:
	_tool_in = _keep(by, hand.origin - hand.basis * palm(by, p.bones.hand), hand.basis, Transform3D(_front().basis * turn, hand.origin + off))


func _also(delta: float) -> void:
	var front := _front()
	var up := Vector3.UP
	var t := p._time + p._salt
	match does:
		"":
			if p._act == "guard":
				_behind()
			elif p._act == "nap" or p._act == "lounge":
				_under_head()
		"call":
			_fists[1] = "hold"
			_tool_by = 1
			_tool_in = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI), palm(1, p.bones.hand) + Vector3(-0.005, -0.035, -0.01))
			_looks = FAR_AWAY
		"point":
			var now := _now(delta)
			var on := _up(now, LONG.point, 0.9)
			if on > 0.0:
				var from := p._gp[B.ARM_R]
				var way := (p.into(shows) - from).normalized() if shows != FAR_AWAY else Vector3(0.5, 0.3, -1.0).normalized()
				var turn := turned(way, up)
				if on > 0.4:
					_fists[1] = "tap"
				p.bend_arm(1, from + way * (p.bones.arm + p.bones.forearm) * 0.95, turn.get_rotation_quaternion(), Vector3(0.8, -1.0, 0.2), on)
		"hold": _hold(delta)
		"sip": pass
		"swirl": _swirl(delta)
		"toss":
			var now := _now(delta)
			_fists[1] = "hold"
			var gone := maxf(now, 0.0)
			# Down a bit, up it goes, and the hand gives way when it comes back.
			var dips := 0.05 * sin(_during(gone, 0.0, 0.34) * PI) + 0.04 * sin(_during(gone, 0.92, 1.25) * PI)
			var flies := clampf((gone - 0.3) / 0.62, 0.0, 1.0)
			var hand := _arm(1, Vector3(0.17, 0.08 - dips, -0.31), Vector3(-0.15, 0.1, -1.0), Vector3(1.0, 0.25, 0.0), Vector3(0.6, -1.0, 0.3))
			_in(1, hand, Basis(Vector3.RIGHT, flies * TAU * (2.0 if prop == "coin" else 1.0)), Vector3(0.0, 0.035 + 1.9 * flies * (1.0 - flies), 0.0))
		"fiddle":
			var now := _now(delta)
			var rests := _up(now, LONG.fiddle, 0.8)
			_fists = ["grip", "pen"]
			var hand := _arm(0, Vector3(-0.1, 0.11, -0.29), Vector3(0.6, 0.1, -0.8), up, Vector3(-0.6, -1.0, 0.2))
			_arm(1, Vector3(0.09 + sin(t * 1.5) * 0.014 + 0.05 * rests, 0.16 + sin(t * 1.1) * 0.014 - 0.05 * rests, -0.29), Vector3(-0.8, -0.3, -0.5), Vector3(-0.2, 0.6, -0.8), Vector3(0.7, -1.0, 0.1))
			_in(0, hand)
			_looks = hand.origin
		"cards":
			var now := _now(delta)
			var draws := _up(now, LONG.cards, 1.2)
			_fists = ["hold", "pen"]
			var hand := _arm(0, Vector3(-0.08, 0.11, -0.31), Vector3(0.7, 0.2, -0.7), up, Vector3(-0.6, -1.0, 0.2))
			_arm(1, Vector3(0.06, 0.14, -0.31).lerp(Vector3(0.16, 0.22, -0.3), draws), Vector3(-0.6, 0.6, -0.6), Vector3(-0.3, 0.5, 0.8), Vector3(0.7, -1.0, 0.1))
			_in(0, hand)
			_looks = hand.origin + up * 0.05
		"pad":
			var turn := lean().z * 2.0
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				_fists[side] = "hold"
				_arm(side, Vector3(out * 0.1, 0.09 - out * turn * 0.05, -0.3), Vector3(-out * 0.5, 0.2, -0.9), Vector3(-out * 0.3, 1.0, 0.2), Vector3(out * 0.7, -1.0, 0.2))
			var at := front * Transform3D(Basis.from_euler(Vector3(-0.6, 0.0, turn * 0.5)), Vector3(0.0, 0.11, -0.345) * _much())
			_tool_in = _keep(0, _wrist(0), turned(Vector3(0.5, 0.2, -0.9), Vector3(0.3, 1.0, 0.2)), at)
			_looks = at.origin
		"lap":
			# A lap in the head, both hands on controls nobody else sees.
			var turn := lean().z * 3.0
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				_fists[side] = "grip"
				_arm(side, Vector3(out * 0.14, 0.11 - out * turn * 0.12, -0.34), Vector3(-out * 0.3, 0.1, -1.0), up, Vector3(out * 0.6, -1.0, 0.2))
		"radio":
			# A finger on the ear, as it is loud in here.
			var on := _up(_now(delta), LONG.radio, 1.0)
			if on > 0.3:
				_fists[1] = "tap"
			var head := p.head_at().orthonormalized()
			var turn := head.basis * turned(Vector3(-0.35, 1.0, -0.1), Vector3(-0.2, 0.1, 1.0))
			p.bend_arm(1, head * Vector3(0.105, 0.02, 0.0) - turn * (Vector3(-0.03, -0.15, -0.03) * p.bones.hand), turn.get_rotation_quaternion(), Vector3(1.0, -0.8, -0.2), on)
		"wrist":
			var on := _up(_now(delta), LONG.wrist, 0.9)
			if on > 0.0:
				var hand := _arm(0, Vector3(-0.03, 0.17, -0.31), Vector3(1.0, 0.08, -0.2), Vector3(0.0, 0.35, 1.0), Vector3(-1.0, -0.6, 0.1), on)
				_looks = hand.origin + Vector3(-0.1, 0.0, 0.0)
		"sweep": _sweep(delta)
		"pour": _pour(delta)
		"smoke", "pipe": _puff(delta)
		"curl":
			var now := _now(delta)
			var on := _up(now, LONG.curl, 1.0)
			var lift := (0.5 - 0.5 * cos(maxf(now, 0.0) / LONG.curl * TAU * 5.0)) * on
			_fists[1] = "grip"
			var hand := _arm(1, Vector3(0.24, -0.17, -0.1).lerp(Vector3(0.2, 0.2, -0.24), lift), Vector3(-0.1, lerpf(-0.95, 0.8, lift), lerpf(-0.3, 0.1, lift)), Vector3(0.95, 0.0, -0.3), Vector3(0.25, -1.0, 0.35))
			_in(1, hand)
		"wave":
			var now := _now(delta)
			var on := _up(now, LONG.wave, 0.7)
			if on > 0.0:
				var sways := sin(now * 6.0) * 0.28 * on
				_fists[1] = "flat"
				_arm(1, Vector3(0.3 + sways * 0.1, 0.62, -0.16), Vector3(0.1 + sways, 1.0, -0.1), Vector3(-1.0, 0.1, -0.2), Vector3(1.0, -0.7, 0.0), on)
		"touch":
			# One hand on the hull, and no hurry.
			var place := _place_of()
			_fists[1] = "flat"
			var turn := place.basis * turned(Vector3(-0.3, 0.9, -0.2), Vector3(-0.95, -0.3, 0.0))
			p.bend_arm(1, place * Vector3(0.0, 0.0, 0.012) - turn * (Vector3(-0.022, -0.085, 0.0) * p.bones.hand), turn.get_rotation_quaternion(), Vector3(0.7, -0.9, 0.3))
		"stretch":
			# Up with both hands, a bit to one side and to the other, and that's it for a while.
			var on := _up(_now(delta), LONG.stretch, 2.0)
			if on > 0.0:
				var chest := Transform3D(Basis(p._gq[B.UPPER_CHEST]), p._gp[B.UPPER_CHEST])
				for side in 2:
					var out := -1.0 if side == 0 else 1.0
					var turn := chest.basis * turned(Vector3(-out * 0.45, 1.0, 0.0), Vector3(-out * 0.3, 0.0, 1.0))
					# Past the front on the way up, not out to the sides.
					var at := Vector3(out * 0.05, 0.68, 0.0) * _much() + Vector3(out * 0.06, -0.1, -0.3) * sin(on * PI)
					p.bend_arm(side, chest * at, turn.get_rotation_quaternion(), chest.basis * Vector3(out, 0.1, -0.35), on)


## Holds it up where it belongs, or before the belly on the way there and while they wait.
func _lift() -> void:
	var up := p._act == "work" and p._walk == null and p._at != FAR_AWAY
	_raised = (1.0 if up else 0.0) if p._snaps else move_toward(_raised, 1.0 if up else 0.0, minf(get_process_delta_time(), 0.05) / 1.3)
	var front := _front()
	var at := front * (Vector3(0.0, -0.03, -0.35) * _much())
	if p._at != FAR_AWAY and _raised > 0.0:
		at = at.lerp(p.into(p._at), _ease(_raised))
	at.y += sin(_time * 0.8) * 0.004
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_fists[side] = "hold"
		var turn := front.basis * turned(Vector3(out * 0.2, 0.45, -0.9), Vector3(-out * 0.8, 0.35, 0.3))
		p.bend_arm(side, at + front.basis * Vector3(out * 0.17, -0.05, 0.09), turn.get_rotation_quaternion(), front.basis * Vector3(out * 0.8, -0.5, -0.4).lerp(Vector3(out * 0.8, -1.0, 0.3), 1.0 - _raised))
	if carried:
		carried.transform = Transform3D(front.basis.scaled(Vector3.ONE / p.size), at)


## Hands behind the back, one in the other.
func _behind() -> void:
	var hips := Transform3D(Basis(p._gq[B.HIPS]), p._gp[B.HIPS])
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_fists[side] = "hold"
		var turn := hips.basis * turned(Vector3(-out, -0.3, 0.1), Vector3(0.0, 1.0, 0.25))
		p.bend_arm(side, hips * (Vector3(out * 0.075, 0.07 + 0.03 * side, 0.175 + 0.02 * side) * _much()), turn.get_rotation_quaternion(), hips.basis * Vector3(out, -0.1, 0.7))


## Lying back with the hands behind the head.
func _under_head(sides := 2) -> void:
	var head := p.head_at().orthonormalized()
	for side in sides:
		var out := -1.0 if side == 0 else 1.0
		_fists[side] = "flat"
		var turn := head.basis * turned(Vector3(-out, 0.3, 0.1), Vector3(0.0, -1.0, 0.0))
		p.bend_arm(side, head * (Vector3(out * 0.14, -0.05, 0.13) * p.bones.head), turn.get_rotation_quaternion(), head.basis * Vector3(out, 0.3, 0.05))


## Something they have with them. What can be read or eaten gets a look or a bite now and then.
func _hold(delta: float) -> void:
	var now := _now(delta)
	var on := _up(now, LONG.hold, 1.1)
	var hand: Transform3D
	_fists[1] = "mug"
	match prop:
		"light":
			_fists[1] = "grip"
			hand = _arm(1, Vector3(0.17, 0.1 + 0.05 * on, -0.34), Vector3(-0.85, -0.1, -0.5), Vector3(0.0, 0.25, -1.0), Vector3(0.7, -1.0, 0.1))
			_in(1, hand, Basis(Vector3.RIGHT, 0.12 + 0.12 * sin(p._time * 0.4)))
			_looks = FAR_AWAY
			return
		"phone", "card", "watch":
			_fists[1] = "hold"
			hand = _arm(1, Vector3(0.14, 0.03, -0.28).lerp(Vector3(0.07, 0.18, -0.31), on if prop != "phone" else 1.0), Vector3(-0.55, 0.45, -0.7), Vector3(-0.35, 0.8, 0.4), Vector3(0.6, -1.0, 0.2))
			_in(1, hand, Basis(Vector3.RIGHT, -0.5), Vector3(0.0, 0.045, 0.0))
			if prop == "phone":
				# Always the other way round: they look up from it now and then.
				_looks = FAR_AWAY if now >= 0.0 else hand.origin
			else:
				_looks = hand.origin
			return
	hand = _arm(1, Vector3(0.15, 0.04, -0.29), Vector3(-0.62, -0.05, -0.78), up_a_bit(), Vector3(0.55, -1.0, 0.3))
	_in(1, hand)
	_looks = hand.origin


static func up_a_bit() -> Vector3:
	return Vector3(0.0, 1.0, 0.1)


func _sip(delta: float) -> void:
	if not RIMS.has(prop):
		super(delta)
		return
	_drink(delta, prop, 0.0)


## A sip or a bite of something else than a mug, with what goes round in the glass before that.
func _drink(delta: float, what: String, round_: float) -> void:
	_next -= delta
	if _next <= 0.0 and _busy < 0.0 and p._walk == null and p._since > 1.5:
		_busy = 0.0
	if _busy >= 0.0:
		_busy += delta
		if _busy > 5.6:
			_busy = -1.0
			_next = randf_range(14.0, 32.0)
	var t := maxf(_busy, 0.0)
	var on := _during(t, 0.0, 1.35) * (1.0 - _during(t, 3.7, 5.4))
	var drinks := _during(t, 1.05, 1.7) * (1.0 - _during(t, 2.9, 3.6))
	_fists[1] = "mug"
	nod = drinks * (0.1 if what != "sandwich" else 0.0)
	var front := _front()
	var low := front * (Vector3(0.16, 0.05, -0.3) * _much())
	if p._act == "sit":
		low = p._gp[B.THIGH_R].lerp(p._gp[B.SHIN_R], 0.6) + Vector3(-0.02, 0.15, 0.02)
	elif p._act == "lounge":
		_under_head(1)
		low = front * (Vector3(0.27, 0.24, -0.12) * _much())
	var head := p.mouth()
	var level := Basis(Vector3.UP, atan2(head.basis.z.x, head.basis.z.z))
	var tilt := Basis(Vector3.RIGHT, 0.1 * on + float(RIMS[what][1]) * drinks + (head.basis.get_euler().x if p._act == "lounge" else 0.0) * on)
	var high := head.origin + level * Vector3(0.0, -0.004, -0.012) - level * tilt * (RIMS[what][0] as Vector3)
	var low_turn := turned(Vector3(-0.62, -0.05, -0.78), Vector3(0.0, 1.0, 0.1))
	var high_turn := level * tilt * turned(Vector3(-0.74, 0.42, -0.52), Vector3(0.35, 0.9, 0.1))
	var at := low.lerp(high, on) + Vector3(0.03, 0.0, -0.05) * sin(on * PI)
	var a := p._time * 3.0
	at += Vector3(cos(a), 0.0, sin(a)) * 0.009 * round_ * (1.0 - on)
	var turn := Basis(low_turn.get_rotation_quaternion().slerp(high_turn.get_rotation_quaternion(), on))
	_grab(1, at, turn, Vector3(0.6, -1.0, 0.3).lerp(Vector3(0.8, -0.9, 0.1), on))
	_tool_in = _keep(1, at - turn * palm(1, p.bones.hand), turn, Transform3D(Basis(Vector3(cos(a), 0.0, sin(a)), 0.12 * round_ * (1.0 - on)) * Basis.IDENTITY.slerp(level * tilt, on), at))


## Wine goes round in the glass now and then, and once in a while there is a sip.
func _swirl(delta: float) -> void:
	_drink(delta, "wine", _up(_now(delta), LONG.swirl, 1.3))


## The broom stays on the floor, and goes through both fists.
func _sweep(delta: float) -> void:
	var now := _now(delta)
	var rests := _up(now, LONG.sweep, 0.9)
	var go := sin(p._time * 1.35) * (1.0 - rests)
	var front := _front()
	var floor_at := front.basis * Vector3(0.08 + go * 0.27, 0.0, -0.6 - 0.05 * absf(go)) + Vector3(front.origin.x, 0.03, front.origin.z)
	var top := front * (Vector3(0.1 + go * 0.03, 0.19, -0.29) * _much())
	var along := (top - floor_at).normalized()
	_fists = ["grip", "grip"]
	_grab(1, top, turned(Vector3(-0.75, -0.1, -0.6), along), Vector3(0.9, -0.6, 0.4))
	_grab(0, top - along * 0.34, turned(Vector3(0.75, -0.1, -0.6), along), Vector3(-0.8, -1.0, 0.3))
	var across := Vector3.RIGHT.slide(along).normalized()
	_tool_in = _keep(1, top - turned(Vector3(-0.75, -0.1, -0.6), along) * palm(1, p.bones.hand), turned(Vector3(-0.75, -0.1, -0.6), along), Transform3D(Basis(across, along, across.cross(along)), floor_at))
	_looks = FAR_AWAY if rests > 0.5 else floor_at


## A glass, and the bottle goes back where it was. Then there is no hurry.
func _pour(delta: float) -> void:
	var now := maxf(_now(delta), 0.0)
	var there := BOTTLE / p.size
	var front := _front()
	var glass := front * (Vector3(-0.05, 0.03, -0.33) * _much())
	_fists[0] = "mug"
	_next -= delta
	if _next <= 0.0 and _busy < 0.0 and _goes < 0.0:
		_busy = 0.0
	if _busy >= 0.0:
		_busy += delta
		if _busy > 5.6:
			_busy = -1.0
			_next = randf_range(14.0, 28.0)
	var t := maxf(_busy, 0.0)
	var on := _during(t, 0.0, 1.35) * (1.0 - _during(t, 3.7, 5.4))
	var drinks := _during(t, 1.05, 1.7) * (1.0 - _during(t, 2.9, 3.6))
	nod = drinks * 0.1
	var head := p.mouth()
	var tilt := Basis(Vector3.RIGHT, 0.1 * on + float(RIMS.glass[1]) * drinks)
	var high := head.origin + Vector3(0.0, -0.004, -0.012) - tilt * (RIMS.glass[0] as Vector3)
	var at := glass.lerp(high, on) + Vector3(-0.03, 0.0, -0.05) * sin(on * PI)
	var turn := turned(Vector3(0.7, 0.1 + 0.3 * on, -0.65), Vector3(-0.2 * on, 1.0, 0.1))
	_grab(0, at, turn, Vector3(-0.7, -1.0, 0.2))
	_tool_in = _keep(0, at - turn * palm(0, p.bones.hand), turn, Transform3D(tilt, at))
	# The bottle: there, over the glass, and back.
	var out := _during(now, 0.0, 1.5) * (1.0 - _during(now, 9.5, 11.0))
	var over := _during(now, 1.5, 3.4) * (1.0 - _during(now, 7.4, 9.4))
	var tips := _during(now, 3.3, 4.3) * (1.0 - _during(now, 6.4, 7.3))
	var tip := Basis(Vector3.BACK, 1.95 * tips)
	var bottle := there.lerp(glass + Vector3(0.005, 0.085, 0.0) - tip * Vector3(0.0, 0.3, 0.0), over)
	bottle.y += 0.12 * (over * (1.0 - over)) * 4.0
	_second.transform = Transform3D(tip, bottle)
	_looks = glass if over > 0.1 else there + Vector3.UP * 0.2
	if out > 0.0:
		_fists[1] = "grip" if out > 0.6 else "hold"
		_grab(1, bottle + tip * Vector3(0.0, 0.12, 0.0), turned(Vector3(-0.35, 0.0, -0.95), tip * Vector3.UP), Vector3(0.9, -0.6, 0.4), out)


## Something to smoke: up to the lips, a while there, down, and then it comes out again.
func _puff(delta: float) -> void:
	var now := _now(delta)
	var on := _up(now, LONG[does], 1.25)
	_fists[1] = "tap" if does == "smoke" else "pen"
	var head := p.mouth()
	var high := head.basis * turned(Vector3(-0.5, 0.8, 0.0), Vector3(0.8, 0.5, 0.0))
	var front := _front()
	var low: Basis
	var at: Vector3
	if does == "pipe":
		low = front.basis * turned(Vector3(-0.5, 0.35, -0.8), Vector3(0.5, 0.8, 0.0))
		at = front * (Vector3(0.17, 0.05, -0.28) * _much())
	else:
		low = front.basis * turned(Vector3(-0.93, 0.1, -0.35), Vector3(-0.22, 0.53, 0.75))
		at = front * (Vector3(0.18, 0.05, -0.27) * _much())
	if p._act == "sit" and does != "pipe":
		at = p._gp[B.THIGH_R].lerp(p._gp[B.SHIN_R], 0.55) + Vector3(0.0, 0.14, 0.0)
	var turn := Basis(low.get_rotation_quaternion().slerp(high.get_rotation_quaternion(), on))
	at = at.lerp(head.origin + head.basis * Vector3(0.0, -0.004, -0.014) - high * PilotProps.LIPS, on) + Vector3(0.03, 0.0, -0.05) * sin(on * PI)
	_grab(1, at, turn, Vector3(0.7, -1.0, 0.1))
	_tool_in = _keep(1, at - turn * palm(1, p.bones.hand), turn, Transform3D(turn, at))


# --- What is shown ---

func show_things(delta: float) -> void:
	super(delta)
	if _smoke == null:
		return
	var held := _lips if _lips.visible else _tool
	var burns := _lips.visible or does in ["smoke", "pipe"]
	_smoke.emitting = burns and p._since > 1.0
	# Up from the end that burns, and out of the mouth after a while.
	var out := not _lips.visible and _goes < 0.0 and _rested > 0.0 and _wait > _rested - 1.6
	_smoke.position = p.mouth() * Vector3(0.0, 0.0, -0.03) if out else held.transform * (PilotProps.LIPS + Vector3(0.1, 0.0, 0.0))
