class_name RaceStart
extends Node3D
## What there is to see at the start of a race, and at no other time: it goes by the countdown,
## is left behind on the grid and is all gone a few seconds after GO!. The engines run up while
## the numbers count down and let off some steam, and at GO! the blast of all of them rolls back
## over the grid. The player's own engines answer to the throttle meanwhile. All of it is drawn by
## the graphics card from one number, the seconds since GO!, so 32 ships cost hardly more than one.

## Seconds before GO! that it begins, and after it that all of it is gone.
const FROM := -3.0
const GONE := 3.2
const DUST_GONE := 2.6
## How much an engine burns by GO! (1 is full throttle), and in the flare right after it.
const RUN_UP := 1.15
const FLARE := 1.75
const FLARE_LASTS := Vector2(0.35, 1.9)
## The same for the player's own: what it idles at by then, and what the throttle adds.
const IDLES := 0.35
const REVS := 1.2
## How far the blast rolls back past the last row (m), and how fast (m/s).
const WAVE_ON := 40.0
const WAVE_SPEED := 75.0

var _ships: Array[Ship] = []
## The player's own, if they are on the grid.
var _own: Ship
var _now := FROM
var _on := false
var _started := false
## Everything of this start that is drawn, and what is on every ship of it.
var _paints: Array[ShaderMaterial] = []
var _swarms: Array[MultiMesh] = []
## Those that stay on the ships after GO!.
var _carried: Array[MultiMesh] = []
var _wave: MeshInstance3D
var _wave_paint: ShaderMaterial
var _wave_ends := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Gets everything ready for these ships, unseen until the countdown.
func again(ships: Array[Ship], own: Ship) -> void:
	_calm()
	for child in get_children():
		child.free()
	_paints.clear()
	_swarms.clear()
	_carried.clear()
	_wave = null
	_ships = ships.duplicate()
	_own = own if own in ships and own.pilot == null else null
	_now = FROM
	_on = false
	_started = false
	visible = false
	if _ships.is_empty():
		return
	var lap := _ships[0].layout.lap()
	var kind := Scenery.kind_on(lap, _ships[0].s)
	var world: Dictionary = Scenery.KINDS[kind]
	# The crowd sits behind glass in more places than have no air: under water and in bad air.
	# Inside the Liner there is air, whatever is outside.
	var airless: bool = world.get("airless", false) and world.get("gravity", 1.0) < 1.0 and not lap.drum
	var gravity: float = 1.0 if lap.drum else world.get("gravity", 1.0)
	var made := Scenery.ground_road(kind)
	var dust := (made.color as Color).lerp(Color.WHITE, 0.8 if made.liquid else 0.35)
	if lap.drum:
		dust = Color("c4bfb4")
	_add_burn(dust, airless, gravity)
	_add_steam(airless, gravity)


## So many seconds are left until GO!.
func count(left: float) -> void:
	if _ships and not _started and left > 0.0 and left <= -FROM:
		_on = true
		_now = maxf(_now, -left)


## The race began so many seconds ago, which is more than none for whoever comes later online.
func go(ago := 0.0) -> void:
	if _on and ago < GONE:
		_started = true
		_now = ago
	else:
		_on = false
		visible = false
		_calm()


func _process(delta: float) -> void:
	if not _on:
		return
	_now = _now + delta if _started else minf(_now + delta, 0.0)
	if _now > GONE:
		_calm()
		_on = false
		visible = false
		return
	visible = true
	if not _started:
		_place_all()
	else:
		_carry()
	for paint in _paints:
		paint.set_shader_parameter("now", _now)
	var power := 0.0
	if _started:
		power = FLARE * (1.0 - smoothstep(FLARE_LASTS.x, FLARE_LASTS.y, _now))
	else:
		power = pow(clampf(inverse_lerp(FROM, -0.1, _now), 0.0, 1.0), 1.6)
	for ship in _ships:
		ship.spool = power * (1.0 if _started else RUN_UP)
	if _own and not Settings.of("auto_throttle"):
		var gas := Input.get_action_strength("accelerate")
		_own.spool = power * gas if _started else IDLES * power + REVS * gas
	_roll()


## Nothing of it stays on the ships.
func _calm() -> void:
	for ship in _ships:
		if is_instance_valid(ship):
			ship.spool = 0.0


## Online the grid may still change, so they are looked up until GO!.
func _place_all() -> void:
	for i in _ships.size():
		var ship := _ships[i]
		var at := ship.layout.on_road(ship.s, ship.x)
		if not ship.alive:
			at = at.scaled_local(Vector3.ONE * 0.0001)
		for swarm in _swarms:
			swarm.set_instance_transform(i, at)


## What goes along lies over the road under each ship, not up at its height.
func _carry() -> void:
	for i in _ships.size():
		var ship := _ships[i]
		var at := ship.get_global_transform_interpolated().translated_local(Vector3.DOWN * (ship.h + ship.lift))
		if not ship.alive or ship.airborne:
			at = at.scaled_local(Vector3.ONE * 0.0001)
		for swarm in _carried:
			swarm.set_instance_transform(i, at)


