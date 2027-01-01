class_name LogoShapes
## Every shape a logo can be made of. Each fills a square from -0.5 to 0.5, y down, and has a
## natural width for its height. Inside it is drawn as outlines without holes that lie next to
## each other, and its edge is a list of its own, as a ring has one on the inside too.

const GROUPS := {
	"Shapes": ["Square", "Soft square", "Circle", "Half circle", "Quarter", "Triangle", "Corner", "Diamond", "Pentagon", "Hexagon", "Octagon", "Trapezoid", "Slanted", "Bar", "Ring", "Half ring", "Frame", "Star", "Spark", "Plus", "Arrow", "Chevron", "Drop", "Heart", "Moon", "Shield", "Badge", "Banner", "Gear", "Crown"],
	"Speed": ["Wing", "Feather", "Bolt", "Flame", "Comet", "Stripes", "Fin", "Blade", "Swoosh", "Checkers", "Arrowhead", "Chevrons", "Zigzag", "Three bars", "Rocket"],
	"Creatures": ["Ear", "Claw", "Fang", "Eye", "Beak", "Horn", "Slit eye", "Skull", "Paw", "Bat wing", "Antler", "Spikes", "Leaf", "Tail", "Scales"],
	"Letters": ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", ".", "!", "?"],
	"Graffiti": ["Japan", "Street", "Turbo", "Japan letters", "Street letters", "Turbo letters", "Splat", "Splash", "Blot", "Drip"],
}
## Graffiti words, traced out of a pack by tools/trace_graffiti.py. A word is several shapes in colors
## of its own, one over the other. The file stays out of the public project: without it there are none.
const WORDS_FILE := "res://data/graffiti.json"
## A logo that is sent has the place of a shape in here for its name. New ones go at the end, and
## none is ever moved or taken out, or the logos of everybody else would change.
const NUMBERS: Array[String] = ["Square", "Soft square", "Circle", "Half circle", "Quarter", "Triangle", "Corner", "Diamond", "Pentagon", "Hexagon", "Octagon", "Trapezoid", "Slanted", "Bar", "Ring", "Half ring", "Frame", "Star", "Spark", "Plus", "Arrow", "Chevron", "Drop", "Heart", "Moon", "Shield", "Badge", "Banner", "Gear", "Crown",
	"Wing", "Feather", "Bolt", "Flame", "Comet", "Stripes", "Fin", "Blade", "Swoosh", "Checkers", "Arrowhead", "Chevrons", "Zigzag", "Three bars", "Rocket",
	"Ear", "Claw", "Fang", "Eye", "Beak", "Horn", "Slit eye", "Skull", "Paw", "Bat wing", "Antler", "Spikes", "Leaf", "Tail", "Scales",
	"A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", ".", "!", "?",
	"Japan edge", "Japan letters", "Street edge", "Splat", "Splash", "Street shadow", "Street letters", "Street yellow", "Street blue", "Street shine",
	"Turbo edge", "Blot", "Drip", "Turbo shadow", "Turbo letters", "Turbo yellow", "Turbo shine"]
