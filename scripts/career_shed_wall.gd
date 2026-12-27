class_name CareerShedWall
extends GarageWall
## The parts that have gathered in the shed, on their wire. They come from all kinds of wrecks, so
## each has the color it had there, the same as once it is on the ship (GarageShip.homemade).

static var _old := {}


func _init() -> void:
	kind = KINDS.wire
	_only_old = true


func show_parts(ship: Dictionary, owned := Callable(), out := []) -> void:
	super(ship, owned, out)
	if ship.get("main", "") != "":
		return
	for one in _parts:
		if not one.stand_in and (one.node as MeshInstance3D).material_override != _dim:
			(one.node as MeshInstance3D).material_override = old_paint(one.slot, one.id)


## The paint a part came with. See GarageShip.OLD_PAINT.
static func old_paint(slot: String, id: String) -> ShaderMaterial:
	var which: int = absi(hash(id + slot)) % GarageShip.OLD_PAINT.size()
	if not _old.has(which):
		_old[which] = ShipPaint.from_tones(GarageShip.OLD_PAINT[which], {})
	return _old[which]
