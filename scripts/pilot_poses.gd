class_name PilotPoses
## More ways for a PilotFigure to stand, sit and lie about, and what their hands do meanwhile.
## The two go together freely: anybody who sits can read, and anybody who leans can drink. The
## body is an act of PilotFigure, and the hands are what PilotFigure.hold() was told.

const HAND_L := PilotFigure.HAND_L
const POINT_L := PilotFigure.POINT_L
const THUMB_L := PilotFigure.THUMB_L
const ELBOW_L := PilotFigure.ELBOW_L
const FOOT_L := PilotFigure.FOOT_L
const FOOT_TURN_L := PilotFigure.FOOT_TURN_L
const KNEE_L := PilotFigure.KNEE_L
const HIPS := PilotFigure.HIPS
const HIPS_TURN := PilotFigure.HIPS_TURN
const CHEST_TURN := PilotFigure.CHEST_TURN

## Those whose feet are where the pose says, as they don't stand on them.
const LOW: Array[String] = ["lounge", "nap", "floor", "crouch", "rest"]
## How the left and the right hand are held.
const FISTS := {
	"hold": [0, 1], "sip": [0, 1], "swirl": [0, 1], "toss": [0, 2], "read": [2, 2], "write": [2, 1], "call": [0, 1],
	"fiddle": [1, 1], "cards": [1, 1], "talk": [2, 2], "curl": [0, 1], "pad": [1, 1],
	"lap": [1, 1], "radio": [0, 2], "wrist": [0, 0], "point": [0, 2], "sweep": [1, 1],
	"pour": [1, 1], "smoke": [0, 0], "pipe": [0, 0],
}
## Where a bottle stands beside whoever sits on the crates, in the space of the parent.
const BOTTLE := Vector3(0.47, 0.36, 0.02)
## What the eyes are on most of the time.
const WATCHED: Array[String] = ["hold", "read", "write", "fiddle", "cards", "pad", "wrist", "sweep"]


# --- The body ---