const ROUND := 48
## Letters: how wide one is that goes from 0 to 100, for a height of 100, and how far it leans.
const NARROW := 0.84
const LEAN := 0.16
## Each letter on a field of 100 by 100, upright: its edge, then the holes in it.
const LETTERS := {
	"A": [[0, 100, 0, 16, 16, 0, 84, 0, 100, 16, 100, 100, 74, 100, 74, 66, 26, 66, 26, 100], [26, 20, 74, 20, 74, 46, 26, 46]],
	"B": [[0, 0, 84, 0, 100, 14, 100, 38, 90, 49, 100, 60, 100, 86, 84, 100, 0, 100], [26, 20, 74, 20, 74, 40, 26, 40], [26, 59, 74, 59, 74, 80, 26, 80]],
	"C": [[16, 0, 100, 0, 100, 20, 26, 20, 26, 80, 100, 80, 100, 100, 16, 100, 0, 84, 0, 16]],
	"D": [[0, 0, 80, 0, 100, 20, 100, 80, 80, 100, 0, 100], [26, 20, 70, 20, 74, 24, 74, 76, 70, 80, 26, 80]],
	"E": [[0, 0, 100, 0, 100, 20, 26, 20, 26, 40, 88, 40, 88, 60, 26, 60, 26, 80, 100, 80, 100, 100, 0, 100]],
	"F": [[0, 0, 100, 0, 100, 20, 26, 20, 26, 42, 88, 42, 88, 62, 26, 62, 26, 100, 0, 100]],
	"G": [[16, 0, 100, 0, 100, 20, 26, 20, 26, 80, 74, 80, 74, 60, 50, 60, 50, 42, 100, 42, 100, 84, 84, 100, 16, 100, 0, 84, 0, 16]],
	"H": [[0, 0, 26, 0, 26, 40, 74, 40, 74, 0, 100, 0, 100, 100, 74, 100, 74, 60, 26, 60, 26, 100, 0, 100]],
	"I": [[0, 0, 28, 0, 28, 100, 0, 100]],
	"J": [[74, 0, 100, 0, 100, 84, 84, 100, 16, 100, 0, 84, 0, 62, 26, 62, 26, 80, 74, 80]],
	"K": [[0, 0, 26, 0, 26, 38, 42, 38, 72, 0, 100, 0, 100, 4, 64, 50, 100, 96, 100, 100, 72, 100, 42, 62, 26, 62, 26, 100, 0, 100]],
	"L": [[0, 0, 26, 0, 26, 80, 100, 80, 100, 100, 0, 100]],
	"M": [[0, 0, 30, 0, 62, 42, 94, 0, 124, 0, 124, 100, 98, 100, 98, 38, 68, 78, 56, 78, 26, 38, 26, 100, 0, 100]],
	"N": [[0, 0, 28, 0, 74, 58, 74, 0, 100, 0, 100, 100, 72, 100, 26, 42, 26, 100, 0, 100]],
	"O": [[16, 0, 84, 0, 100, 16, 100, 84, 84, 100, 16, 100, 0, 84, 0, 16], [26, 20, 74, 20, 74, 80, 26, 80]],
	"P": [[0, 0, 84, 0, 100, 16, 100, 50, 84, 66, 26, 66, 26, 100, 0, 100], [26, 20, 74, 20, 74, 46, 26, 46]],
	"Q": [[16, 0, 84, 0, 100, 16, 100, 100, 16, 100, 0, 84, 0, 16], [26, 20, 74, 20, 74, 54, 52, 80, 26, 80]],
	"R": [[0, 0, 84, 0, 100, 16, 100, 46, 86, 60, 100, 82, 100, 100, 74, 100, 74, 88, 59, 64, 26, 64, 26, 100, 0, 100], [26, 20, 74, 20, 74, 44, 26, 44]],
	"S": [[16, 0, 100, 0, 100, 20, 26, 20, 26, 40, 84, 40, 100, 56, 100, 84, 84, 100, 0, 100, 0, 80, 74, 80, 74, 60, 16, 60, 0, 44, 0, 16]],
	"T": [[0, 0, 100, 0, 100, 20, 63, 20, 63, 100, 37, 100, 37, 20, 0, 20]],
	"U": [[0, 0, 26, 0, 26, 80, 74, 80, 74, 0, 100, 0, 100, 84, 84, 100, 16, 100, 0, 84]],
	"V": [[0, 0, 28, 0, 50, 66, 72, 0, 100, 0, 64, 100, 36, 100]],
	"W": [[0, 0, 26, 0, 36, 62, 56, 20, 74, 20, 94, 62, 104, 0, 130, 0, 112, 100, 86, 100, 65, 54, 44, 100, 18, 100]],
	"X": [[0, 0, 30, 0, 50, 32, 70, 0, 100, 0, 66, 50, 100, 100, 70, 100, 50, 68, 30, 100, 0, 100, 34, 50]],
	"Y": [[0, 0, 28, 0, 50, 36, 72, 0, 100, 0, 63, 60, 63, 100, 37, 100, 37, 60]],
	"Z": [[0, 0, 100, 0, 100, 22, 36, 80, 100, 80, 100, 100, 0, 100, 0, 78, 64, 20, 0, 20]],
	"1": [[0, 0, 46, 0, 46, 100, 20, 100, 20, 20, 0, 20]],
	"2": [[0, 0, 84, 0, 100, 16, 100, 44, 84, 60, 26, 60, 26, 80, 100, 80, 100, 100, 0, 100, 0, 56, 16, 40, 74, 40, 74, 20, 0, 20]],
	"4": [[0, 0, 26, 0, 26, 42, 74, 42, 74, 0, 100, 0, 100, 100, 74, 100, 74, 62, 0, 62]],
	"5": [[0, 0, 100, 0, 100, 20, 26, 20, 26, 40, 84, 40, 100, 56, 100, 84, 84, 100, 0, 100, 0, 80, 74, 80, 74, 60, 0, 60]],
	"6": [[16, 0, 100, 0, 100, 20, 26, 20, 26, 40, 84, 40, 100, 56, 100, 84, 84, 100, 16, 100, 0, 84, 0, 16], [26, 59, 74, 59, 74, 80, 26, 80]],
	"7": [[0, 0, 100, 0, 100, 24, 58, 100, 28, 100, 70, 20, 0, 20]],
	"8": [[16, 0, 84, 0, 100, 14, 100, 38, 90, 49, 100, 60, 100, 86, 84, 100, 16, 100, 0, 86, 0, 60, 10, 49, 0, 38, 0, 14], [26, 20, 74, 20, 74, 40, 26, 40], [26, 59, 74, 59, 74, 80, 26, 80]],
	"9": [[84, 100, 0, 100, 0, 80, 74, 80, 74, 60, 16, 60, 0, 44, 0, 16, 16, 0, 84, 0, 100, 16, 100, 84], [26, 20, 74, 20, 74, 41, 26, 41]],
	"0": [[24, 0, 76, 0, 100, 24, 100, 76, 76, 100, 24, 100, 0, 76, 0, 24], [26, 32, 38, 20, 74, 20, 74, 68, 62, 80, 26, 80]],
	"-": [[0, 40, 60, 40, 60, 60, 0, 60]],
	".": [[0, 76, 28, 76, 28, 100, 0, 100]],
}

