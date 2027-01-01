class_name GaragePerson
extends PilotPerson
## One of the racers or somebody of a crew in the campaign's race hall. They stand, sit and work as
## a PilotPerson does, out of recorded moves, and there are more ways to do so here: with their hands
## in their pockets or their arms folded, on the floor, on their back, against a wall, on one knee.
## What their hands do meanwhile is up to GarageHands. Nobody is in a hurry, and one thing is enough
## for a whole visit.

## The move of each act, how fast it goes, and whether the legs are as recorded rather than on the
## floor with both feet. Anything that isn't in here is done standing up.
const POSES := {
	"sit": ["sit", 0.8, false],
	"ground": ["ground", 0.3, true],
	"cross": ["cross", 0.4, true],
	"nap": ["lie", 0.35, true],
	"crouch": ["crouch", 0.6, false],
	"kneel": ["kneel", 0.55, false],
	"lounge": ["sit", 0.5, true],
	"lean": ["folded", 1.0, false],
	"guard": ["stand_wide", 1.0, false],
	"folded": ["folded", 1.0, false],
}
## How else people stand who have nothing in their hands, and how fast those moves go.
const MANNERS := {"stand": 1.0, "stand_wide": 1.0, "pockets": 1.0, "folded": 1.0, "stout": 1.0, "hip": 0.35}
## How long somebody stands the same way (s).
const STANDS := Vector2(45.0, 110.0)
## Arms that go along with what somebody says, by what the rest of them does, and how long they
## talk and listen by turns (s).
const TALKS := {"sit": "sit_talk"}
const SAYS := Vector2(5.0, 12.0)
const LISTENS := Vector2(6.0, 16.0)

## How they like to stand, one of MANNERS.
var manner := "stand"
## Whether they talk just now, and how much of that is in their arms yet.
var says := false
var _said := 0.0
var _says_left := 4.0
## Whether somebody else decides when they talk, see GarageRacers.
var led := false
## Which way they still have to turn a little, or INF.
var _eases := INF
## Whether their head is the one for under a welding mask.
var _wears := false


static func of(who: Dictionary) -> GaragePerson:
	var made := GaragePerson.new()
	made.wear(who)
	made._salt = randf() * TAU
	made._time = randf() * 20.0
	made.manner = _manner_of(who)
	made._stance = made.manner
	made._stance_left = randf_range(STANDS.x, STANDS.y)
	if who.has("racer"):
		var walk := str(RacerLooks.WALKS.get(str(who.racer), "easy"))
		made.gait = walk if walk in PilotMoves.GAITS else ""
	return made


## By how they walk, or whatever for a crew.
static func _manner_of(who: Dictionary) -> String:
	if who.has("crew"):
		return ["stand", "pockets", "hip", "folded", "stand_wide"][posmod(int(who.get("seed", 0)) * 7, 5)]
	match str(RacerLooks.WALKS.get(str(who.get("racer", "")), "")):
		"heavy": return "stout"
		"runway", "feminine": return "hip"
		"upright": return "stand_wide"
		"swagger": return "pockets"
	return "stand"


func _hands() -> PilotHands:
	return GarageHands.new(self)


func _more() -> GarageHands:
	return hands as GarageHands


# --- What they do ---

## Goes about something at a spot: what it is, where, which way the ship faces there, and what they
## do with their hands besides. "wrench", "wipe", "touch", "weld" and "lift" are work at a ship.
func begin(what: String, at := FAR_AWAY, out := Vector3.ZERO, does := "", prop := "") -> void:
	surface = out
	match what:
		"wrench", "wipe", "touch", "weld", "lift":
			does = what
			what = "work"
		"kneel":
			does = "wrench"
			if out == Vector3.ZERO:
				surface = Vector3.UP
		"tablet", "stretch", "wave":
			does = what
			what = "stand"
		"think": what = "folded"
		"easy": what = "stand"
		"rest": what = "sit"
	if does == "weld" and _snaps and look.has("crew"):
		# They have been at it for a while.
		hands.masked = true
	act(what, at)
	use(does, prop)


## Turns to that side (rad) where they stand, and calls `then` once they have.
func turn_to(yaw: float, then := Callable()) -> void:
	if absf(angle_difference(rotation.y, yaw)) > PilotWalk.TURNS_THERE:
		go([position] as Array[Vector3], yaw, 1.0, then)
		return
	if is_going():
		stops()
	_eases = yaw
	if then.is_valid():
		then.call()


## Whoever has a cap on takes it off for the welding mask.
func _show_head() -> void:
	super()
	if look.has("crew") and _wears != hands.masked:
		_wears = hands.masked
		_face.mesh = _outfit(look, _wears)[1]
	_band.visible = _band.visible and not look.has("crew")


func wear(who: Dictionary) -> void:
	_wears = false
	super(who)


func go(route: Array[Vector3], face := INF, hurry := 1.0, then := Callable()) -> void:
	_eases = INF
	super(route, face, hurry, then)


