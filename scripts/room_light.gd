class_name RoomLight
extends Node3D
## What a room gives back to everything in it: the garages and the hall of the multiplayer screen,
## not the shed, whose floor is old and dirty. One picture all round, taken when the room is opened, is what the floor and the
## glass of the cockpits mirror. A second one from above says what glows where and what the lamps
## light up, and the walls, the floor and the ships get their colors from it, see
## shaders/bounced.gdshaderinc. Nothing is worked out again while somebody looks at it.

## Dots along each side of the picture from above.
const SIZE := 128
## How strong the colored light is, and what the sun and the lamps are worth for it.
const STRENGTH := 1.3
const FROM_GLOW := 1.3
const FROM_LAMP := 0.012
const FROM_PAINT := 0.05
## Things higher up than this (m) are too far off to color anything down here.
const HIGHEST := 12.0

static var _now: RoomLight
## The one that was drawn ahead last, see WarmUp.
static var _ahead: RoomLight
## The pictures from above, by the room and where in it they are of.
static var _kept := {}
## Those that are being worked out for later, see _look_ahead().
static var _lock := Mutex.new()
static var _tasks: Array[int] = []

## What it looks at, and the part of it that gets light, in this node's space.
var _place: Node3D
var _box: AABB
## How far off what lies next to a face still colors it (m).
var _reach := 4.0
var _mirror := ReflectionProbe.new()
var _picture: Texture2DArray
## What is in the first layer of it before it is softened, and what glows on top of that for as
## long as it does: [where, how wide (m), light], by whatever name it was given.
var _dots: Image
var _glowing := {}
var _is_old := false
## Where a ship is kept free of what glows like that, and how much (0 to 1).
var _free_at := Vector2.ZERO
var _free := 0.0
var _freeing: Tween


## For a room that is all there. box: the part of it that gets colored light, whole: all of it,
## eye: from where the picture all round is taken.
static func open(place: Node3D, id: String, box: AABB, whole: AABB, eye: Vector3, reach: float) -> RoomLight:
	var made := RoomLight.new()
	made._place = place
	made._box = box
	made._reach = reach
	made._mirror.position = whole.get_center()
	made._mirror.origin_offset = eye - whole.get_center()
	made._mirror.size = whole.size
	# The engine has room for a few mirrors in one world and breaks down with more. What is drawn
	# ahead stays there asleep, and needs its own only until the next one comes.
	if place.get_viewport() is WarmUp:
		if is_instance_valid(_ahead) and _ahead._mirror:
			_ahead._mirror.free()
			_ahead._mirror = null
		_ahead = made
	place.add_child(made)
	if place.get_viewport() is WarmUp:
		made._look_ahead(id)
	else:
		made._look_from_above(id)
	Settings.changed.connect(made._follow)
	made._follow("")
	return made


func _init() -> void:
	_mirror.box_projection = true
	_mirror.interior = true
	_mirror.enable_shadows = true
	_mirror.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_mirror.blend_distance = 1.0
	_mirror.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_mirror)


func _exit_tree() -> void:
	if _now != self:
		return
	_now = null
	# A race that is already there has put its own in place of these.
	if BouncedLight.is_free():
		BouncedLight.use(null)
		RenderingServer.global_shader_parameter_set("gloss", Vector4())
		RenderingServer.global_shader_parameter_set("ship_light", Vector4())


func _follow(_id: String) -> void:
	var mirrors: bool = Settings.of("reflections")
	if _mirror:
		_mirror.visible = mirrors
	# The floor mirrors the lamps and the sky themselves, so they leave less of a white spot on it.
	for lamp: Light3D in _place.find_children("*", "Light3D", true, false):
		if not lamp.has_meta("spot"):
			lamp.set_meta("spot", lamp.light_specular)
		lamp.light_specular = float(lamp.get_meta("spot")) * (1.0 if not mirrors else 0.04 if lamp is DirectionalLight3D else 0.25)
	# What is only drawn ahead leaves everything to the room the player is in.
	if get_viewport() is WarmUp:
		return
	_now = self
	_show_free(_free)
	RenderingServer.global_shader_parameter_set("gloss", Vector4(0.0, 1.0, 0.0, 2.0 if mirrors else 0.0))
	if Settings.of("bounce") == "off":
		RenderingServer.global_shader_parameter_set("bounce_area", Vector4())
		return
	var corner := global_position + _box.position
	RenderingServer.global_shader_parameter_set("bounce_map", _picture)
	RenderingServer.global_shader_parameter_set("bounce_area", Vector4(corner.x, corner.z, 1.0 / _wide(), STRENGTH))
	_color()