static var _made := {}
static var _traced := {}


static func has(kind: String) -> bool:
	return kind in NUMBERS


## The kinds of shapes there are to pick from.
static func groups() -> Array:
	return GROUPS.keys().filter(func(name: String) -> bool: return name != "Graffiti" or not words().is_empty())


## Every graffiti word as pieces around the middle of it, as if it were 1 wide.
static func words() -> Dictionary:
	return _graffiti().words


static func _graffiti() -> Dictionary:
	if _traced.is_empty():
		_traced = {"shapes": {}, "words": {}}
		var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORDS_FILE)) if FileAccess.file_exists(WORDS_FILE) else null
		if kept is Dictionary:
			_traced.shapes = kept.shapes
			for word: String in kept.words:
				_traced.words[word] = kept.words[word].map(func(layer: Dictionary) -> Dictionary:
					var piece := {"shape": layer.shape, "at": Vector2(layer.at[0], layer.at[1]), "size": Vector2(layer.size[0], layer.size[1]), "turn": 0.0, "color": Color(layer.color)}
					if layer.has("to"):
						piece.to = Color(layer.to)
					return piece)
	return _traced


## Such a word, this big, around `at`.
static func word(name: String, long: float, at := Vector2.ZERO) -> Array:
	return words()[name].map(func(piece: Dictionary) -> Dictionary:
		return piece.merged({"at": at + piece.at * long, "size": piece.size * long}, true))


## What to fill, as outlines without holes.
static func inside(kind: String) -> Array:
	return _of(kind).inside


## What to draw a line along.
static func edge(kind: String) -> Array:
	return _of(kind).edge


## Its natural size, where the longer side is 1.
static func natural(kind: String) -> Vector2:
	return _of(kind).natural