static func body(f: PilotFigure, what: String) -> void:
	var g := f._goal
	var her := f._bones.woman
	var s := f._bones.hip / 0.92
	var t := f._time + f._salt * 3.0
	match what:
		"easy":
			f._lean_on(f._weight, 0.9 if her else 0.45)
			if f._weight > 0.0:
				f._hand_on_hip(0)
		"lean":
			# Back against a wall right behind them, and one foot up on it.
			g[HIPS] += Vector3(0.0, -0.05, 0.02)
			g[HIPS_TURN] = Vector3(0.1, 0.0, 0.0)
			g[CHEST_TURN] = Vector3(0.12 + sin(t * 1.55) * 0.008, 0.0, 0.0)
			g[FOOT_L] = Vector3(-0.09, 0.0, -0.24)
			g[FOOT_L + 1] = Vector3(0.1, 0.34 * s, 0.1)
			g[FOOT_TURN_L + 1] = Vector3(-0.7, 0.0, 0.0)
			g[KNEE_L + 1] = Vector3(0.12, 0.2, -1.0)
			f._cross_arms()
		"guard":
			# Straight, with the hands behind the back.
			g[HIPS_TURN] = Vector3.ZERO
			g[CHEST_TURN] = Vector3(0.03 + sin(t * 1.4) * 0.006, 0.0, 0.0)
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				g[FOOT_L + side] = Vector3(out * (0.11 if her else 0.17), 0.0, 0.0)
				g[HAND_L + side] = g[HIPS] + Vector3(out * 0.07, 0.13 * s + 0.03 * side, 0.19)
				g[POINT_L + side] = Vector3(-out, -0.25, 0.1)
				g[THUMB_L + side] = Vector3(0.0, 1.0, 0.2)
				g[ELBOW_L + side] = Vector3(out, -0.1, 0.6)
		"lounge":
			# In a padded chair with the legs up and crossed, hands behind the head.
			var seat := 0.37 / f._size
			g[HIPS] = Vector3(0.0, seat + 0.09 * s, 0.09)
			g[HIPS_TURN] = Vector3(0.62, 0.0, 0.0)
			g[CHEST_TURN] = Vector3(0.74 + sin(t * 1.2) * 0.012, 0.0, 0.0)
			g[FOOT_L] = Vector3(-0.0, seat + 0.015, -0.68 * s)
			g[FOOT_L + 1] = Vector3(-0.1, seat + 0.115 * s, -0.63 * s)
			g[KNEE_L] = Vector3(-0.1, 1.0, -0.2)
			g[KNEE_L + 1] = Vector3(-0.25, 1.0, -0.2)
			for side in 2:
				g[FOOT_TURN_L + side] = Vector3(1.05, 0.12, 0.0)
			_behind_head(f)
		"rest":
			# On a crate, leaning back on both hands, with the legs out long and crossed.
			f._sit()
			g[HIPS] = Vector3(0.0, 0.45 / f._size + 0.1 * s, -0.07)
			g[HIPS_TURN] = Vector3(0.3, 0.0, 0.0)
			g[CHEST_TURN] = Vector3(0.24 + sin(t * 1.3) * 0.012, f._drift(0.3, 4.0) * 0.05, 0.0)
			g[FOOT_L] = Vector3(-0.02, 0.012, -0.76 * s)
			g[FOOT_L + 1] = Vector3(-0.05, 0.11, -0.74 * s)
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				g[FOOT_TURN_L + side] = Vector3(0.85, -out * 0.12, 0.0)
				g[KNEE_L + side] = Vector3(out * 0.1, 1.0, -0.4)
				g[HAND_L + side] = Vector3(out * 0.27, 0.45 / f._size + 0.07, 0.24)
				g[POINT_L + side] = Vector3(out * 0.35, -0.35, 0.85)
				g[THUMB_L + side] = Vector3(-out, 0.0, 0.3)
				g[ELBOW_L + side] = Vector3(out * 0.5, 0.0, 1.0)
		"nap":
			g[HIPS] = Vector3(0.0, 0.145, 0.0)
			g[HIPS_TURN] = Vector3(1.5, 0.0, 0.0)
			g[CHEST_TURN] = Vector3(1.42 + sin(t * 0.9) * 0.02, 0.0, 0.0)
			g[FOOT_L] = Vector3(-0.1, 0.02, -0.82 * s)
			g[FOOT_L + 1] = Vector3(0.12, 0.0, -0.42 * s)
			g[FOOT_TURN_L] = Vector3(1.2, 0.3, 0.0)
			g[FOOT_TURN_L + 1] = Vector3.ZERO
			g[KNEE_L] = Vector3(-0.2, 1.0, 0.0)
			g[KNEE_L + 1] = Vector3(0.15, 1.0, 0.0)
			_behind_head(f)
		"floor":
			g[HIPS] = Vector3(0.0, 0.1, 0.05)
			g[HIPS_TURN] = Vector3(0.05, 0.0, 0.0)
			g[CHEST_TURN] = Vector3(0.0 + sin(t * 0.9) * 0.014, 0.0, 0.0)
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				g[FOOT_L + side] = Vector3(-out * 0.13, 0.03, (-0.3 if side == 0 else -0.2) * s)
				g[FOOT_TURN_L + side] = Vector3(0.0, out * 1.2, 0.0)
				g[KNEE_L + side] = Vector3(out, 0.25, -0.45)
				g[HAND_L + side] = Vector3(out * 0.3, 0.24, -0.24) * s
				g[POINT_L + side] = Vector3(out * 0.15, 0.1, -1.0)
				g[THUMB_L + side] = Vector3(out, 0.3, 0.0)
				g[ELBOW_L + side] = Vector3(out * 0.7, -0.6, 0.5)
		"crouch":
			# On the balls of the feet, arms on the knees.
			g[HIPS] = Vector3(f._drift(0.5, 2.0) * 0.015, 0.3 * s, 0.14)
			g[HIPS_TURN] = Vector3(-0.35, 0.0, 0.0)
			g[CHEST_TURN] = Vector3(-0.62 + sin(t * 1.8) * 0.012, f._drift(0.4, 3.0) * 0.12, 0.0)
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				g[FOOT_L + side] = Vector3(out * 0.17, 0.042 * s, -0.08 - 0.05 * out)
				g[FOOT_TURN_L + side] = Vector3(-0.5, -out * 0.35, 0.0)
				g[KNEE_L + side] = Vector3(out * 0.7, 0.5, -1.0)
				g[HAND_L + side] = Vector3(out * 0.14, 0.4, -0.56) * s
				g[POINT_L + side] = Vector3(-out * 0.35, -0.9, -0.35)
				g[THUMB_L + side] = Vector3(-out * 0.4, 0.0, -1.0)
				g[ELBOW_L + side] = Vector3(out, -0.3, 0.3)
		"touch":
			# One hand on the hull, and no hurry.
			f._lean_on(-1.0, 0.6 if her else 0.35)
			var to := f._work_at(1.2, 0.5)
			var lies := f._surface_turn()
			g[POINT_L + 1] = lies * Vector3(-0.3, 0.85, -0.2)
			g[THUMB_L + 1] = lies * Vector3(-1.0, -0.2, 0.0)
			g[HAND_L + 1] = to + lies * Vector3(0.0, 0.0, 0.015) - PilotFigure._hand_basis(g[POINT_L + 1], g[THUMB_L + 1]) * (Vector3(-0.034, -0.08, 0.0) * f._bones.hand)
			g[ELBOW_L + 1] = Vector3(0.6, -1.0, 0.2) if f.surface == Vector3.ZERO else lies * Vector3(0.6, -0.4, 1.0)
		"stretch": _stretch(f, t, s)