## The room is another color now, see GarageKit.tint().
static func tinted() -> void:
	if _now:
		_now._color()
		# Any move makes it take its picture again.
		_now._mirror.position.y += 0.001


## Something in here glows now, or doesn't any more with no color. at: in the place's space.
func glow(id: Variant, at: Vector3, wide: float, color := Color.BLACK) -> void:
	var one := [Vector2(at.x - _box.position.x, at.z - _box.position.z), wide, color.srgb_to_linear()]
	if _glowing.get(id, []) == one:
		return
	_glowing[id] = one
	if not _is_old:
		_is_old = true
		_glow_all.call_deferred()


## The ship that stands there, in the place's space, doesn't take on the color of what glows (true),
## so that it looks as it is painted, or does so again.
func keep_off(at: Vector3, kept: bool) -> void:
	var there := to_global(at)
	_free_at = Vector2(there.x, there.z)
	if _freeing:
		_freeing.kill()
	_freeing = create_tween()
	_freeing.tween_method(_show_free, _free, 1.0 if kept else 0.0, 0.5)


func _show_free(much: float) -> void:
	_free = much
	if _now == self:
		RenderingServer.global_shader_parameter_set("ship_light", Vector4(0.0, _free_at.x, _free_at.y, much))


func _glow_all() -> void:
	_is_old = false
	# Only drawn ahead, where nobody sees any of it.
	if _dots == null:
		return
	var picture := _dots.duplicate() as Image
	var dot := _wide() / SIZE
	for one: Array in _glowing.values():
		var at: Vector2 = one[0] / dot
		var wide: float = one[1] / dot
		for y in range(maxi(int(at.y - wide), 0), mini(int(at.y + wide) + 1, SIZE)):
			for x in range(maxi(int(at.x - wide), 0), mini(int(at.x + wide) + 1, SIZE)):
				picture.set_pixel(x, y, picture.get_pixel(x, y) + (one[2] as Color))
	BouncedLight.soften(picture)
	_picture.update_layer(picture, 0)


func _color() -> void:
	var own: Variant = null
	for one in _place.find_children("*", "MeshInstance3D", true, false):
		if _is_ours(one):
			own = one.material_override.get_shader_parameter("tint")
			break
	var color := (own as Color if own is Color else Color(1.0, 0.55, 0.12)).srgb_to_linear()
	RenderingServer.global_shader_parameter_set("bounce_drum", Vector4(-_reach, color.r, color.g, color.b))


func _wide() -> float:
	return maxf(_box.size.x, _box.size.z)


static func _is_ours(one: MeshInstance3D) -> bool:
	var paint := one.material_override as ShaderMaterial
	return paint != null and (paint.shader == GarageKit.SHADER or paint.shader == PlaceKit.SURFACE)


## The first layer is what has a color of its own, the second what is in the room's color, and the
## third the first without what was told to glow().
func _look_from_above(id: String) -> void:
	_lock.lock()
	var known: bool = _kept.has(id)
	_lock.unlock()
	if not known:
		_work_out(id, _faces(), _lamps(), _box)
	_dots = _kept[id][0]
	_show(_kept[id][1])


## The same for a room that is only drawn ahead: on another thread, for when somebody comes in.
func _look_ahead(id: String) -> void:
	for task: int in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			_tasks.erase(task)
	if not _kept.has(id):
		_tasks.append(WorkerThreadPool.add_task(_work_out.bind(id, _faces(), _lamps(), _box)))


## What is in the light there: [mesh, where].
func _faces() -> Array:
	var all := []
	var here := global_transform.affine_inverse()
	for one: MeshInstance3D in _place.find_children("*", "MeshInstance3D", true, false):
		if one.visible and _is_ours(one):
			var to := here * one.global_transform
			if _box.intersects(to * one.mesh.get_aabb()):
				all.append([one.mesh, to])
	return all


