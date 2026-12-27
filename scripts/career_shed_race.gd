class_name CareerShedRace
extends RaceView
## The end of a grand final as television shows it: the champion's ship and the ones that chase
## it on the real map, seen by one camera after the other.

## Who is in the picture, how far behind the first they are, and how far from the middle (m).
const FIELD := {Career.CHAMPION: Vector2(0, -3), "zeus_01": Vector2(17, 6), "nike_01": Vector2(41, -9), "orion_01": Vector2(66, 3), "ares_01": Vector2(84, -13)}
const PACE := 250.0
## How far over the road they fly (m).
const HIGH := 1.7
## Seconds from the start of the picture until the first one is over the line, and all of it.
const LINE := 9.4
const LONG := 17.0
## When each camera takes over.
const CAMERAS := {"ahead": 0.0, "beside": 4.2, "line": 6.8, "winner": 11.0}

var _ships := {}


func _init() -> void:
	super()
	_path = Career.track_path(Career.CUPS[-1].tracks[-1])


func _begin() -> void:
	super()
	for id: String in FIELD:
		_ships[id] = _add_ship(ShipBuild.choice_of(id), 2.4)


## Draws the picture as it is `time` seconds after its start.
func draw(time: float) -> void:
	var layout := _map.layout
	var first := _along(time)
	for id: String in _ships:
		var place: Vector2 = FIELD[id]
		# The second one comes close before the line, and drops back again.
		var gap := place.x * (1.0 - 0.45 * smoothstep(2.0, LINE, time)) if id == "zeus_01" else place.x
		var s := first - gap
		var x := place.y + sin(time * 0.8 + place.x) * 1.6
		var at := layout.on_road(fposmod(s, layout.length), x)
		var lean := clampf(-layout.turn_curve(fposmod(s, layout.length)) * 60.0, -0.5, 0.5)
		(_ships[id] as Node3D).transform = at * Transform3D(Basis(Vector3.BACK, lean), Vector3(0, HIGH + sin(time * 2.3 + place.x) * 0.12, 0))
	_see(time, first)
	_show(first)


## How far along the lap the first one is. The line is at 0, and past it they slow down.
func _along(time: float) -> float:
	var after := time - LINE
	return after * PACE if after < 1.0 else PACE * (1.0 + (after - 1.0) * 0.45 + 0.55 * (1.0 - exp(1.0 - after)))


func _point(s: float, x: float, h: float) -> Vector3:
	return _map.layout.point(fposmod(s, _map.layout.length), x, h)


func _see(time: float, first: float) -> void:
	var which := "ahead"
	for id: String in CAMERAS:
		if time >= CAMERAS[id]:
			which = id
	var ship: Transform3D = (_ships[Career.CHAMPION] as Node3D).transform
	var up := ship.basis.y
	match which:
		"ahead":
			var shot := RaceFilm.beside(true, time / float(CAMERAS.beside), 1.0, (FIELD[Career.CHAMPION] as Vector2).y)
			_camera.fov = shot[2]
			_look(ship * (shot[0] as Vector3), ship * (shot[1] as Vector3), up)
		"beside":
			# One that stands beside the road and turns with them.
			var there := (float(CAMERAS.beside) + 1.35 - LINE) * PACE
			var behind := clampf(absf(first - there) / 150.0, 0.0, 1.0)
			_camera.fov = lerpf(62.0, 24.0, behind)
			_look(_point(there, 27.0, 6.5), _point(first - 6.0, -1.0, 1.0), Vector3.UP)
		"line":
			_camera.fov = 46.0
			_look(_point(46.0, -15.0, 8.0), _point(minf(first, 20.0), 0.0, 3.0), Vector3.UP)
		"winner":
			var round := 0.5 + (time - float(CAMERAS.winner)) * 0.22
			_camera.fov = 32.0
			_look(ship * Vector3(sin(round) * 27.0, 8.0, -cos(round) * 27.0), ship * Vector3(0, 0.6, 0.6), up)
