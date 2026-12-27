class_name GarageFlagshipSpace
extends Node3D
## What the flagship's window looks out on: the planet of the next race, the stars, and the
## touring ships of the great drivers, who fly along. It is in the space of the flagship's deck.

const DARK := Color(0.010, 0.014, 0.040)
## Towards the sun.
const SUN := Vector3(-0.62, 0.5, 0.6)
## How large the globes are modelled, and how far away and how large this one is drawn.
const MODELLED := 60.0
const AT := Vector3(0, 62, -980)
const SIZE := 4.0
const SHIP := preload("res://shaders/flagship_ship.gdshader")
const AIR := preload("res://shaders/flagship_air.gdshader")
const GROUND := preload("res://shaders/flagship_planet.gdshader")
## The planets, and the color of the air of each.
const PLANETS := {
	"Metra": Color(0.65, 0.45, 1.0),
	"Vitra": Color(0.85, 0.5, 1.0),
	"Ochre": Color(1.0, 0.65, 0.35),
	"Cinder": Color(1.0, 0.35, 0.15),
	"Mire": Color(0.45, 0.95, 0.55),
	"Hoar": Color(0.6, 0.88, 1.0),
	"Pelagia": Color(0.35, 0.75, 1.0),
	"Ossuary": Color(1.0, 0.75, 0.68),
	"Sylva": Color(0.5, 0.85, 1.0),
	"Miasma": Color(0.85, 0.95, 0.3),
	"Tempest": Color(0.5, 0.78, 0.9),
	"Arbor": Color(0.6, 1.0, 0.65),
	"Lode": Color(1.0, 0.7, 0.45),
	"Zephyr": Color(0.6, 0.78, 1.0),
	"Umbra": Color(0.7, 0.74, 0.85),
}
## What a race in open space has below it.
const NEAREST := "Pelagia"
## The touring ships: where, which way (degrees, 90 is straight ahead) and how large. From the
## door each one is seen whole, in a pane of the window of its own.
const CONVOY: Array[Array] = [[Vector3(-79, -2, -330), 62.0, 0.42], [Vector3(86, 8, -340), 116.0, 0.38], [Vector3(34, 86, -470), 108.0, 0.4]]

var _globe: Node3D
var _convoy: Array[Node3D] = []


static func planet_of(world: String) -> String:
	var planet: String = MapList.PLANETS.get(world, "")
	return planet if PLANETS.has(planet) else NEAREST


## The color of the light that falls in from the planet.
func light_of(world: String) -> Color:
	return (PLANETS[planet_of(world)] as Color).lerp(Color.WHITE, 0.35)


func build(world: String, racers: Array) -> void:
	var stars := SkyBodies.new()
	add_child(stars)
	stars.build([], Vector2(-26, 40), 1100)
	_add_planet(planet_of(world))
	_add_convoy(racers)


static func _shapes_in(file: String) -> Dictionary:
	return Scenery.models_in(["flagship_" + file])


func _add_planet(id: String) -> void:
	_globe = globe(id)
	_globe.position = AT
	_globe.scale = Vector3.ONE * SIZE
	add_child(_globe)


## A planet with its air, as large as it is modelled.
static func globe(id: String) -> Node3D:
	var made := Node3D.new()
	var color: Color = PLANETS[id]
	var paint := ShaderMaterial.new()
	paint.shader = GROUND
	paint.set_shader_parameter("sun", SUN)
	paint.set_shader_parameter("sky", DARK)
	paint.set_shader_parameter("haze", Color(color, 0.75))
	var body := PlaceKit.show(made, _shapes_in(id.to_lower())[id.to_lower()], paint, false)
	# With fewer corners its colors would jump.
	body.lod_bias = 100.0
	if id == "Lode":
		return made
	var ball := SphereMesh.new()
	ball.radius = MODELLED * (1.1 if id != "Umbra" else 0.88)
	ball.height = ball.radius * 2.0
	var air := ShaderMaterial.new()
	air.shader = AIR
	air.set_shader_parameter("sun", SUN)
	air.set_shader_parameter("color", color)
	PlaceKit.show(made, ball, air, false)
	return made


func _add_convoy(racers: Array) -> void:
	var shape: Mesh = _shapes_in("liner").liner
	var paint := ShaderMaterial.new()
	paint.shader = SHIP
	for i in mini(CONVOY.size(), racers.size()):
		var made := PlaceKit.show(self, shape, paint, false)
		made.position = CONVOY[i][0]
		made.rotation.y = deg_to_rad(CONVOY[i][1])
		made.scale = Vector3.ONE * float(CONVOY[i][2])
		made.layers = GarageHall.OUTSIDE
		made.set_instance_shader_parameter("tint", GarageHall.team_color(racers[i]))
		_convoy.append(made)


func _process(delta: float) -> void:
	_globe.rotation.y += delta * 0.003
	var time := Time.get_ticks_msec() * 0.001
	for i in _convoy.size():
		_convoy[i].position.y = (CONVOY[i][0] as Vector3).y + sin(time * 0.2 + i * 1.7) * 1.0
