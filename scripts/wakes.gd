class_name Wakes
extends Node3D
## The air behind the ships ahead of the player, as streaks. In another ship's wake there
## is less of it to push through (see Racers.tow_from), and the streaks light up while the
## player gets something from it. The player's own ship and those behind have none, as it
## would only be in the way.

const RINGS := 18
const STREAKS := 20
## Metres between two rings, and how far ahead wakes show.
const APART := 4.6
const REACH := 190.0
## Nobody further than this from the player needs to have their way kept.
const KEEPS := 280.0
const MOST := 6
## How well a wake shows that the player gets nothing from.
const FAINT := 0.12

var racers: Racers
## By ship: {at, side, up, run}, each a list with the newest first, and how far it has come.
var _trails := {}
var _wakes: Array[MeshInstance3D] = []

static var _mesh: ArrayMesh


func _ready() -> void:
	top_level = true
	for i in MOST:
		_wakes.append(make())
		add_child(_wakes[i])


static func make() -> MeshInstance3D:
	if _mesh == null:
		_mesh = _streaks()
	var wake := MeshInstance3D.new()
	wake.mesh = _mesh
	wake.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/wake.gdshader")
	wake.material_override = material
	return wake


static func _streaks() -> ArrayMesh:
	var points := PackedVector3Array()
	var places := PackedVector2Array()
	var kinds := PackedVector2Array()
	var corners := PackedInt32Array()
	for one in STREAKS:
		# From one side over the top to the other, and a little below the middle.
		var kind := Vector2(lerpf(-0.45, PI + 0.45, one / (STREAKS - 1.0)), fmod(one * 0.618, 1.0))
		for ring in RINGS:
			for edge in 2:
				if ring > 0 and edge == 0:
					var next := points.size()
					corners.append_array([next - 2, next - 1, next, next - 1, next + 1, next])
				points.append(Vector3.ZERO)
				places.append(Vector2(edge, ring))
				kinds.append(kind)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_TEX_UV2] = kinds
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Keeps the way every ship came.
func _physics_process(_delta: float) -> void:
	var me := racers.player
	for ship in racers.order:
		var place := ship.transform
		if me and place.origin.distance_squared_to(me.position) > KEEPS * KEEPS:
			# Its way is long known again by the time it gets close.
			_trails.erase(ship)
			continue
		var trail: Dictionary = _trails.get(ship, {})
		if trail and trail.last.distance_to(place.origin) > 40.0:
			# Put somewhere else.
			trail = {}
		if trail.is_empty():
			trail = {"at": PackedVector3Array(), "side": PackedVector3Array(), "up": PackedVector3Array(), "run": PackedFloat32Array(), "far": 0.0, "last": place.origin}
			_trails[ship] = trail
		trail.far += trail.last.distance_to(place.origin)
		trail.last = place.origin
		if trail.run.size() > 0 and trail.far - trail.run[0] < APART:
			continue
		for list: String in ["at", "side", "up", "run"]:
			if trail[list].size() >= RINGS - 1:
				trail[list].resize(RINGS - 2)
		trail.at.insert(0, place.origin)
		trail.side.insert(0, place.basis.x)
		trail.up.insert(0, place.basis.y)
		trail.run.insert(0, trail.far)


func _process(_delta: float) -> void:
	var me := racers.player
	var shown := 0
	if me and me.alive:
		for other in racers.near(me, REACH / me.layout.big):
			if other.gap <= 0.0 or shown >= MOST:
				continue
			var ship: Ship = other.ship
			var trail: Dictionary = _trails.get(ship, {})
			var pace := Racers.wake_of(ship)
			if trail.is_empty() or trail.run.is_empty() or pace <= 0.0:
				continue
			_show(_wakes[shown], ship, trail, pace * (1.0 - smoothstep(REACH * 0.6, REACH, other.gap)), me.helped() if me.towed_by == ship else 0.0)
			shown += 1
	for i in range(shown, MOST):
		_wakes[i].visible = false


func _show(wake: MeshInstance3D, ship: Ship, trail: Dictionary, pace: float, tow: float) -> void:
	var place := ship.transform
	var at := PackedVector3Array([place.origin])
	var side := PackedVector3Array([place.basis.x])
	var up := PackedVector3Array([place.basis.y])
	var run := PackedFloat32Array([trail.far])
	at.append_array(trail.at)
	side.append_array(trail.side)
	up.append_array(trail.up)
	run.append_array(trail.run)
	# Until it has come far enough, the last one stands in for the rest.
	while at.size() < RINGS:
		at.append(at[-1])
		side.append(side[-1])
		up.append(up[-1])
		run.append(run[-1])
	var material: ShaderMaterial = wake.material_override
	material.set_shader_parameter("at", at)
	material.set_shader_parameter("side", side)
	material.set_shader_parameter("up", up)
	material.set_shader_parameter("run", run)
	material.set_shader_parameter("now", trail.far)
	material.set_shader_parameter("strength", pace * lerpf(FAINT, 1.0, tow))
	material.set_shader_parameter("inside", tow)
	wake.visible = true
