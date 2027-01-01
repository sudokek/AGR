class_name ShipWeight
## What a ship would weigh for real, with its pilot: an estimate for the garage's advanced page,
## from the size of what it is built of. Nothing here changes how a ship drives. What the game
## calls Weight, see ShipTune.weight_of(), goes into it, so that the two mostly agree.
## Everything a ship is made of is in use on real aircraft and engines.

## The nose and the body (kg/m2): 1.5 mm of titanium outside, 20 mm of titanium honeycomb and 2 mm
## of carbon fiber inside, with its frames. The air heats a nose to 170 °C at 2,000 km/h and 255 °C
## at 2,500, which is too much for aluminum.
const HULL := 14.0
## The wings, for each of their faces (kg/m2): carbon fiber on titanium honeycomb, with titanium edges.
const WINGS := 8.0
## An engine by its width twice and its length (kg/m3). Small jets of steel and nickel are at 290 to
## 390. These have ceramic in their hottest parts and titanium aluminide blades behind that.
const ENGINE := 250.0
## The cockpit with its seat and glass, then what is added to everything for hover gear, controls and
## fuel, and the pilot in a suit.
const COCKPIT := 60.0
const EXTRA := 1.25
const PILOT := 90.0
## How much heavier everything but the pilot is built for each point of Weight: on the hull that is
## a quarter of a millimeter more titanium. Armor has more of it, a quick ship less.
const POINT := 1.07

## A ready-made ship is one mesh, so its skin counts all over (kg/m2), and so does what fills it
## (kg/m3). These give ships made of parts about what the numbers above do.
const SKIN := 3.0
const FILLING := 45.0
## Its engines show only by their flames, which are about so much of the engine's width. An engine is
## so many times as long as it is wide, and no longer than that (m).
const FLAME := 0.75
const LONG := 3.0
const LONGEST := 2.2
## A nozzle says little about the engine behind it, so all of them together are never far from this,
## and never below the other (m3).
const ENGINES := 2.0
const LEAST := 1.8

const POUNDS := 2.20462
## From so many pounds up it says tons, of 2,000 pounds.
const IN_TONS := 4000.0
const TON := 2000.0

## What was worked out before: ready-made ships by their id, and each piece of the others by the
## parts that shape it.
static var _made := {}


## A ship as ShipBuild describes it, in kg, to the nearest 10. `capped` as in ShipTune.points_of().
static func of(choice: Dictionary, capped := false) -> int:
	var built := pow(POINT, ShipTune.weight_of(ShipTune.points_of(choice, capped)))
	return roundi((EXTRA * _plain(choice) * built + PILOT) / 10.0) * 10


## A weight as the player's units have it: kg, or pounds and tons. `like` is another weight that says
## which of the two it is, for one that stands next to it.
static func written(kg: int, with_unit := true, like := kg) -> String:
	if Settings.of("units") == "km/h":
		return ShipFacts._thousands(kg) + (" kg" if with_unit else "")
	if _pounds(like) >= IN_TONS:
		return "%.1f" % (_pounds(kg) / TON) + (" tons" if with_unit else "")
	return ShipFacts._thousands(_pounds(kg)) + (" lbs" if with_unit else "")


static func _pounds(kg: int) -> float:
	return roundf(kg * POUNDS / 10.0) * 10.0


## What it weighs before EXTRA, POINT and the pilot.
static func _plain(choice: Dictionary) -> float:
	var id := str(choice.get("ship", ""))
	if Fleet.has(id):
		return ShipBuild._keep(_made, id, func() -> float: return _of_mesh(id))
	# Without parts that this game doesn't know.
	var parts := ShipBuild.clean(choice)
	var shape := "%s %s %s" % [parts.body, parts.mount, parts.engine]
	# Only one big engine at its end changes a body.
	var hull: String = shape if parts.mount == "one_big_one" else str(parts.body)
	var nose: float = ShipBuild._keep(_made, "nose %s %s" % [parts.nose, parts.body], func() -> float: return _surface(ShipFit.nose(parts)))
	var body: float = ShipBuild._keep(_made, "body " + hull, func() -> float: return _surface(ShipFit.body(parts)))
	var wings: float = ShipBuild._keep(_made, "wings %s %s %s" % [parts.wings, parts.extra, shape], func() -> float: return _surface(ShipFit.wings(parts, ShipBuild._tris("wings_" + str(parts.wings))) + ShipFit.extra(parts)))
	var engines := 0.0
	for engine: Array in ShipBuild._engines(parts):
		engines += _engine(engine[4] * 2.0 * Ship.SIZE, engine[3] * Ship.SIZE)
	return HULL * (nose + body) + WINGS * wings + ENGINE * engines + COCKPIT


static func _of_mesh(id: String) -> float:
	var ship: Dictionary = Fleet.all()[id]
	var arrays := ShipBuild._arrays(ship.file)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var skin := 0.0
	var inside := 0.0
	for i in range(0, corners.size(), 3):
		var a := points[corners[i]]
		var b := points[corners[i + 1]]
		var c := points[corners[i + 2]]
		skin += (b - a).cross(c - a).length() * 0.5
		inside += a.dot(b.cross(c)) / 6.0
	var engines := 0.0
	for flame: Array in ship.flames:
		var wide := 2.0 * sqrt(flame[3] * flame[4]) * Ship.SIZE / FLAME
		engines += _engine(wide, minf(wide * LONG, LONGEST))
	engines = maxf(ENGINES * pow(engines / ENGINES, 0.25), LEAST)
	return SKIN * skin * pow(Ship.SIZE, 2.0) + FILLING * absf(inside) * pow(Ship.SIZE, 3.0) + ENGINE * engines + COCKPIT


static func _engine(wide: float, long: float) -> float:
	return wide * wide * long


## The surface of triangles as ShipParts uses them, at the size a ship flies (m2).
static func _surface(tris: Array) -> float:
	var sum := 0.0
	for tri: Array in tris:
		var a: Vector3 = tri[0][0]
		sum += (tri[1][0] - a).cross(tri[2][0] - a).length()
	return sum * 0.5 * pow(Ship.SIZE, 2.0)