static func _behind_head(f: PilotFigure) -> void:
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		_arm(f, side, Vector3(out * 0.1, 0.52, 0.09), Vector3(-out, 0.25, 0.0), Vector3(0.0, -1.0, 0.0), Vector3(out, 0.35, -0.1))


## Where something hangs from the lips, with both hands free. What burns points ahead, and a pipe
## is upright.
static func lips(f: PilotFigure) -> Transform3D:
	var ahead := Vector3(0.3, -0.12, -1.0).normalized()
	var up := Vector3.UP.slide(ahead).normalized()
	var aside := ahead.cross(up)
	var turn := Basis(ahead, up * -0.85 + aside * 0.53, aside * -0.85 - up * 0.53)
	return f._face.transform * Transform3D(turn, Vector3(0.016, -0.077, -0.114) - turn * PilotProps.LIPS)


static func _mouth(f: PilotFigure) -> Vector3:
	return f._head_spot(f._goal) + Vector3(0.0, -0.075, -0.118) * f._bones.head


## Puts a hand so that the middle of the closed fist is at `to`.
static func _grip(f: PilotFigure, side: int, to: Vector3, point: Vector3, thumb: Vector3) -> void:
	f._goal[POINT_L + side] = point
	f._goal[THUMB_L + side] = thumb
	f._goal[HAND_L + side] = to - PilotFigure._hand_basis(point, thumb) * (PilotFigure.PALM * Vector3(1.0 if side else -1.0, 1.0, 1.0) * f._bones.hand)


## Puts a hand somewhere in the space of the chest, whichever way that leans.
static func _arm(f: PilotFigure, side: int, where: Vector3, point: Vector3, thumb: Vector3, elbow: Vector3) -> void:
	var chest := f._waist_of(f._goal, f._bones)
	f._goal[HAND_L + side] = chest * (where * (0.88 if f._bones.woman else 1.0))
	f._goal[POINT_L + side] = chest.basis * point
	f._goal[THUMB_L + side] = chest.basis * thumb
	f._goal[ELBOW_L + side] = chest.basis * elbow