func _add_burn(dust: Color, airless: bool, gravity: float) -> void:
	_add(_quads(1), "start_heat", {"airless": airless}, -50)
	_add(_quads(110, true), "start_grit", {"mode": 0, "tint": dust, "gravity": 9.8 * gravity, "airless": airless})
	if airless:
		# Without air there is no wall of it to push along, and nothing hangs.
		return
	_add(_quads(16), "start_puffs", {
		"tint": dust, "strength": 0.6, "born": Vector2(-1.6, 0.25), "lives": 1.5, "speed": 15.0, "drag": 2.4,
		"size": Vector2(0.7, 3.4), "to_back": true, "blast": 16.0, "gone": DUST_GONE})
	_add(_quads(48), "start_puffs", {
		"tint": dust, "strength": 0.5, "born": Vector2(-0.05, 1.7), "lives": 0.55, "size": Vector2(0.7, 3.2),
		"to_back": true, "blast": 0.0, "gone": 2.2, "carried": true})
	_wave = MeshInstance3D.new()
	_wave.mesh = _wall()
	_wave_paint = _paint("start_wave", {"tint": dust.lerp(Color.WHITE, 0.4)}, -49)
	_wave.material_override = _wave_paint
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave.visible = false
	add_child(_wave)
	var last := 0.0
	for ship in _ships:
		last = maxf(last, _back_from_front(ship))
	_wave_ends = last + WAVE_ON


## Only a little of it, out of both sides.
func _add_steam(airless: bool, gravity: float) -> void:
	if airless:
		# It shoots straight out and is gone at once, and what freezes flies on and falls.
		_add(_quads(70), "start_puffs", {
			"tint": Color(0.93, 0.97, 1.0), "strength": 0.13, "born": Vector2(-3.0, 0.1), "lives": 0.26, "speed": 17.0, "drag": 0.0,
			"size": Vector2(0.25, 1.9), "to_back": false, "blast": 0.0, "gone": 0.6})
		_add(_quads(60, true), "start_grit", {"mode": 1, "tint": Color(0.9, 0.97, 1.0), "gravity": 9.8 * gravity, "airless": true})
		return
	_add(_quads(20), "start_puffs", {
		"tint": Color(0.93, 0.97, 1.0), "strength": 0.32, "born": Vector2(-3.0, 0.15), "lives": 2.3, "speed": 9.0, "drag": 2.6,
		"size": Vector2(0.4, 3.2), "to_back": false, "blast": 13.0, "gone": GONE})
	_add(_quads(50), "start_puffs", {
		"tint": Color(0.93, 0.97, 1.0), "strength": 0.22, "born": Vector2(-0.1, 1.9), "lives": 0.42, "size": Vector2(0.4, 1.5),
		"to_back": false, "blast": 0.0, "gone": 2.6, "carried": true})


## One of these on every ship. Each has the color of its ship's fire, and a number of its own.
func _add(mesh: ArrayMesh, shader: String, sets: Dictionary, priority := 0) -> void:
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_custom_data = true
	swarm.mesh = mesh
	swarm.instance_count = _ships.size()
	for i in _ships.size():
		var ship := _ships[i]
		var fire := ShipBuild.fire_color(ship.look if ship.look else ShipBuild.load_choice())
		swarm.set_instance_custom_data(i, Color(fire.r, fire.g, fire.b, randf()))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = swarm
	var paint := _paint(shader, sets, priority)
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(shown)
	if sets.get("carried", false):
		_carried.append(swarm)
	else:
		_swarms.append(swarm)
	_paints.append(paint)


static func _paint(shader: String, sets: Dictionary, priority: int) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/%s.gdshader" % shader)
	paint.render_priority = priority
	if shader in ["start_puffs", "start_wave"]:
		# The same clouds as all smoke.
		paint.set_shader_parameter("noise", Smoke._material("trail", "normal").get_shader_parameter("noise"))
	for id: String in sets:
		paint.set_shader_parameter(id, sets[id])
	return paint


func _back_from_front(ship: Ship) -> float:
	var lap := ship.layout.lap()
	var front := lap.grid_place(1).x
	return fposmod(front - ship.s + lap.length * 0.5, lap.length) - lap.length * 0.5


## The wall of pushed air goes from the first row to behind the last.
func _roll() -> void:
	if _wave == null:
		return
	var far := _now * WAVE_SPEED - 6.0
	_wave.visible = _started and far < _wave_ends
	if not _wave.visible:
		return
	var lap := _ships[0].layout.lap()
	_wave.global_transform = lap.on_road(fposmod(lap.grid_place(1).x - far, lap.length), 0.0)
	_wave_paint.set_shader_parameter("age", clampf(far / _wave_ends, 0.0, 1.0))


## So many little squares, or triangles, all in one spot. The shader moves each to where it
## belongs. UV2 has the share of the way through them, and a number of its own for each.
static func _quads(many: int, three := false) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2(0.0, 1.0), Vector2(0.9, -0.6), Vector2(-0.9, -0.6)] if three else [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]
	for i in many:
		for corner: Vector2 in corners:
			made.set_uv(corner * 0.5 + Vector2(0.5, 0.5))
			made.set_uv2(Vector2((i + 0.5) / many, fposmod(i * 0.618034 + 0.17, 1.0)))
			made.set_normal(Vector3.UP)
			made.add_vertex(Vector3(corner.x, corner.y, 0.0))
	return made.commit()


## A low swell right across the road.
static func _wall() -> ArrayMesh:
	const ACROSS := 48
	const ROUND := 8
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ACROSS + 1:
		var side := lerpf(-1.0, 1.0, float(i) / ACROSS)
		for k in ROUND + 1:
			var turn := PI * k / ROUND
			made.set_uv(Vector2(side, float(k) / ROUND))
			made.set_normal(Vector3(0.0, sin(turn), cos(turn)))
			made.add_vertex(Vector3(side * (Track.ROAD_HALF_WIDTH + 2.0), sin(turn), cos(turn)))
	for i in ACROSS:
		for k in ROUND:
			var a := i * (ROUND + 1) + k
			var b := a + ROUND + 1
			for corner: int in [a, b, a + 1, a + 1, b, b + 1]:
				made.add_index(corner)
	return made.commit()