## The lamps that are on: [where, how far it reaches, half its angle or 0 all round, light].
func _lamps() -> Array:
	var all := []
	var here := global_transform.affine_inverse()
	for lamp: Light3D in _place.find_children("*", "SpotLight3D", true, false) + _place.find_children("*", "OmniLight3D", true, false):
		if lamp.visible:
			var color := lamp.light_color.srgb_to_linear()
			all.append([here * lamp.global_transform, lamp.spot_range if lamp is SpotLight3D else lamp.omni_range, lamp.spot_angle if lamp is SpotLight3D else 0.0, Vector3(color.r, color.g, color.b) * lamp.light_energy])
	return all


static func _work_out(id: String, faces: Array, lamps: Array, box: AABB) -> void:
	var plain := PackedVector3Array()
	plain.resize(SIZE * SIZE)
	var own := plain.duplicate()
	var dot := maxf(box.size.x, box.size.z) / SIZE
	for one: Array in faces:
		_add_faces(one[0], one[1], plain, own, dot, box)
	for lamp: Array in lamps:
		_add_lamp(lamp, plain, dot, box)
	var second := _image(own)
	BouncedLight.soften(second)
	var both := [_image(plain), second]
	_lock.lock()
	_kept[id] = both
	_lock.unlock()


func _show(second: Image) -> void:
	var first := _dots.duplicate() as Image
	BouncedLight.soften(first)
	var all: Array[Image] = [first, second, first]
	_picture = Texture2DArray.new()
	_picture.create_from_images(all)


static func _image(light: PackedVector3Array) -> Image:
	var made := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBAF)
	for i in light.size():
		var one := light[i] / maxf(light[i][light[i].max_axis_index()], 1.0)
		made.set_pixel(i % SIZE, i / SIZE, Color(one.x, one.y, one.z))
	return made


static func _add_faces(mesh: Mesh, to: Transform3D, plain: PackedVector3Array, own: PackedVector3Array, dot: float, box: AABB) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var looks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in range(0, points.size(), 3):
		var kind := looks[i].x
		var a := points[i]
		var at := to * a - box.position
		if at.y > HIGHEST or at.x < 0.0 or at.z < 0.0:
			continue
		var x := int(at.x / dot)
		var y := int(at.z / dot)
		if x >= SIZE or y >= SIZE:
			continue
		var size := (points[i + 1] - a).cross(points[i + 2] - a).length() * 0.5
		var color := colors[i].srgb_to_linear()
		var sent := Vector3(color.r, color.g, color.b) * size * (looks[i].y * FROM_GLOW if kind < 0.65 else FROM_PAINT) / (dot * dot)
		if kind > 0.25 and kind < 0.9:
			own[y * SIZE + x] += sent
		else:
			plain[y * SIZE + x] += sent


## What a lamp leaves on the floor under it.
static func _add_lamp(lamp: Array, plain: PackedVector3Array, dot: float, box: AABB) -> void:
	var to: Transform3D = lamp[0]
	var reach: float = lamp[1]
	var angle: float = lamp[2]
	var way := -to.basis.z.normalized() if angle > 0.0 else Vector3.DOWN
	if way.y > -0.1 or to.origin.y <= 0.0:
		return
	var far := to.origin.y / -way.y
	if far >= reach:
		return
	var middle := to.origin + way * far - box.position
	var wide := far * tan(deg_to_rad(minf(angle, 70.0))) if angle > 0.0 else reach * 0.6
	var sent: Vector3 = lamp[3] * pow(1.0 - far / reach, 0.8) * FROM_LAMP
	var from := Vector2i(((Vector2(middle.x, middle.z) - Vector2.ONE * wide) / dot).floor())
	var till := Vector2i(((Vector2(middle.x, middle.z) + Vector2.ONE * wide) / dot).ceil())
	for y in range(maxi(from.y, 0), mini(till.y, SIZE)):
		for x in range(maxi(from.x, 0), mini(till.x, SIZE)):
			var off := Vector2((x + 0.5) * dot - middle.x, (y + 0.5) * dot - middle.z).length() / wide
			if off < 1.0:
				plain[y * SIZE + x] += sent * (1.0 - off * off)
