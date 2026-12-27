class_name GarageTransportSpace
extends Node3D
## What the transport's window looks out on: the planet of the next race with its course drawn on
## it, the ships of other teams that fly the same way, and stars. In the space of the garage, the
## window towards -z.

const SHIPS := "res://assets/scenery/garage_liners.glb"
## How far away the planet hangs and how large it is there. The planets are the flagship's.
const AWAY := 1500.0
const SIZE := 5.6
## How high over the middle of a planet its course is drawn, where it isn't as round as the others.
const COURSE := {"Zephyr": 1.15, "Umbra": 0.85, "Lode": 1.03}
## The big ships that fly along: which way they lie from the player, how far away and how large.
const LINERS: Array[Array] = [
	[Vector3(0.150, 0.095, -1.0), 250.0, 0.42], [Vector3(-0.45, 0.10, -1.0), 260.0, 0.46], [Vector3(-0.02, 0.21, -1.0), 480.0, 0.4],
]
## Only the lamp outside shines on what has this layer.
const LAYER := 2

var _course := Node3D.new()
var _high := 1.0
var _shuttles: Array[Dictionary] = []
var _liners: Array[Node3D] = []


## Draws it all as seen from `eye`. `planet` is a name from MapList, `track` the path of the next
## map or "", and `teams` the racers whose ships are out there.
func build(eye: Vector3, way: Vector3, planet: String, track: String, teams: Array) -> void:
	var stars := SkyBodies.new()
	add_child(stars)
	stars.build([], Vector2(-26, 40), 420)
	stars._stars.set_instance_shader_parameter("faint", 0.0)
	_add_planet(eye, way.normalized(), planet if GarageFlagshipSpace.PLANETS.has(planet) else GarageFlagshipSpace.NEAREST, track)
	_add_ships(eye, teams)


static func _models(file: String) -> Dictionary:
	var scene: Node = (load(file) as PackedScene).instantiate()
	var found := {}
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		found[String(node.name)] = node.mesh
	scene.free()
	return found


# --- The planet ---

func _add_planet(eye: Vector3, way: Vector3, id: String, track: String) -> void:
	var globe := GarageFlagshipSpace.globe(id)
	globe.transform = Transform3D(Basis.looking_at(way, Vector3.UP).scaled_local(Vector3.ONE * SIZE), eye + way * AWAY)
	add_child(globe)
	globe.add_child(_course)
	_high = GarageFlagshipSpace.MODELLED * float(COURSE.get(id, 1.045))
	if track:
		GaragePlans.prepare([track], _draw_course)


## The course of the next race on the ground of its planet, as far as somebody would see it.
func _draw_course(path: String) -> void:
	if not is_inside_tree():
		return
	var kit := PlaceKit.new()
	var line := GaragePlans.of(path)
	var spots: Array[Vector3] = []
	for at in line:
		var flat := (at - Vector2(0.5, 0.5)) * 0.62
		spots.append(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, 0.10) * Vector3(sin(flat.x), -sin(flat.y), cos(flat.length())).normalized() * _high)
	for i in spots.size() - 1:
		if spots[i].distance_to(spots[i + 1]) > 0.01:
			kit.bar(spots[i] * 0.985, spots[i + 1] * 0.985, 2.0, Color("16130c"))
			kit.bar(spots[i], spots[i + 1], 0.85, GarageKit.GOLD, PlaceKit.glow(1.5))
	GarageKit.put(kit, _course, false)


# --- Who else is on the way there ---

func _add_ships(eye: Vector3, teams: Array) -> void:
	var models := _models(SHIPS)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/garage_space_ship.gdshader")
	for i in mini(LINERS.size(), teams.size()):
		var id: String = teams[i]
		var color := GarageHall.team_color(id)
		var made := PlaceKit.show(self, models.liner, paint, false)
		made.layers = LAYER
		made.set_instance_shader_parameter("tint", color)
		made.position = eye + (LINERS[i][0] as Vector3) * float(LINERS[i][1])
		made.rotation.y = PI * 0.5
		made.scale = Vector3.ONE * float(LINERS[i][2])
		made.set_meta("home", made.position)
		_liners.append(made)
		var ink := Color(0.07, 0.08, 0.11) if color.get_luminance() > 0.45 else Color.WHITE
		for side: float in [1.0, -1.0]:
			PlaceKit.words(made, Career.name_of(id).to_upper(), Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(8.0, 3.2, side * 8.45)), 3.6, ink)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 7:
		var small := PlaceKit.show(self, models.shuttle, paint, false)
		small.layers = LAYER
		small.set_instance_shader_parameter("tint", Color("c8ced8"))
		small.scale = Vector3.ONE * rng.randf_range(0.9, 1.4)
		var side := -1.0 if i % 2 else 1.0
		var from := eye + Vector3(-side * 190.0, rng.randf_range(-20.0, 46.0), -rng.randf_range(150.0, 330.0))
		_shuttles.append({"node": small, "from": from, "till": from + Vector3(side * 380.0, rng.randf_range(-12.0, 26.0), -120.0), "at": rng.randf(), "speed": rng.randf_range(0.010, 0.018)})
		small.basis = Basis.looking_at((_shuttles[i].till as Vector3) - from, Vector3.UP).scaled_local(small.scale)


func _process(delta: float) -> void:
	for one in _shuttles:
		one.at = fposmod(float(one.at) + float(one.speed) * delta, 1.0)
		(one.node as Node3D).position = (one.from as Vector3).lerp(one.till, one.at)
	var time := Time.get_ticks_msec() * 0.001
	for i in _liners.size():
		_liners[i].position = (_liners[i].get_meta("home") as Vector3) + Vector3(sin(time * 0.11 + i) * 1.5, sin(time * 0.17 + i * 2.0) * 1.2, sin(time * 0.07 + i * 1.3) * 6.0)
