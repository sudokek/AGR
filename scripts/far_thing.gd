class_name FarThing
extends Node3D
## One big thing that a world has on its horizon or in its sky. A kind of weather or a scenery names
## the script of its own as "far", see Weather.KINDS and Scenery.LOOKS, and Weather puts it up. Such
## a script extends this one. Only to look at: nothing of it touches a ship.

## What the track is in, for those that lay something over its road or land.
var scene: Node
## The weather that shows it.
var weather: Weather
## Which way the lightning strikes, by compass, if it strikes in this thing alone ("strikes_at").
var struck := 0.0


## `kind` is the entry that names it. `sun` is the way to where the sun is seen.
func build(_lap: TrackLayout, _kind: Dictionary, _sun: Vector3) -> void:
	pass


## Called when a race begins with it. It stays with its map and may have been in one before, so what
## moves goes back to its start here.
func begin() -> void:
	pass


## Called whenever the air changes. `there`: how much of it is to be seen, 0 to 1. A fog bank on the
## road or other weather hides it. `mist` is the color of the haze over the land.
func show_sky(_there: float, _sky: ProceduralSkyMaterial, _mist: Color) -> void:
	pass


## Lightning strikes: 1 and then down to 0 again. It already goes by the setting for flashes.
func flash(_bright: float) -> void:
	pass


## The way to somewhere by compass and degrees above the horizon, as in Scenery.LOOKS: 0 is north (-z),
## 90 is east (+x).
static func way_to(compass: float, up := 0.0) -> Vector3:
	var turn := deg_to_rad(compass)
	var high := deg_to_rad(up)
	return Vector3(sin(turn) * cos(high), sin(high), -cos(turn) * cos(high))


## Where something on the map stands, which may not be in the scene yet, see Weather.build_for().
static func stands(node: Node3D) -> Transform3D:
	if node.is_inside_tree():
		return node.global_transform
	var at := node.transform
	var over := node.get_parent()
	while over is Node3D:
		at = (over as Node3D).transform * at
		over = over.get_parent()
	return at


## Part of a round wall with the camera in its middle: which way its middle lies, how wide it is
## (degrees), how far away, and from how low to how high it goes (m). UV is in metres, along it and
## up, and the normal points to the camera.
static func bow(compass: float, wide: float, away: float, low: float, high: float, steps := 48) -> ArrayMesh:
	var to := SurfaceTool.new()
	to.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(wide * 0.5)
	for k in steps:
		for c: Vector2 in [Vector2(k, 0), Vector2(k + 1, 0), Vector2(k + 1, 1), Vector2(k, 0), Vector2(k + 1, 1), Vector2(k, 1)]:
			var along := half * (c.x * 2.0 / steps - 1.0)
			var way := way_to(compass + rad_to_deg(along))
			to.set_normal(-way)
			to.set_uv(Vector2(along * away, lerpf(low, high, c.y)))
			to.add_vertex(way * away + Vector3.UP * lerpf(low, high, c.y))
	return to.commit()


## Adds a mesh that its own shader keeps round the camera (VERTEX.xz += CAMERA_POSITION_WORLD.xz in a
## shader with world_vertex_coords, or without, as this node never moves). It never falls out of
## view and throws no shadow. Before everything else that lets light through, unless `order` says so.
func add_far(mesh: Mesh, paint: ShaderMaterial, order := -90) -> MeshInstance3D:
	paint.render_priority = order
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	add_child(node)
	return node
