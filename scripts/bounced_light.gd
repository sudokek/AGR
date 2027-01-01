class_name BouncedLight
## Colored light that comes back off the world: off lava, neon, lit windows, lamps along the road,
## snow and sand in the sun. Each map gets two small pictures of itself from above that say how
## much light goes out from where: what glows by itself, and what the sun and the sky light up. It is worked out once while the map is built, from what stands
## there. The shaders of the scenery, the walls and the ships look up what is around them in it
## (shaders/bounced.gdshaderinc). Nothing of it is worked out again while racing.

## Dots along each side of the picture.
const SIZE := 256
## How far past the land that the road runs over it still reaches, in metres.
const AROUND := 300.0
## How big a dot is inside a drum, in metres.
const DOT := 24.0
## How strong it is, by the kind of scenery a map starts with, "liner" or "ring", and elsewhere.
const STRENGTHS := {"neon": 0.35}
const STRENGTH := 0.65
## Of what a face sends out, how much counts for a wall and how much for something lit by the sky.
const FROM_GLOW := 0.5
const FROM_SUN := 0.3
## The color of all that glows in a moonlit swamp, between teal and violet.
const NIGHT_GLOW := Vector3(0.14, 0.36, 0.72)
## And in the forest of the giant night flower.
const FOREST_GLOW := Vector3(0.15, 0.3, 0.42)

## What one copy of a model sends out, by the model: [light, where its middle is].
static var _models := {}
static var _lock := Mutex.new()
## The map whose picture the shaders have.
static var _now: TrackLayout


## Works the picture out and leaves it with the map. Any thread may do it.
static func make(track: Track) -> void:
	var layout := track.layout.lap()
	var scenery := track.scenery()
	if scenery == null:
		return
	var look := layout.look()
	var area := scenery.bounds.grow(AROUND)
	var wide := maxf(area.size.x, area.size.y)
	var dot := wide / SIZE
	var corner := area.get_center() - Vector2.ONE * wide * 0.5
	var glow := PackedVector3Array()
	glow.resize(SIZE * SIZE)
	var light := glow.duplicate()
	# How much light falls on flat ground, as the game's sun and sky give it.
	var sun: Color = look.clear[3].srgb_to_linear()
	var fill: Color = look.get("fill", look.clear[1].lerp(look.clear[0], 0.5)).srgb_to_linear()
	var falls := _of(sun) * float(look.bright) * maxf(sin(deg_to_rad(-look.low.x)), 0.0) + _of(fill) * 0.5
	# Whatever glows turns teal and violet in that weather, see shaders/moonlit.gdshaderinc.
	var by_moon: bool = Weather.kind_of(Weather.plan_of(layout)[1]).has("moonlit")
	# And blue in this one, see shaders/flower_light.gdshaderinc.
	var by_flower: bool = Weather.kind_of(Weather.plan_of(layout)[1]).has("flower")
	_add_land(light, scenery, corner, dot, falls)
	for node: MultiMeshInstance3D in track.find_children("*", "MultiMeshInstance3D", true, false):
		var spots: Array = node.get_meta("spots", [])
		if spots.is_empty() or node.multimesh == null:
			continue
		var one := _of_model(node.multimesh.mesh, node.material_override)
		var own: Vector3 = one[0] * FROM_GLOW / (dot * dot)
		if by_moon:
			own = NIGHT_GLOW * own.length()
		elif by_flower:
			own = FOREST_GLOW * own.length()
		var back: Vector3 = one[1] * falls * FROM_SUN / (dot * dot)
		for spot: Transform3D in spots:
			var at := spot * (one[2] as Vector3)
			var size := pow(absf(spot.basis.determinant()), 2.0 / 3.0)
			if own != Vector3.ZERO:
				_splash(glow, (Vector2(at.x, at.z) - corner) / dot, own * size)
			_splash(light, (Vector2(at.x, at.z) - corner) / dot, back * size)
	var both: Array[Image] = [_picture(glow), _picture(light)]
	var pictures := Texture2DArray.new()
	pictures.create_from_images(both)
	layout.bounced = [pictures, corner, wide, Vector4(0.0, 0.0, 0.0, 1.0)]


