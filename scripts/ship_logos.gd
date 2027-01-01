class_name ShipLogos
## The logos on a ship. A ship only says which logo sits where: {logo, at, out, up, size, flip,
## twin, on}, in the ship's own space. `on` is the part it is on, which it never leaves. `logo` is the name of its list of pieces, worked out from the
## list itself, so the same logo has the same name on every computer. `twin` puts it on the other
## side too. The ship's own paint shader draws them, so they follow its shape and moving one costs
## nothing. A picture of a logo is only ever made here, from its list, and is never kept or sent.

const DIR := "user://ship_logos"
## How many a ship can have, and how many the shader draws with their twins.
const MOST := 8
## How far off the surface a logo may be and still lie on it, and how far out a new surface is looked for.
const STILL := 0.04
## How much of its picture a logo fills. The rest keeps its edge clean.
const FILLS := 0.97
const REACH := 1.5
const DRAWN := 16
## How long a logo's side is, at least and at most (in the ship's own size).
const SIZES := Vector2(0.25, 5.0)
## How far from its middle a logo can be, as no ship is bigger.
const FAR := 12.0
const ALONE := 0
## On the other side it is the mirror picture, or the same one again so that it can be read.
const MIRRORED := 1
const READABLE := 2
## How many dots a side of a logo's picture has, and those of other ships in a race.
const DOTS := 1024
const FEWER := 256
## How many pictures are drawn at the same time, and how many are kept.
const PRESSES := 2
const KEPT := 300
## Letters in the name of a logo.
const NAME_LONG := 24

## Lists of pieces as they were packed, by name. Another thread may ask.
static var _packed := {}
static var _lock := Mutex.new()
## By name and dots: the picture, with its smaller ones.
static var _pictures := {}
static var _sheets := {}
## Every paint that has logos on it, as {paint, names, dots, count, owner}.
static var _dressed: Array[Dictionary] = []
static var _wanted: Array[Dictionary] = []
static var _busy := 0
## When each of the player's logo files was read, and its name then, by path.
static var _followed := {}


# --- The lists of pieces ---