## Three exercises, one after the other, and then they just stand there for as long as that took.
static func _stretch(f: PilotFigure, t: float, s: float) -> void:
	var g := f._goal
	var part := fposmod(t / 9.0, 6.0)
	var on := smoothstep(0.0, 0.2, fposmod(part, 1.0)) * (1.0 - smoothstep(0.8, 1.0, fposmod(part, 1.0)))
	match int(part):
		0:
			var side := sin(t * 1.1) * on
			g[CHEST_TURN] = Vector3(0.0, 0.0, side * 0.42)
			g[HIPS] += Vector3(side * 0.05, 0.0, 0.0)
			for k in 2:
				var out := -1.0 if k == 0 else 1.0
				_arm(f, k, Vector3(out * 0.2, -0.15, -0.05).lerp(Vector3(out * 0.05, 0.86, 0.0), on), Vector3(-out * 0.3, 1.0 if on > 0.5 else -1.0, 0.0), Vector3(-out * 0.4, 0.0, 1.0 if on > 0.5 else -1.0), Vector3(out, 0.0, 0.3))
		1:
			# Hands down to the toes. The head hangs along with the back, see PilotFigure._look_there().
			g[HIPS] += Vector3(0.0, -0.02 * on, 0.2 * on)
			g[HIPS_TURN] = Vector3(-0.95 * on, 0.0, 0.0)
			g[CHEST_TURN] = Vector3((-2.05 + sin(t * 1.2) * 0.04) * on, 0.0, 0.0)
			for k in 2:
				var out := -1.0 if k == 0 else 1.0
				g[HAND_L + k] = g[HAND_L + k].lerp(Vector3(out * 0.13, 0.2 * s, -0.17), on)
				g[POINT_L + k] = g[POINT_L + k].lerp(Vector3(0.0, -1.0, -0.25), on)
				g[THUMB_L + k] = g[THUMB_L + k].lerp(Vector3(-out, 0.0, -0.3), on)
				g[ELBOW_L + k] = g[ELBOW_L + k].lerp(Vector3(out, 0.3, 0.2), on)
		2:
			# Down on one knee, as in PilotFigure._kneel().
			g[HIPS] = g[HIPS].lerp(Vector3(0.0, 0.5 * s, 0.08), on)
			g[HIPS_TURN] = g[HIPS_TURN].lerp(Vector3.ZERO, on)
			g[CHEST_TURN] = Vector3(0.03, sin(t * 1.2) * 0.45 * on, 0.0)
			g[FOOT_L] = g[FOOT_L].lerp(Vector3(-0.12, 0.0, -0.3 * s), on)
			g[KNEE_L] = g[KNEE_L].lerp(Vector3(-0.12, 0.5, -1.0), on)
			g[FOOT_L + 1] = g[FOOT_L + 1].lerp(Vector3(0.1, (0.115 if f._bones.woman else 0.131) * s, 0.41 * s), on)
			g[FOOT_TURN_L + 1] = g[FOOT_TURN_L + 1].lerp(Vector3(-1.2, 0.0, 0.0), on)
			g[KNEE_L + 1] = g[KNEE_L + 1].lerp(Vector3(0.05, -0.8, -0.6), on)
			for k in 2:
				f._hand_on_hip(k)


# --- The hands ---