## The same inside a drum, of its floor laid out flat: once round it from left to right, and
## along it from top to bottom. The Liner and the ring world keep what they are built of for it.
static func make_drum(liner: Liner, layout: TrackLayout, along: Vector2) -> void:
	var look := layout.look()
	var size := Vector2i(clampi(nearest_po2(int(liner.round_it / DOT)), 128, 2048), clampi(nearest_po2(int((along.y - along.x) / DOT)), 32, 256))
	var dot := Vector2(liner.round_it / size.x, (along.y - along.x) / size.y)
	var glow := PackedVector3Array()
	glow.resize(size.x * size.y)
	var light := glow.duplicate()
	var sun: Color = look.clear[3].srgb_to_linear()
	var fill: Color = look.get("fill", look.clear[1].lerp(look.clear[0], 0.5)).srgb_to_linear()
	var falls := (_of(sun) * float(look.bright) + _of(fill) * 0.5) * FROM_SUN / (dot.x * dot.y)
	for part: Array in liner.built:
		var verts: PackedVector3Array = part[0]
		var colors: PackedColorArray = part[1]
		var uvs: PackedVector2Array = part[2]
		var indices: PackedInt32Array = part[3]
		var count := (indices.size() if indices else verts.size()) / 3
		# Not every face of a big land has to be looked at.
		var step := maxi(count / 40000, 1)
		for i in range(0, count * 3, step * 3):
			var a := indices[i] if indices else i
			var b := indices[i + 1] if indices else i + 1
			var c := indices[i + 2] if indices else i + 2
			var sent := (verts[b] - verts[a]).cross(verts[c] - verts[a]).length() * 0.5 * step
			var on := liner.flat((verts[a] + verts[b] + verts[c]) / 3.0)
			var dot_at := _dot_at(on, along.x, dot, size)
			if dot_at < 0:
				continue
			var base := _of(colors[a])
			var shines := _shine_of(uvs[a].x)
			if shines > 0.0:
				glow[dot_at] += base * shines * sent * FROM_GLOW / (dot.x * dot.y)
			light[dot_at] += base * falls * sent
	for part: Array in liner.planted:
		var one := _of_model(part[0], null, true)
		var spots: Array = part[1]
		var colors: Array = part[2]
		for i in spots.size():
			var spot: Transform3D = spots[i]
			var dot_at := _dot_at(liner.flat(spot * (one[2] as Vector3)), along.x, dot, size)
			if dot_at < 0:
				continue
			var sent := pow(absf(spot.basis.determinant()), 2.0 / 3.0)
			var own := _of(colors[i])
			glow[dot_at] += (one[0] as Vector3) * own * sent * FROM_GLOW / (dot.x * dot.y)
			light[dot_at] += (one[1] as Vector3) * own * falls * sent
	liner.built.clear()
	liner.planted.clear()
	var both: Array[Image] = [_picture(glow, size), _picture(light, size)]
	var pictures := Texture2DArray.new()
	pictures.create_from_images(both)
	layout.bounced = [pictures, Vector2(0.0, along.x + liner.middle_line()), liner.round_it, Vector4(liner.radius, 1.0 if layout.on_ring() else 0.0, 1.0 / (along.y - along.x), 1.0)]


static func _dot_at(on: Vector3, from: float, dot: Vector2, size: Vector2i) -> int:
	var y := int((on.z - from) / dot.y)
	return posmod(int(on.x / dot.x), size.x) + y * size.x if y >= 0 and y < size.y else -1


## How much a face glows by what it is, as in shaders/liner.gdshader and shaders/ring.gdshader.
static func _shine_of(kind: float) -> float:
	return 1.7 if kind < 0.1 else 0.5 if kind < 0.3 else 0.0 if kind < 0.72 else 0.12 if kind < 0.78 else 0.8 if kind < 0.85 else 0.0


## Softened, as light spreads on its way, and with smaller and smaller copies for what is far.
static func _picture(light: PackedVector3Array, size := Vector2i(SIZE, SIZE)) -> Image:
	var dots := PackedFloat32Array()
	dots.resize(size.x * size.y * 4)
	for i in light.size():
		var one := light[i]
		# Nothing is so bright that it blinds.
		var most := maxf(maxf(one.x, one.y), maxf(one.z, 1.0))
		one /= most
		dots[i * 4] = one.x
		dots[i * 4 + 1] = one.y
		dots[i * 4 + 2] = one.z
		dots[i * 4 + 3] = 1.0
	var picture := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBAF, dots.to_byte_array())
	soften(picture)
	return picture


static func soften(picture: Image) -> void:
	var size := picture.get_size()
	picture.resize(size.x / 2, size.y / 2, Image.INTERPOLATE_BILINEAR)
	picture.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
	picture.generate_mipmaps()
	picture.convert(Image.FORMAT_RGBE9995)


## Gives the shaders the picture of a map that is being shown, or none.
static func use(layout: TrackLayout) -> void:
	_now = layout
	var on: bool = layout != null and not layout.bounced.is_empty() and Settings.of("bounce") != "off"
	if on:
		RenderingServer.global_shader_parameter_set("bounce_map", layout.bounced[0])
		RenderingServer.global_shader_parameter_set("bounce_drum", layout.bounced[3])
		RenderingServer.global_shader_parameter_set("bounce_area", Vector4(layout.bounced[1].x, layout.bounced[1].y, 1.0 / float(layout.bounced[2]), strength(layout)))
	else:
		RenderingServer.global_shader_parameter_set("bounce_area", Vector4())


## Whether no map has its picture there now.
static func is_free() -> bool:
	return _now == null


static func strength(layout: TrackLayout) -> float:
	var place: String = "ring" if layout.on_ring() else "liner" if layout.drum else str(layout.scenery[0]) if layout.scenery else ""
	return STRENGTHS.get(place, STRENGTH)