static func _of(kind: String) -> Dictionary:
	if not _made.has(kind):
		var drawn := _letter(kind) if LETTERS.has(kind) else _trace(kind) if _graffiti().shapes.has(kind) else _make(kind)
		if drawn.is_empty():
			# Traced, in a copy of the game without the file.
			_made[kind] = {"inside": [], "edge": [], "natural": Vector2.ONE}
			return _made[kind]
		var inner: Array = drawn[0]
		var around: Array = drawn[1] if drawn.size() > 1 else inner
		var box := Rect2(inner[0][0], Vector2.ZERO)
		for outline: PackedVector2Array in inner:
			for at in outline:
				box = box.expand(at)
		var fit := func(outline: PackedVector2Array) -> PackedVector2Array:
			var fitted := PackedVector2Array()
			for at in outline:
				fitted.append((at - box.get_center()) / box.size)
			return fitted
		_made[kind] = {"inside": inner.map(fit), "edge": around.map(fit), "natural": box.size / maxf(box.size.x, box.size.y)}
	return _made[kind]


static func _poly(numbers: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		points.append(Vector2(numbers[i], numbers[i + 1]) / 100.0)
	return points


static func _moved(points: PackedVector2Array, by: Vector2, turn := 0.0) -> PackedVector2Array:
	return Transform2D(turn, by) * points


static func _even(sides: int, turn: float, far := 0.5, middle := Vector2.ZERO) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		points.append(middle + Vector2.from_angle(TAU * i / sides + turn) * far)
	return points


static func _arc(from: float, to: float, far: float, middle := Vector2.ZERO, steps := 24) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps + 1:
		points.append(middle + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * far)
	return points


static func _pointed(points: int, near: float, turn := -PI / 2.0) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i in points * 2:
		made.append(Vector2.from_angle(turn + PI * i / points) * (0.5 if i % 2 == 0 else near))
	return made


static func _half_ring(from: float, to: float, near: float) -> PackedVector2Array:
	var back := _arc(to, from, near)
	var made := _arc(from, to, 0.5)
	made.append_array(back)
	return made


## Something with holes, as [inside, edge]. It is cut in two right through the holes, along a
## line from top to bottom, or from side to side, so that neither half has one.
static func _holed(outline: PackedVector2Array, holes: Array, upright := true) -> Array:
	var middle := Vector2.ZERO
	for at: Vector2 in holes[0]:
		middle += at / holes[0].size()
	var inner := []
	for side in 2:
		var from := Vector2(-5.0, -5.0) if side == 0 else Vector2(middle.x, -5.0) if upright else Vector2(-5.0, middle.y)
		var to := Vector2(5.0, 5.0) if side == 1 else Vector2(middle.x, 5.0) if upright else Vector2(5.0, middle.y)
		var parts: Array = Geometry2D.intersect_polygons(outline, PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]))
		for hole: PackedVector2Array in holes:
			var left := []
			for part: PackedVector2Array in parts:
				left.append_array(Geometry2D.clip_polygons(part, hole))
			parts = left
		inner.append_array(parts)
	return [inner, [outline] + holes]


static func _letter(kind: String) -> Array:
	var outlines: Array = LETTERS[kind].map(_poly)
	var drawn: Array = [outlines] if outlines.size() == 1 else _holed(outlines[0], outlines.slice(1))
	return drawn.map(func(list: Array) -> Array: return list.map(func(outline: PackedVector2Array) -> PackedVector2Array:
		return Transform2D(Vector2(NARROW, 0.0), Vector2(-LEAN, 1.0), Vector2.ZERO) * outline))


## Lumps with any number of holes, each cut into strips through the middles of its holes.
static func _trace(kind: String) -> Array:
	var inner := []
	var around := []
	for lump: Array in _graffiti().shapes[kind]:
		var outlines: Array = lump.map(_poly)
		around.append_array(outlines)
		if outlines.size() == 1:
			inner.append(outlines[0])
			continue
		var cuts := outlines.slice(1).map(func(hole: PackedVector2Array) -> float:
			var middle := 0.0
			for at in hole:
				middle += at.x / hole.size()
			return middle)
		cuts.append_array([-100.0, 100.0])
		cuts.sort()
		for i in cuts.size() - 1:
			if cuts[i + 1] - cuts[i] < 0.0001:
				continue
			var parts: Array = Geometry2D.intersect_polygons(outlines[0], PackedVector2Array([Vector2(cuts[i], -100.0), Vector2(cuts[i + 1], -100.0), Vector2(cuts[i + 1], 100.0), Vector2(cuts[i], 100.0)]))
			for hole: PackedVector2Array in outlines.slice(1):
				var left := []
				for part: PackedVector2Array in parts:
					left.append_array(Geometry2D.clip_polygons(part, hole))
				parts = left
			inner.append_array(parts)
	return [inner, around]