## Goes over the arms the body has. What they hold is put in its place too, see PilotFigure.
static func hands(f: PilotFigure, what: String) -> void:
	var t := f._time + f._salt * 3.0
	var g := f._goal
	f._held_by = 1
	f._held_off = Vector3.ZERO
	f._held_turn = Basis.from_euler(Vector3(-0.35, 0.0, 0.0))
	var up := Vector3(0.0, 1.0, 0.0)
	match what:
		"hold":
			_arm(f, 1, Vector3(0.12, 0.2 + f._drift(0.5, 2.0) * 0.012, -0.31), Vector3(-0.6, 0.2, -0.8), up, Vector3(0.6, -1.0, 0.2))
		"sip":
			var u := fposmod(t * 0.11, 1.0)
			var lift := smoothstep(0.74, 0.8, u) * (1.0 - smoothstep(0.92, 0.99, u))
			_arm(f, 1, Vector3(0.15, 0.13, -0.3).lerp(Vector3(0.1, 0.4, -0.21), lift), Vector3(-0.8, 0.0, -0.5), up, Vector3(0.7, -1.0, 0.1))
			f._held_turn = Basis.from_euler(Vector3(0.75 * lift, 0.0, 0.0))
		"swirl":
			# Wine goes round in the glass for a while before there is any drinking.
			var u := fposmod(t * 0.07, 1.0)
			var lift := smoothstep(0.76, 0.81, u) * (1.0 - smoothstep(0.9, 0.96, u))
			var a := t * 4.4
			var much := (1.0 - lift) * smoothstep(-0.4, 0.2, sin(t * 0.5))
			_arm(f, 1, Vector3(0.27 + cos(a) * 0.012 * much, 0.24, -0.3 + sin(a) * 0.012 * much), Vector3(-0.8, 0.0, -0.5), up, Vector3(0.8, -1.0, 0.1))
			var low := g[HAND_L + 1]
			var low_point := g[POINT_L + 1]
			g[THUMB_L + 1] = up
			# To the lips where the head really is, as nobody sits straight in a chair like that.
			var drinks := Basis.from_euler(Vector3(0.85, 0.0, 0.0))
			_grip(f, 1, f._face.transform * Vector3(0.0, -0.08, -0.128) - drinks * Vector3(0.0, 0.125, 0.012), Vector3(-0.9, 0.15, -0.1), Vector3(-0.1, 1.0, 0.1))
			g[ELBOW_L + 1] = g[ELBOW_L + 1].lerp(Vector3(1.0, -0.6, -0.2), lift)
			g[HAND_L + 1] = low.lerp(g[HAND_L + 1], lift)
			g[POINT_L + 1] = low_point.lerp(g[POINT_L + 1], lift)
			f._held_turn = Basis.from_euler(Vector3(0.85 * lift, 0.0, 0.0)) * Basis(Vector3(cos(a), 0.0, sin(a)), 0.16 * much)
		"toss":
			var u := fposmod(t * 0.85, 1.0)
			var fly := clampf(u / 0.68, 0.0, 1.0)
			_arm(f, 1, Vector3(0.17, 0.1 - 0.05 * sin(clampf((u - 0.68) / 0.32, 0.0, 1.0) * PI), -0.32), Vector3(-0.15, 0.15, -1.0), Vector3(1.0, 0.2, 0.0), Vector3(0.6, -1.0, 0.3))
			f._held_off = Vector3(0.0, 0.05 + 1.7 * fly * (1.0 - fly), 0.0)
			f._held_turn = Basis(Vector3.RIGHT, fly * TAU)
		"read":
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				_arm(f, side, Vector3(out * 0.13, 0.13, -0.27), Vector3(-out * 0.45, 0.1, -1.0), Vector3(out, 0.4, 0.0), Vector3(out * 0.6, -1.0, 0.2))
			f._held_by = -1
			var chest := f._waist_of(g, f._bones)
			f._held_off = chest * (Vector3(0.0, 0.18, -0.36) * (0.88 if f._bones.woman else 1.0))
			f._held_turn = chest.basis * Basis.from_euler(Vector3(-0.8, 0.0, 0.0))
		"write":
			f._tablet()
			g[HAND_L + 1] += Vector3(sin(t * 11.0) * 0.008 + 0.05 * (fposmod(t * 0.35, 1.0) - 0.5), sin(t * 14.0) * 0.004, 0.02)
		"call":
			_arm(f, 1, Vector3(0.13, 0.46, 0.0), Vector3(-0.25, 1.0, -0.15), Vector3(-0.3, 0.1, 1.0), Vector3(1.0, -0.8, -0.3))
			f._held_turn = Basis.from_euler(Vector3(0.2, PI * 0.5, 0.0))
			_talk(f, 0, t, 0.8)
		"fiddle":
			_arm(f, 0, Vector3(-0.1, 0.15, -0.28), Vector3(0.6, 0.1, -0.8), up, Vector3(-0.6, -1.0, 0.2))
			_arm(f, 1, Vector3(0.11 + sin(t * 4.3) * 0.012, 0.21 + sin(t * 3.1) * 0.012, -0.29), Vector3(-0.8, -0.3, -0.5), Vector3(-0.2, 0.6, -0.8), Vector3(0.7, -1.0, 0.1))
			f._held_by = 0
		"cards":
			var u := fposmod(t * 0.22, 1.0)
			var draw := smoothstep(0.1, 0.35, u) * (1.0 - smoothstep(0.75, 0.95, u))
			_arm(f, 0, Vector3(-0.09, 0.14, -0.3), Vector3(0.7, 0.2, -0.7), up, Vector3(-0.6, -1.0, 0.2))
			_arm(f, 1, Vector3(0.05, 0.18, -0.31).lerp(Vector3(0.17, 0.34, -0.3), draw), Vector3(-0.6, 0.6, -0.6), Vector3(-0.3, 0.5, 0.8), Vector3(0.7, -1.0, 0.1))
			f._held_by = 0
		"talk":
			_talk(f, 0, t + 1.7, 0.7)
			_talk(f, 1, t, 1.0)
		"lap":
			# A lap in the head, both hands on controls nobody else sees.
			var turn := clampf(f._drift(1.1, 5.0) * 1.6, -1.0, 1.0)
			g[CHEST_TURN] += Vector3(-0.06, -turn * 0.08, -turn * 0.12)
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				_arm(f, side, Vector3(out * 0.13, 0.17 - out * turn * 0.05, -0.33 - out * turn * 0.03), Vector3(-out * 0.3, 0.1, -1.0), up, Vector3(out * 0.6, -1.0, 0.2))
		"radio":
			# A finger on the ear, as it is loud in here.
			_arm(f, 1, Vector3(0.14, 0.45, 0.02), Vector3(-0.35, 1.0, -0.1), Vector3(-0.2, 0.1, 1.0), Vector3(1.0, -0.8, -0.3))
			f._hand_on_hip(0)
		"wrist":
			var u := fposmod(f._time * 0.13 + f._salt, 1.0)
			var lift := smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.26, 0.32, u))
			f._held_by = 0
			if lift > 0.0:
				var low := PackedVector3Array([g[HAND_L], g[POINT_L], g[THUMB_L], g[ELBOW_L]])
				_arm(f, 0, Vector3(-0.02, 0.24, -0.3), Vector3(1.0, 0.1, -0.15), Vector3(0.0, 0.3, 1.0), Vector3(-1.0, -0.5, 0.1))
				for k in 4:
					var part: int = [HAND_L, POINT_L, THUMB_L, ELBOW_L][k]
					g[part] = low[k].lerp(g[part], lift)
		"point":
			_talk(f, 0, t + 1.7, 0.7)
			var on := smoothstep(-0.3, 0.1, sin(t * 0.7))
			var from := f._shoulder(g, 1)
			var way := (f._look_at_ship - from).normalized() if f._look_at_ship != PilotFigure.FAR_AWAY else Vector3(0.5, 0.3, -1.0).normalized()
			_talk(f, 1, t, 0.8)
			g[HAND_L + 1] = g[HAND_L + 1].lerp(from + way * (f._bones.arm + f._bones.forearm) * 0.93, on)
			g[POINT_L + 1] = g[POINT_L + 1].lerp(way, on)
			g[THUMB_L + 1] = g[THUMB_L + 1].lerp(up, on)
		"sweep":
			# The broom stays on the floor, and goes through both fists.
			var go := sin(t * 2.1)
			var floor_at := Vector3(0.1 + go * 0.3, 0.04, -0.62 - 0.06 * absf(go))
			g[HIPS_TURN] += Vector3(-0.05, go * 0.08, 0.0)
			g[CHEST_TURN] += Vector3(-0.2, -go * 0.16, 0.0)
			var top := f._waist_of(g, f._bones) * Vector3(0.1, 0.25, -0.28)
			var along := (top - floor_at).normalized()
			_grip(f, 1, top, Vector3(-0.75, -0.1, -0.6), along)
			_grip(f, 0, top - along * 0.36, Vector3(0.75, -0.1, -0.6), along)
			g[ELBOW_L] = Vector3(-0.8, -1.0, 0.3)
			g[ELBOW_L + 1] = Vector3(0.9, -0.6, 0.4)
			var across := Vector3.RIGHT.slide(along).normalized()
			f._held_by = -1
			f._held_off = floor_at
			f._held_turn = Basis(across, along, across.cross(along))
		"pour":
			# A glass, and the bottle goes back where it was. Then there is no hurry.
			var u := fposmod(t * 0.036, 1.0)
			var there := Transform3D(Basis.IDENTITY, BOTTLE / f._size)
			var glass := f._waist_of(g, f._bones) * Vector3(-0.05, 0.1, -0.32)
			var lift := 0.0
			for from: float in [0.36, 0.58, 0.8]:
				lift = maxf(lift, smoothstep(from, from + 0.035, u) * (1.0 - smoothstep(from + 0.07, from + 0.11, u)))
			_grip(f, 0, glass.lerp(_mouth(f) + Vector3(0.0, -0.05, -0.05), lift), Vector3(0.8, 0.1, -0.6), up)
			g[ELBOW_L] = Vector3(-0.8, -1.0, 0.1)
			f._held_by = 0
			f._held_turn = Basis.from_euler(Vector3(0.8 * lift, 0.0, 0.0))
			var out := smoothstep(0.02, 0.06, u) * (1.0 - smoothstep(0.27, 0.31, u))
			var over := smoothstep(0.08, 0.13, u) * (1.0 - smoothstep(0.2, 0.25, u))
			var tilt := smoothstep(0.12, 0.15, u) * (1.0 - smoothstep(0.19, 0.22, u))
			# Its neck is over the glass while it pours.
			var turn := Basis(Vector3.BACK, 1.95 * tilt)
			var bottle := there.origin.lerp(glass + Vector3(0.005, 0.085, 0.0) - turn * Vector3(0.0, 0.3, 0.0), over)
			bottle.y += 0.12 * (over * (1.0 - over)) * 4.0
			f._second_at = Transform3D(turn, bottle)
			if out > 0.0:
				var low := PackedVector3Array([g[HAND_L + 1], g[POINT_L + 1], g[THUMB_L + 1], g[ELBOW_L + 1]])
				_grip(f, 1, bottle + turn * Vector3(0.0, 0.12, 0.0), Vector3(-0.35, 0.0, -0.95), turn * up)
				g[ELBOW_L + 1] = Vector3(0.9, -0.6, 0.4)
				for k in 4:
					var row: int = [HAND_L, POINT_L, THUMB_L, ELBOW_L][k] + 1
					g[row] = low[k].lerp(g[row], out)
		"smoke", "pipe":
			var u := fposmod(t * 0.095, 1.0)
			var lift := smoothstep(0.5, 0.58, u) * (1.0 - smoothstep(0.74, 0.82, u))
			var raised := PilotFigure._hand_basis(Vector3(-0.5, 0.8, 0.0), Vector3(0.8, 0.5, 0.0))
			_grip(f, 1, _mouth(f) - raised * PilotProps.LIPS, Vector3(-0.5, 0.8, 0.0), Vector3(0.8, 0.5, 0.0))
			var high := PackedVector3Array([g[HAND_L + 1], g[POINT_L + 1], g[THUMB_L + 1]])
			if what == "pipe":
				_arm(f, 1, Vector3(0.2, 0.08, -0.27), Vector3(-0.5, 0.35, -0.8), Vector3(0.5, 0.8, 0.0), Vector3(0.7, -1.0, 0.1))
			else:
				_arm(f, 1, Vector3(0.2, 0.1, -0.27), Vector3(-0.93, 0.1, -0.35), Vector3(-0.22, 0.53, 0.75), Vector3(0.7, -1.0, 0.1))
			for k in 3:
				var row: int = [HAND_L, POINT_L, THUMB_L][k] + 1
				g[row] = g[row].lerp(high[k], lift)
			f._held_turn = PilotFigure._hand_basis(g[POINT_L + 1], g[THUMB_L + 1])
			f._breathes_out = u > 0.82 and u < 0.94
		"curl":
			var lift := 0.5 - 0.5 * cos(t * 2.0)
			_arm(f, 1, Vector3(0.24, -0.12, -0.1).lerp(Vector3(0.2, 0.28, -0.22), lift), Vector3(-0.3, lerpf(-0.9, 0.9, lift), lerpf(-0.4, 0.1, lift)), Vector3(1.0, 0.0, 0.0), Vector3(0.25, -1.0, 0.35))
			f._held_turn = Basis.IDENTITY
			f._hand_on_hip(0)
		"pad":
			# Leans into the corners, as everybody does.
			var turn := f._drift(1.6, 5.0)
			g[CHEST_TURN] += Vector3(-0.1, 0.0, -turn * 0.16)
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				_arm(f, side, Vector3(out * 0.1, 0.15 + out * turn * 0.03, -0.29 + sin(t * 9.0 + side * 2.0) * 0.003), Vector3(-out * 0.5, 0.2, -0.9), Vector3(-out * 0.3, 1.0, 0.2), Vector3(out * 0.7, -1.0, 0.2))
			f._held_by = -1
			var chest := f._waist_of(g, f._bones)
			f._held_off = chest * (Vector3(0.0, 0.18, -0.36) * (0.88 if f._bones.woman else 1.0))
			f._held_turn = chest.basis * Basis.from_euler(Vector3(-0.6, 0.0, -turn * 0.25))


## A hand that goes along with what somebody says. `much` is how big they talk.
static func _talk(f: PilotFigure, side: int, t: float, much: float) -> void:
	var out := -1.0 if side == 0 else 1.0
	var beat := sin(t * 2.7) * 0.6 + sin(t * 4.1) * 0.4
	var on := smoothstep(-0.5, 0.3, sin(t * 0.8))
	_arm(f, side, Vector3(out * 0.24, -0.1, -0.12).lerp(Vector3(out * (0.2 + 0.09 * much), 0.12 + (0.05 + 0.05 * beat) * much, -0.3), on), Vector3(-out * 0.1 + out * 0.3 * beat, 0.3, -1.0), Vector3(out, 0.5, 0.0), Vector3(out * 0.6, -1.0, 0.3))