## How light it is inside a drum, where the camera is now.
static func daylight(layout: TrackLayout, day: float) -> void:
	if layout == _now and not layout.bounced.is_empty():
		var drum: Vector4 = layout.bounced[3]
		RenderingServer.global_shader_parameter_set("bounce_drum", Vector4(drum.x, drum.y, drum.z, day))


## The map isn't shown any more. False if another one has taken its place already.
static func leave(layout: TrackLayout) -> bool:
	if layout != _now:
		return false
	use(null)
	return true


static func _of(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)


static func _splash(light: PackedVector3Array, at: Vector2, sent: Vector3) -> void:
	var from := (at - Vector2(0.5, 0.5)).floor()
	var over := at - Vector2(0.5, 0.5) - from
	for k in 4:
		var x := int(from.x) + (k & 1)
		var y := int(from.y) + (k >> 1)
		if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
			light[y * SIZE + x] += sent * (over.x if k & 1 else 1.0 - over.x) * (over.y if k >> 1 else 1.0 - over.y)


## The land and the sea in daylight, by the middle of each of their faces.
static func _add_land(light: PackedVector3Array, scenery: Scenery, corner: Vector2, dot: float, falls: Vector3) -> void:
	var sum := PackedFloat32Array()
	sum.resize(SIZE * SIZE)
	var seen := scenery.land_seen
	scenery.land_seen = []
	var all := Vector3.ZERO
	if not seen.is_empty():
		var verts: PackedVector3Array = seen[0]
		var colors: PackedColorArray = seen[1]
		for i in range(0, verts.size(), 3):
			var one := _of(colors[i])
			all += one
			var middle := (verts[i] + verts[i + 1] + verts[i + 2]) / 3.0
			var x := int((middle.x - corner.x) / dot)
			var y := int((middle.z - corner.y) / dot)
			if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
				light[y * SIZE + x] += one
				sum[y * SIZE + x] += 1.0
		all /= maxf(verts.size() / 3.0, 1.0)
	elif not scenery.plain_ground.is_empty():
		all = _of((scenery.plain_ground[0] as Color).srgb_to_linear())
	for i in light.size():
		light[i] = (light[i] / sum[i] if sum[i] > 0.0 else all) * falls


## What one copy of a model gives off by itself, what it gives back of the light on it, each as
## color times square metres, and where the middle of that is.
## in_drum: it is painted as everything on the Liner is.
static func _of_model(mesh: Mesh, paint: Material, in_drum := false) -> Array:
	var key := [mesh.get_rid(), paint.get_rid() if paint else RID(), in_drum]
	_lock.lock()
	var known: Array = _models.get(key, [])
	_lock.unlock()
	if not known.is_empty():
		return known
	var glow := Vector3.ZERO
	var plain := Vector3.ZERO
	var middle := Vector3.ZERO
	var weight := 0.0
	for part in mesh.get_surface_count():
		var made := paint if paint else mesh.surface_get_material(part)
		var arrays := mesh.surface_get_arrays(part)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var uvs = arrays[Mesh.ARRAY_TEX_UV]
		var colors = arrays[Mesh.ARRAY_COLOR]
		var count: int = indices.size() if indices else verts.size()
		var painted: bool = made is ShaderMaterial and made.shader == Scenery.SHADER and uvs and colors
		for i in range(0, count - 2, 3):
			var a: int = indices[i] if indices else i
			var b: int = indices[i + 1] if indices else i + 1
			var c: int = indices[i + 2] if indices else i + 2
			var size := (verts[b] - verts[a]).cross(verts[c] - verts[a]).length() * 0.5
			var shines := Vector3.ZERO
			if in_drum:
				var base := _of(colors[a]) if colors else Vector3.ONE
				shines = base * _shine_of(uvs[a].x if uvs else 1.0)
				plain += base * size
			elif painted:
				# The same as in shaders/scenery.gdshader.
				var base := _of(colors[a])
				var does: float = uvs[a].x
				if does < 0.1:
					shines = base * 1.7
				elif does < 0.4:
					shines = base * 0.45
				elif does < 0.6:
					shines = Vector3(0.385, 0.68, 0.955) * 0.1
				plain += base * size
			elif made is StandardMaterial3D:
				if made.emission_enabled:
					shines = _of(made.emission.srgb_to_linear()) * made.emission_energy_multiplier
				plain += _of(made.albedo_color.srgb_to_linear()) * size
			elif made is ShaderMaterial and made.shader == Scenery.BUILDING_SHADER:
				shines = Vector3(0.9, 0.55, 0.35) * 0.06
				plain += Vector3(0.03, 0.03, 0.07) * size
			glow += shines * size
			var counts := (shines.length() + 0.02) * size
			middle += (verts[a] + verts[b] + verts[c]) / 3.0 * counts
			weight += counts
	var found := [glow, plain, middle / maxf(weight, 0.0001)]
	_lock.lock()
	_models[key] = found
	_lock.unlock()
	return found