## As [inside], or [inside, edge] where those are not the same.
static func _make(kind: String) -> Array:
	match kind:
		"Square": return [[_poly([-50, -50, 50, -50, 50, 50, -50, 50])]]
		"Soft square":
			var points := PackedVector2Array()
			for i in 4:
				points.append_array(_arc(PI * (1.0 + i * 0.5), PI * (1.5 + i * 0.5), 0.14, [Vector2(-0.36, -0.36), Vector2(0.36, -0.36), Vector2(0.36, 0.36), Vector2(-0.36, 0.36)][i], 8))
			return [[points]]
		"Circle": return [[_even(ROUND, 0.0)]]
		"Half circle": return [[_arc(PI, TAU, 0.5)]]
		"Quarter":
			var points := _arc(PI, PI * 1.5, 1.0, Vector2(0.5, 0.5))
			points.append(Vector2(0.5, 0.5))
			return [[points]]
		"Triangle": return [[_poly([0, -50, 50, 50, -50, 50])]]
		"Corner": return [[_poly([-50, -50, 50, 50, -50, 50])]]
		"Diamond": return [[_poly([0, -50, 50, 0, 0, 50, -50, 0])]]
		"Pentagon": return [[_even(5, -PI / 2.0)]]
		"Hexagon": return [[_even(6, 0.0)]]
		"Octagon": return [[_even(8, PI / 8.0)]]
		"Trapezoid": return [[_poly([-28, -40, 28, -40, 50, 40, -50, 40])]]
		"Slanted": return [[_poly([-20, -30, 50, -30, 20, 30, -50, 30])]]
		"Bar": return [[_poly([-50, -9, 50, -9, 50, 9, -50, 9])]]
		"Ring": return [[_half_ring(0.0, PI, 0.33), _half_ring(PI, TAU, 0.33)], [_even(ROUND, 0.0), _even(ROUND, 0.0, 0.33)]]
		"Half ring": return [[_half_ring(PI, TAU, 0.33)]]
		"Frame": return [[_poly([-50, -50, 50, -50, 34, -34, -34, -34, -34, 34, -50, 50]), _poly([50, -50, 50, 50, -50, 50, -34, 34, 34, 34, 34, -34])], [_poly([-50, -50, 50, -50, 50, 50, -50, 50]), _poly([-34, -34, 34, -34, 34, 34, -34, 34])]]
		"Star": return [[_pointed(5, 0.2)]]
		"Spark": return [[_pointed(4, 0.13)]]
		"Plus": return [[_poly([-16, -50, 16, -50, 16, -16, 50, -16, 50, 16, 16, 16, 16, 50, -16, 50, -16, 16, -50, 16, -50, -16, -16, -16])]]
		"Arrow": return [[_poly([-50, -16, 4, -16, 4, -44, 50, 0, 4, 44, 4, 16, -50, 16])]]
		"Chevron": return [[_poly([-44, -50, -6, -50, 44, 0, -6, 50, -44, 50, 6, 0])]]
		"Drop":
			var points := _arc(-PI * 0.13, PI * 1.13, 0.32, Vector2(0, 0.18), 28)
			points.append(Vector2(0, -0.5))
			return [[points]]
		"Heart":
			var points := PackedVector2Array()
			for i in 44:
				var t := TAU * i / 44.0
				points.append(Vector2(16.0 * sin(t) ** 3, -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))))
			return [[points]]
		"Moon":
			var points := _arc(PI * 0.3, PI * 1.7, 0.5, Vector2.ZERO, 30)
			# Back through the same two tips, which are in there already.
			points.append_array(_arc(PI * 1.5727, PI * 0.4273, 0.4153, Vector2(0.2, 0), 26).slice(1, 26))
			return [[points]]
		"Shield": return [[_poly([0, -50, 20, -43, 46, -40, 46, -4, 40, 16, 26, 34, 0, 50, -26, 34, -40, 16, -46, -4, -46, -40, -20, -43])]]
		"Badge": return [[_poly([-46, -50, 46, -50, 46, 22, 0, 50, -46, 22])]]
		"Banner": return [[_poly([-50, -20, 50, -20, 38, 0, 50, 20, -50, 20, -38, 0])]]
		"Gear":
			var points := PackedVector2Array()
			for i in 10:
				for one: Array in [[-0.32, 0.38], [-0.2, 0.5], [0.2, 0.5], [0.32, 0.38]]:
					points.append(Vector2.from_angle(TAU * (i + one[0]) / 10.0) * one[1])
			return [[points]]
		"Crown": return [[_poly([-50, -24, -26, 4, 0, -36, 26, 4, 50, -24, 42, 36, -42, 36])]]
		"Wing": return [[_poly([-50, 20, -44, -10, -20, -34, 50, -50, 34, -30, 46, -28, 24, -10, 36, -6, 12, 10, 20, 16, -6, 28, -22, 50])]]
		"Feather": return [[_poly([-50, 34, -30, 4, 6, -24, 50, -40, 34, -10, 4, 16, -30, 30])]]
		"Bolt": return [[_poly([10, -50, -30, 6, -4, 6, -14, 50, 30, -12, 4, -12, 26, -50])]]
		"Flame": return [[_poly([0, 50, -28, 40, -38, 14, -28, -8, -22, 6, -14, -18, 4, -50, 8, -20, 22, -30, 20, -8, 36, 6, 32, 30, 20, 44])]]
		"Comet": return [[_poly([50, 0, 34, 20, 10, 20, -50, 34, -10, 12, -40, 8, -12, 0, -50, -10, 0, -14, 34, -20])]]
		"Stripes": return [[_poly([-50, -36, 50, -36, 40, -20, -60, -20]), _poly([-36, -8, 50, -8, 40, 8, -46, 8]), _poly([-22, 20, 50, 20, 40, 36, -32, 36])]]
		"Fin": return [[_poly([-50, 50, 20, -50, 50, -50, 30, 50])]]
		"Blade": return [[_poly([-50, 10, 30, -14, 50, -30, 42, 8, 20, 16, -30, 16])]]
		"Swoosh":
			var points := _arc(PI, PI * 1.72, 0.5, Vector2.ZERO, 26)
			points.append_array(_arc(PI * 1.72, PI, 0.38, Vector2(0.1, 0.06), 26))
			return [[points]]
		"Checkers":
			var parts := []
			for x in 4:
				for y in 3:
					if (x + y) % 2 == 0:
						parts.append(_moved(_poly([0, 0, 25, 0, 25, 25, 0, 25]), Vector2(x, y) * 0.25))
			return [parts]
		"Arrowhead": return [[_poly([0, -50, 44, 50, 0, 26, -44, 50])]]
		"Chevrons":
			var one := _poly([-44, -40, -22, -40, 14, 0, -22, 40, -44, 40, -8, 0])
			return [[one, _moved(one, Vector2(0.32, 0)), _moved(one, Vector2(0.64, 0))]]
		"Zigzag": return [[_poly([-50, 6, -30, -24, -10, 6, 10, -24, 30, 6, 50, -24, 50, -4, 30, 26, 10, -4, -10, 26, -30, -4, -50, 26])]]
		"Three bars": return [[_poly([-50, -36, 50, -36, 42, -18, -42, -18]), _poly([-38, -9, 38, -9, 30, 9, -30, 9]), _poly([-26, 18, 26, 18, 18, 36, -18, 36])]]
		"Rocket": return [[_poly([0, -50, 14, -32, 18, -8, 18, 14, 34, 34, 34, 50, 14, 38, -14, 38, -34, 50, -34, 34, -18, 14, -18, -8, -14, -32])]]
		"Ear": return [[_poly([-50, 50, -24, -50, 30, -6, 50, 50])]]
		"Claw": return [[_poly([-50, 50, -40, 0, -10, -34, 50, -50, 20, -14, 4, 20, -10, 50])]]
		"Fang": return [[_poly([-30, -50, 30, -50, 14, 10, 0, 50, -18, 10])]]
		"Eye": return [[_poly([-50, -16, 10, -14, 50, 18, 6, 24, -26, 12])]]
		"Beak": return [[_poly([-50, -30, 10, -36, 50, 0, 40, 36, 14, 12, -50, 22])]]
		"Horn": return [[_poly([-50, 30, -30, -6, 10, -20, 50, -50, 42, -4, 10, 24, -30, 50])]]
		"Slit eye":
			# An eye like a cat's, with the slit left open.
			var around := _arc(PI * 1.2, PI * 1.8, 0.6, Vector2(0, 0.3527), 20)
			around.append_array(_arc(PI * 0.2, PI * 0.8, 0.6, Vector2(0, -0.3527), 20).slice(1, 20))
			return _holed(around, [_poly([0, -20, 7, 0, 0, 20, -7, 0])])
		"Skull":
			return _holed(_poly([-30, -50, 30, -50, 48, -32, 50, 4, 34, 20, 30, 50, 12, 50, 9, 38, 4, 50, -4, 50, -9, 38, -12, 50, -30, 50, -34, 20, -50, 4, -48, -32]), [_poly([-34, -14, -10, -8, -12, 10, -32, 8]), _poly([34, -14, 32, 8, 12, 10, 10, -8])], false)
		"Paw": return [[_arc(PI * 0.9, PI * 2.1, 0.24, Vector2(0, 0.24), 20) + _poly([20, 48, 0, 42, -20, 48]), _even(20, 0.0, 0.12, Vector2(-0.36, -0.02)), _even(20, 0.0, 0.13, Vector2(-0.14, -0.26)), _even(20, 0.0, 0.13, Vector2(0.14, -0.26)), _even(20, 0.0, 0.12, Vector2(0.36, -0.02))]]
		"Bat wing": return [[_poly([-50, 10, -30, -24, 10, -40, 50, -34, 34, -12, 32, 14, 14, 4, 2, 10, -4, 30, -20, 16, -34, 18])]]
		"Antler": return [[_poly([-44, 50, -36, 14, -12, -4, -14, -34, -4, -48, -2, -12, 12, -20, 18, -46, 28, -34, 24, -14, 50, -24, 38, -4, 4, 8, -18, 26, -28, 50])]]
		"Spikes": return [[_poly([-50, 20, -40, -20, -30, 8, -20, -30, -10, 8, 0, -36, 10, 8, 20, -30, 30, 8, 40, -20, 50, 20])]]
		"Leaf":
			var points := _arc(PI * 1.2, PI * 1.8, 0.6, Vector2(0, 0.3527), 20)
			points.append_array(_arc(PI * 0.2, PI * 0.8, 0.6, Vector2(0, -0.3527), 20).slice(1, 20))
			return [[points]]
		"Tail": return [[_poly([-50, 40, -20, 26, 0, 4, 8, -26, 2, -50, 30, -28, 50, -36, 40, -6, 22, 24, -8, 44])]]
		"Scales":
			var parts := []
			for i in 7:
				parts.append(_even(6, 0.0, 0.18, Vector2.ZERO if i == 6 else Vector2.from_angle(PI / 6.0 + TAU * i / 6.0) * 0.34))
			return [parts]
		"3": return [[_poly([-34, -50, 50, -50, 38, -4, 26, 4, 34, 12, 22, 50, -50, 50, -44, 26, 0, 26, 5, 10, -28, 10, -22, -10, 10, -10, 15, -26, -40, -26])]]
		"!": return [[_poly([2, -50, 30, -50, 20, 14, -4, 14]), _poly([-7, 26, 19, 26, 15, 50, -11, 50])]]
		"?": return [[_poly([-34, -50, 36, -50, 46, -36, 40, 0, 10, 12, 9, 20, -16, 20, -12, -4, 17, -14, 20, -30, -38, -30]), _poly([-18, 28, 8, 28, 4, 50, -22, 50])]]
	return []
