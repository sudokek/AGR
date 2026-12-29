class_name RoadShine
## How much the road shines, by what it runs through. Every stretch of a map gets its shine from
## these rules by itself, those made in the editor too.

## 0 dull, as it always was. 1 well laid asphalt, which smears the lights around it. 2 a soft
## mirror. 3 polished. Anything between works as well.
const PLACES := {"neon": 2.0, "city": 2.0, "towers": 2.0, "station": 2.0, "icemoon": 2.0, "rigs_ice": 2.0, "crystal": 2.0,
	"glow": 2.0, "moon": 2.0, "pipe": 2.0, "glass pipe": 3.0, "crew deck": 3.0}
const ELSEWHERE := 1.0
## From here on the engine's reflections are needed for it.
const MIRROR := 0.3
## How many stretches the shader has room for.
const MOST := 24
const STEP := 15.0


## Works it out for a road and tells its material.
static func give(road: TrackLayout, scenery: Scenery, surface: ShaderMaterial) -> void:
	var found := PackedVector4Array()
	var s := 0.0
	while s < road.length:
		var place := place_at(road, scenery, s + STEP * 0.5)
		var here: float = PLACES.get(place, ELSEWHERE)
		var roofed := 1.0 if place in ["crew deck", "liner"] else 0.0
		if found.is_empty() or (found[-1].z != here or found[-1].w != roofed) and found.size() < MOST:
			if found:
				found[-1].y = s
			found.append(Vector4(s if found else -1e6, 1e6, here, roofed))
		s += STEP
	road.shines = found
	if Array(found).any(func(one: Vector4) -> bool: return one.z > MIRROR):
		road.lap().mirrors = true
	surface.set_shader_parameter("shine_count", found.size())
	found = found.duplicate()
	found.resize(MOST)
	surface.set_shader_parameter("stretches", found)


## What the road runs through at a spot: a kind of scenery or one of the other places above.
static func place_at(road: TrackLayout, scenery: Scenery, s: float) -> String:
	var piece := road.piece_at(s)
	if road.drum:
		var at := road.frame_at(s).origin
		var high := road.drum_radius() - (Vector3(at.x if not road.on_ring() else 0.0, road.drum_radius() - at.y, at.z if road.on_ring() else 0.0)).length()
		return "ring" if road.on_ring() else "crew deck" if high < -12.0 else "liner"
	if road.in_pipe(s):
		return "glass pipe" if piece.get("glass", false) else "pipe"
	if piece.get("tunnel", false):
		return "big tunnel" if piece.get("big", false) else "tunnel"
	if piece.get("barrier"):
		return "speedway"
	return scenery.kind_at(road._on_parent(s) if road.parent else s) if scenery else ""