static func name_of(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode().left(NAME_LONG)


static func is_name(text: String) -> bool:
	return text.length() == NAME_LONG and text.is_valid_hex_number()


## Takes a logo in and returns its name.
static func keep(logo: Dictionary) -> String:
	return keep_packed(Logos.pack(logo))


## Only to draw its picture, without a file of its own.
static func learn(bytes: PackedByteArray) -> String:
	var name := name_of(bytes)
	_lock.lock()
	_packed[name] = bytes
	_lock.unlock()
	return name


static func keep_packed(bytes: PackedByteArray) -> String:
	var name := learn(bytes)
	var path := DIR.path_join(name + Logos.ENDING)
	if not FileAccess.file_exists(path):
		DirAccess.make_dir_recursive_absolute(DIR)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_buffer(bytes)
	return name


## One that somebody else sent. It is only taken if it is what its name says, and a logo.
static func take(name: String, bytes: PackedByteArray) -> bool:
	if bytes.size() > Logos.LONGEST or name_of(bytes) != name or Logos.unpack(bytes).is_empty():
		return false
	keep_packed(bytes)
	for one in _dressed.duplicate():
		if name in one.names:
			_put_on(one)
	return true


## As it was packed, or nothing if it isn't here.
static func packed(name: String) -> PackedByteArray:
	_lock.lock()
	var found: PackedByteArray = _packed.get(name, PackedByteArray())
	_lock.unlock()
	if found.is_empty() and is_name(name):
		found = FileAccess.get_file_as_bytes(DIR.path_join(name + Logos.ENDING))
		if found.is_empty() or found.size() > Logos.LONGEST or name_of(found) != name:
			return PackedByteArray()
		_lock.lock()
		_packed[name] = found
		_lock.unlock()
	return found


static func has(name: String) -> bool:
	return not packed(name).is_empty()


## The names of all logos on a ship that aren't on this computer.
static func missing(look: Dictionary) -> Array:
	var names := []
	for one: Dictionary in look.get("logos", []):
		if not one.logo in names and not has(one.logo):
			names.append(one.logo)
	return names


## Whether there are letters or numbers in it, which nobody could read in a mirror.
static func has_words(logo: Dictionary) -> bool:
	return logo.pieces.any(func(piece: Dictionary) -> bool: return piece.shape in LogoShapes.GROUPS.Letters or LogoShapes.words().has(piece.shape))


# --- Where they sit ---

## What a ship says about its logos, with nothing in it that makes no sense.
static func clean(from: Variant, mine := false) -> Array:
	var kept := []
	for one: Variant in from if from is Array else []:
		if kept.size() >= MOST or not one is Dictionary or not is_name(str(one.get("logo", ""))):
			continue
		var at := _vector(one.get("at"), FAR)
		var out := _vector(one.get("out"), 1.0)
		var up := _vector(one.get("up"), 1.0)
		if out.length() < 0.1 or out.cross(up).length() < 0.05:
			continue
		var twin := _number(one.get("twin"))
		var made := placed({"logo": str(one.logo), "size": snappedf(clampf(_number(one.get("size"), 1.0), SIZES.x, SIZES.y), 0.001), "flip": one.get("flip") == true, "twin": int(clampf(twin, ALONE, READABLE))}, at, out, up)
		if str(one.get("on", "")) in ShipPaint.PARTS:
			made.on = one.on
		# Which of the player's own logos it is, so that it can change along with that one.
		if mine and one.get("from") is String:
			made.from = one.from
		kept.append(made)
	return kept


static func _number(from: Variant, otherwise := 0.0) -> float:
	return float(from) if (from is float or from is int) and is_finite(from) else otherwise


static func _vector(from: Variant, most: float) -> Vector3:
	if not from is Array or from.size() != 3:
		return Vector3.ZERO
	return Vector3(_number(from[0]), _number(from[1]), _number(from[2])).clampf(-most, most)


## The same logo somewhere else. Numbers are rounded, so that it is the same after it was sent.
static func placed(one: Dictionary, at: Vector3, out: Vector3, up: Vector3) -> Dictionary:
	out = out.normalized()
	up = (up - out * up.dot(out)).normalized()
	return one.merged({"at": _numbers(at), "out": _numbers(out), "up": _numbers(up)}, true)


static func _numbers(from: Vector3) -> Array:
	return [snappedf(from.x, 0.0001), snappedf(from.y, 0.0001), snappedf(from.z, 0.0001)]


static func at_of(one: Dictionary) -> Vector3:
	return Vector3(one.at[0], one.at[1], one.at[2])


## Its middle, and its sides as it is seen from outside: right, up and out of the ship.
static func frame(one: Dictionary, other := false) -> Transform3D:
	var side := Vector3(-1.0 if other else 1.0, 1.0, 1.0)
	var out := (Vector3(one.out[0], one.out[1], one.out[2]) * side).normalized()
	var up := (Vector3(one.up[0], one.up[1], one.up[2]) * side).normalized()
	return Transform3D(Basis(up.cross(out).normalized(), up, out), at_of(one) * side)


## One right in the middle of the ship would lie on its own twin.
static func has_twin(one: Dictionary) -> bool:
	return one.twin != ALONE and absf(one.at[0]) > 0.05


## The parts it goes on. The nose of a ready-made ship and its body are one hull, without a seam.
static func parts_of(one: Dictionary, ship: String) -> Array[String]:
	var on: String = one.get("on", "")
	if on == "":
		return ShipPaint.PARTS
	var parts: Array[String] = [on]
	if on in ["nose", "body"] and Fleet.has(ship):
		parts.append("body" if on == "nose" else "nose")
	return parts


## How far over and under its middle a logo still goes onto the ship.
static func deep(one: Dictionary) -> float:
	return clampf(one.size * 0.4, 0.25, 0.9)


# --- Onto the paint ---

## Puts a ship's logos on its paint. It can be called on any thread. Their pictures come once they
## are drawn.
static func dress(paint: ShaderMaterial, look: Dictionary, dots := DOTS) -> void:
	var all: Array = look.get("logos", [])
	if all.is_empty():
		return
	var names := []
	for one: Dictionary in all:
		if not one.logo in names:
			names.append(one.logo)
	var count := move(paint, look)
	(func() -> void:
		var entry := {"paint": weakref(paint), "names": names, "dots": dots, "count": count, "owner": look.get("owner", 0)}
		_dressed = _dressed.filter(func(old: Dictionary) -> bool: return old.paint.get_ref() != null and old.paint.get_ref() != paint)
		_dressed.append(entry)
		_put_on(entry)).call_deferred()


## Only where they sit. Returns how many the shader has to draw. The paint of a single part says
## which one that is as its meta "part".
static func move(paint: ShaderMaterial, look: Dictionary) -> int:
	var rows: Array[PackedVector4Array] = [PackedVector4Array(), PackedVector4Array(), PackedVector4Array()]
	var layers := PackedInt32Array()
	var parts := PackedInt32Array()
	var names := []
	var mine: String = paint.get_meta("part", "")
	for one: Dictionary in look.get("logos", []):
		if not one.logo in names:
			names.append(one.logo)
		var bits := 0
		for part in parts_of(one, str(look.get("ship", ""))):
			if mine == "":
				bits |= 1 << ShipPaint.PARTS.find(part)
			elif part == mine:
				bits = -1
		for other: bool in [false, true] if has_twin(one) else [false]:
			var at := frame(one, other)
			var mirrored: bool = one.flip != (other and one.twin == MIRRORED)
			for i in 3:
				var axis: Vector3 = at.basis[i] / [-one.size if mirrored else one.size, -one.size, deep(one)][i]
				rows[i].append(Vector4(axis.x, axis.y, axis.z, -axis.dot(at.origin)))
			layers.append(names.find(one.logo))
			parts.append(bits)
	var count := layers.size()
	for i in 3:
		rows[i].resize(DRAWN)
		paint.set_shader_parameter(["logo_x", "logo_y", "logo_z"][i], rows[i])
	layers.resize(DRAWN)
	paint.set_shader_parameter("logo_layers", layers)
	parts.resize(DRAWN)
	paint.set_shader_parameter("logo_parts", parts)
	return count


## The same logos on a ship that got another part: each goes straight onto the surface that is there
## now, its own part's if it can, and one that still lies on it stays as it is. hit_from is
## GarageShip's. Returns the new list.
static func settle(all: Array, hit_from: Callable) -> Array:
	var moved := []
	for one: Dictionary in all:
		var at := at_of(one)
		var out := _vector(one.out, 1.0).normalized()
		var on: String = one.get("on", "")
		var here: Dictionary = hit_from.call(at + out * STILL, -out, on)
		if here and at.distance_to(here.at) <= STILL:
			moved.append(one)
			continue
		# From outside first. What lies deeper than that is looked for from the side it faces.
		var found := {}
		var middle := Vector3(0, 0, at.z)
		for only: String in [on, ""] if on else [""]:
			found = hit_from.call(at + out * REACH, -out, only)
			if found.is_empty() and at.distance_to(middle) > STILL:
				var way := (middle - at).normalized()
				found = hit_from.call(middle - way * FAR, way, only)
			if found:
				break
		if found.is_empty():
			moved.append(one)
			continue
		var up := _vector(one.up, 1.0)
		if on and found.slot in ShipPaint.PARTS:
			one = one.merged({"on": found.slot}, true)
		moved.append(placed(one, found.at, found.out if found.out.cross(up).length() >= 0.05 else out, up))
	return moved


## Takes them off a paint again.
static func undress(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter("logos", 0)


## Whether the logos of this player are not to be seen here: the player wants none of the others'
## logos, or the host has hidden theirs. Nobody is 0, and that is always the player's own ship.
static func is_hidden(owner: int) -> bool:
	return owner != 0 and (not Settings.of("others_logos") or owner in Net.hidden_logos())


## Shows or hides the logos on every ship there is, after somebody changed who may be seen.
static func look_again() -> void:
	for one in _dressed.duplicate():
		_put_on(one)


static func _put_on(one: Dictionary) -> void:
	var paint: ShaderMaterial = one.paint.get_ref()
	if paint == null:
		return
	if is_hidden(one.owner):
		undress(paint)
		return
	var key := "%d %s" % [one.dots, " ".join(one.names)]
	if not _sheets.has(key):
		var pictures: Array[Image] = []
		for name: String in one.names:
			if _pictures.has([name, one.dots]):
				pictures.append(_pictures[[name, one.dots]])
			elif has(name):
				_want(name, one)
				return
			else:
				# Somebody still has to send it. The others are there already.
				pictures.append(_empty(one.dots))
				key = ""
		var sheet := Texture2DArray.new()
		sheet.create_from_images(pictures)
		if key == "":
			paint.set_shader_parameter("logo_art", sheet)
			paint.set_shader_parameter("logos", one.count)
			return
		if _sheets.size() >= KEPT:
			_sheets.clear()
		_sheets[key] = sheet
	paint.set_shader_parameter("logo_art", _sheets[key])
	paint.set_shader_parameter("logos", one.count)


static func _empty(dots: int) -> Image:
	return Image.create_empty(dots, dots, true, Image.FORMAT_RGBA8)


# --- Drawing their pictures ---

## Draws the picture of a logo and hands it over, for a button with it.
static func picture(name: String, dots: int, then: Callable) -> void:
	if _pictures.has([name, dots]):
		then.call(_pictures[[name, dots]])
	else:
		_want(name, {"dots": dots, "then": then})


static func _want(name: String, one: Dictionary) -> void:
	for waits in _wanted:
		if waits.name == name and waits.dots == one.dots:
			waits.who.append(one)
			return
	_wanted.append({"name": name, "dots": one.dots, "who": [one], "drawn": false})
	_draw_next()


static func _draw_next() -> void:
	for waits in _wanted:
		if _busy >= PRESSES:
			return
		if not waits.drawn:
			waits.drawn = true
			_busy += 1
			_draw(waits)


## The part of the designer's page that is drawn on.
static func _room_of(pieces: Array) -> Rect2:
	var page := Rect2(-500, -500, 1000, 1000)
	var all := Rect2()
	for piece: Dictionary in pieces:
		if piece.get("cut", false):
			continue
		var around := LogoArt.corners(piece)
		var one := Rect2(around[0], Vector2.ZERO)
		for at in around:
			one = one.expand(at)
		one = one.grow(piece.get("line", 0.0) * 0.5)
		all = all.merge(one) if all.has_area() else one
	all = all.intersection(page)
	return all if all.has_area() else page


## How wide and high a logo is, its longer side being 1.
static func shape_of(logo: Dictionary) -> Vector2:
	var all := _room_of(logo.get("pieces", [])).size
	return all / maxf(all.x, all.y)


static func _draw(waits: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var logo := Logos.unpack(packed(waits.name))
	var press := SubViewport.new()
	press.size = Vector2i.ONE * waits.dots
	press.transparent_bg = true
	press.disable_3d = true
	press.msaa_2d = Viewport.MSAA_4X
	press.render_target_update_mode = SubViewport.UPDATE_ONCE
	# It fills its picture however small it was drawn, without what hangs over the edge of the designer's page.
	var pieces: Array = logo.get("pieces", [])
	var all := _room_of(pieces)
	var grown: float = waits.dots * FILLS / maxf(all.size.x, all.size.y)
	var page := Control.new()
	page.clip_contents = true
	page.size = all.size * grown
	page.position = (Vector2.ONE * waits.dots - page.size) * 0.5
	press.add_child(page)
	var art := LogoArt.new()
	art.position = -all.position * grown
	art.scale = Vector2.ONE * grown
	page.add_child(art)
	tree.root.add_child(press)
	art.show_pieces(pieces)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var picture := press.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	press.queue_free()
	if picture == null or picture.is_empty():
		picture = _empty(waits.dots)
	picture.convert(Image.FORMAT_RGBA8)
	picture.generate_mipmaps()
	if _pictures.size() >= KEPT:
		_pictures.clear()
	_pictures[[waits.name, waits.dots]] = picture
	_busy -= 1
	_wanted.erase(waits)
	for one: Dictionary in waits.who:
		if not one.has("then"):
			_put_on(one)
		elif (one.then as Callable).is_valid():
			(one.then as Callable).call(picture)
	_draw_next()


# --- Along with the player's own logos ---

## A logo that was changed in the logo designer changes on the ships it is on. One that was
## deleted there stays as it was.
static func follow(all: Array) -> Array:
	return all.map(func(one: Dictionary) -> Dictionary:
		var path: String = one.get("from", "")
		if path == "" or not FileAccess.file_exists(path):
			return one
		# Only read again once it was saved again.
		var saved := FileAccess.get_modified_time(path)
		var known: Array = _followed.get(path, [0, ""])
		if known[0] != saved or known[1] == "":
			var logo := Logos.open(path)
			known = [saved, keep(logo) if logo else ""]
			_followed[path] = known
		return one.merged({"logo": known[1]}, true) if known[1] else one)