## Two people talk: one says something, and after a moment the other one does. Now and then nobody
## does. `talk` is {who, left, next}, with "who" nowhere else meanwhile.
static func take_turns(talk: Dictionary, delta: float) -> void:
	talk.left -= delta
	if talk.left > 0.0:
		return
	var speaks: GaragePerson = null
	for who: GaragePerson in talk.who:
		if who.says:
			speaks = who
	if speaks:
		speaks.says = false
		talk.left = randf_range(0.6, 2.0) if randf() < 0.7 else randf_range(5.0, 12.0)
		talk.next = 1 - talk.who.find(speaks)
	else:
		(talk.who[talk.next] as GaragePerson).says = true
		talk.left = randf_range(4.0, 11.0)


## Is there from the start, as if they had been for a while.
func be_busy(what: String, at: Vector3, yaw: float) -> void:
	act(what, at)
	be_at(position, yaw)


## Has one of PilotProps in their hands, and does that with it. "wrench" is the tool.
func use(what: String, prop := "") -> void:
	_more().prop = prop
	hold(what, null if prop == "" else PilotGear.wrench() if prop == "wrench" else PilotProps.mesh(prop))


func legs_as_recorded() -> bool:
	return _walk == null and POSES.has(_act) and POSES[_act][2]


func act(what: String, at := FAR_AWAY) -> void:
	super(what, at)
	if legs_as_recorded():
		_snaps = true


# --- Every frame ---

func _process(delta: float) -> void:
	if _eases != INF and _walk == null:
		rotation.y = rotate_toward(rotation.y, _eases, 0.9 * minf(delta, 0.05))
		if is_zero_approx(angle_difference(rotation.y, _eases)):
			_eases = INF
	_says_left -= delta
	if _says_left <= 0.0 and not led:
		says = not says
		_says_left = randf_range(SAYS.x, SAYS.y) if says else randf_range(LISTENS.x, LISTENS.y)
	super(delta)


func _stand(delta: float) -> String:
	if POSES.has(_act):
		return POSES[_act][0]
	_stance_left -= delta
	var free := hands.does in ["", "talk", "point"]
	if _stance_left <= 0.0:
		_stance_left = randf_range(STANDS.x, STANDS.y)
		_stance = ("stand" if manner != "stand" else "stand_wide") if _stance == manner else manner
		_ask(1.3, 1.5)
	if not free and not _stance in ["stand", "stand_wide"]:
		return "stand"
	return _stance


func _sample(move: Animation, at: float, mirrored: bool) -> void:
	if _walk == null and not _floats:
		var rate: float = POSES[_act][1] if POSES.has(_act) else MANNERS.get(_stance, 1.0)
		at = fposmod(_time * rate, move.length)
	super(move, at, mirrored)
	if _walk:
		return
	match _act:
		"lounge":
			# In a padded chair, far back, with the legs up on it and crossed.
			_hips = Vector3(0.0, 0.37 / size + 0.09 * bones.hip / 0.92, 0.1)
			_new[B.HIPS] = Quaternion(Vector3.RIGHT, 0.62)
			_new[B.SPINE] = Quaternion(Vector3.RIGHT, 0.08)
			_new[B.CHEST] = Quaternion(Vector3.RIGHT, 0.03)
			_new[B.THIGH_L] = Quaternion.from_euler(Vector3(0.98, 0.0, 0.05))
			_new[B.SHIN_L] = Quaternion(Vector3.RIGHT, -0.12)
			_new[B.THIGH_R] = Quaternion.from_euler(Vector3(1.1, 0.0, -0.12))
			_new[B.SHIN_R] = Quaternion(Vector3.RIGHT, -0.2)
			for side in 2:
				_new[B.FOOT_L + side * PilotRig.LEG] = Quaternion(Vector3.RIGHT, -0.35)
		"nap", "ground", "cross":
			# On the floor, and not in it.
			_hips.y = maxf(_hips.y, {"nap": 0.15, "ground": 0.13, "cross": 0.13}[_act])
		"lean":
			# Their back is at the wall, so the rest of them comes away from it further down.
			_hips += Vector3(0.0, -0.035, 0.035)
	_talk(delta_of())


## The time since the last frame, for what goes on in _sample().
func delta_of() -> float:
	return minf(get_process_delta_time(), 0.05)


## Arms, back and head of somebody who talks, as far as they do.
func _talk(delta: float) -> void:
	var does := hands.does
	var phone := does == "call"
	var on := says and does in ["talk", "point", "call"]
	_said = (1.0 if on else 0.0) if _snaps else move_toward(_said, 1.0 if on else 0.0, delta / 0.9)
	if _said <= 0.0 and not phone:
		return
	var move := PilotMoves.of("phone" if phone else TALKS.get(_act, "talk"))
	var at := fposmod(_time * 0.85, move.length)
	var much := smoothstep(0.0, 1.0, _said)
	for bone in range(B.SPINE, B.THIGH_L):
		var share := much
		if bone < B.SHOULDER_L:
			if phone:
				continue
			share *= 0.6
		elif phone and bone >= B.SHOULDER_R:
			# The one with the phone stays up.
			share = 1.0
		_new[bone] = _new[bone].slerp(move.rotation_track_interpolate(bone, at), share)


func _legs(move: Animation, at: float, mirrored: bool, delta: float) -> void:
	if legs_as_recorded():
		_find(B.THIGH_L, PilotRig.COUNT - 1)
		return
	super(move, fposmod(_time * float(POSES[_act][1]), move.length) if _walk == null and POSES.has(_act) else at, mirrored, delta)


func _look_there(delta: float) -> void:
	if _act == "nap" and _walk == null:
		return
	super(delta)
