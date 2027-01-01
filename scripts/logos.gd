class_name Logos
## The logos on this computer, each a file of its own, and how one is packed to be sent: what it is
## called, and a few bytes for each piece, see LogoArt. A picture is never kept or sent.

const DIR := "user://logos"
const ENDING := ".logo"
const MOST := 500
const KIND := "logo"
## The most bytes of a whole one. Whatever says it has more is none.
const LONGEST := 20000
const LONGEST_NAME := 30
## Bytes of a piece.
const EACH := 26
## How far out a piece can be, and how big and how small. The logo goes from -500 to 500.
const FAR := 1000.0
const BIGGEST := 3000.0
const SMALLEST := 2.0
const WIDEST_LINE := 200.0
const SAMPLE := "eyJieSI6IiIsImtpbmQiOiJsb2dvIiwibmFtZSI6Ik5pZ2h0IGZveCIsInNoYXBlcyI6MzB9CnicbdK9S0JRFADw83zf+cwPAvt4mGCDBdWDGqL6A6SpoaFBqEGiwakxHKOhucHhDQ6ODq5BhIRDg0ODhIKBg4NDkEnlS/Hezvsoei8vnDfcH+fcc899MbgI1MmBXwt3A7Q2TzHAXAzEINevk9K7Fk6CV9KBLtHlxjTmnC/Sh9gaY4oPpdjvksxnYxpzXDKH3wzsLyQT4KoGjhzNdeIA6ztndDaeYmxRQBVLUlGowZN/u0BPMKx9FqVjlKT0Vw22fV7J8FW5xeueHA5FH1blpaHuyeFgFdoCGbwPqjL2drVC23szVgc8SvyLDBRpkqiiYRRGRQEgqm5QDKuagNIxDOOY+y/rsDuVJ4++rJhjsJJZzRIRpfqRJ9o4K14rbuHNObBKNP+KHeC6ua870+HtGUXLH2DNGvv7I2m2LfTe3F0DaPDMNcnSsMLUA397k1ASoyZp8RVmF9wiwhZXIT04ZdwvJ6M8jCokRCcJQHZ8izdFKe9RDOe1BbjjFfbSb94Hz1j+Ocfu+kUOceoYT52KUAxHFjCSwXSkzHn/HVukcJl1zxrgEDZJMphiU6w9N1y/UmMmyzfJKN+s"


## All of them, as {path, name, by, pieces} without the pieces, the last changed first.
static func all() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for file in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if file.ends_with(ENDING):
			var path := DIR.path_join(file)
			var head := _head_of(FileAccess.get_file_as_bytes(path))
			if not head.is_empty():
				found.append({"path": path, "name": head.name, "by": head.by, "changed": FileAccess.get_modified_time(path)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.changed > b.changed if a.changed != b.changed else a.path < b.path)
	return found


## As {name, by, pieces}, or nothing if it can't be read.
static func open(path: String) -> Dictionary:
	return unpack(FileAccess.get_file_as_bytes(path))


## Keeps it, in a new file if the path is empty. Returns the path, or "" if it couldn't.
static func save(path: String, logo: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(DIR)
	if path == "":
		var stem := str(logo.name).to_lower().strip_edges().replace(" ", "_").validate_filename().left(LONGEST_NAME)
		stem = stem if stem else "logo"
		path = DIR.path_join(stem + ENDING)
		var number := 2
		while FileAccess.file_exists(path):
			path = DIR.path_join("%s_%d%s" % [stem, number, ENDING])
			number += 1
	# Written beside it first, so that a crash never leaves half a logo.
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null or not file.store_buffer(pack(logo)):
		return ""
	file.close()
	return path if DirAccess.rename_absolute(path + ".new", path) == OK else ""


## A finished one, for whoever has none yet.
static func sample() -> Dictionary:
	return unpack(Marshalls.base64_to_raw(SAMPLE))


static func delete(path: String) -> void:
	DirAccess.remove_absolute(path)


static func clean_name(text: String) -> String:
	var kept := ""
	for letter in text:
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			kept += letter
	return kept.strip_edges().left(LONGEST_NAME)


## One line that says what it is, and then the pieces.
static func pack(logo: Dictionary) -> PackedByteArray:
	var bytes := PackedByteArray()
	var pieces: Array = logo.pieces.filter(func(piece: Dictionary) -> bool: return LogoShapes.has(piece.shape)).slice(0, MOST)
	bytes.resize(pieces.size() * EACH)
	for i in pieces.size():
		var piece: Dictionary = pieces[i]
		var at := i * EACH
		bytes.encode_u16(at, LogoShapes.NUMBERS.find(piece.shape))
		bytes.encode_s16(at + 2, _tenths(piece.at.x))
		bytes.encode_s16(at + 4, _tenths(piece.at.y))
		bytes.encode_s16(at + 6, _tenths(piece.size.x))
		bytes.encode_s16(at + 8, _tenths(piece.size.y))
		bytes.encode_u16(at + 10, posmod(_tenths(piece.turn), 3600))
		var color: Color = piece.color
		var to: Color = piece.get("to", color)
		for part: Array in [[12, color.r8], [13, color.g8], [14, color.b8], [15, roundi(piece.get("see", 1.0) * 255.0)], [16, to.r8], [17, to.g8], [18, to.b8], [19, int(piece.has("to")) + 2 * int(piece.get("cut", false))]]:
			bytes[at + part[0]] = part[1]
		bytes.encode_u16(at + 20, _tenths(piece.get("line", 0.0)))
		bytes.encode_u16(at + 22, piece.get("group", 0))
		bytes.encode_u16(at + 24, piece.get("pair", 0))
	var head := {"kind": KIND, "name": clean_name(str(logo.name)), "by": str(logo.get("by", "")), "shapes": pieces.size()}
	return (JSON.stringify(head) + "\n").to_utf8_buffer() + bytes.compress(FileAccess.COMPRESSION_DEFLATE)


static func _tenths(number: float) -> int:
	return roundi(number * 10.0)


static func _head_of(bytes: PackedByteArray) -> Dictionary:
	var end := bytes.find(10)
	if bytes.size() > LONGEST or end < 0 or end > 500:
		return {}
	var reader := JSON.new()
	if reader.parse(bytes.slice(0, end).get_string_from_utf8()) != OK:
		return {}
	var head: Variant = reader.data
	if not head is Dictionary or head.get("kind") != KIND or not head.get("shapes") is float or head.shapes < 0 or head.shapes > MOST:
		return {}
	return {"name": clean_name(str(head.get("name", ""))), "by": clean_name(str(head.get("by", ""))), "shapes": int(head.shapes), "end": end + 1}


## The other way round. It may come from anybody, so nothing in it is taken for granted.
static func unpack(all_bytes: PackedByteArray) -> Dictionary:
	var head := _head_of(all_bytes)
	if head.is_empty():
		return {}
	var pieces := []
	if head.shapes > 0:
		var bytes := all_bytes.slice(head.end).decompress(head.shapes * EACH, FileAccess.COMPRESSION_DEFLATE)
		if bytes.size() != head.shapes * EACH:
			return {}
		for at in range(0, bytes.size(), EACH):
			# A shape that only a newer version of the game has is left out.
			if bytes.decode_u16(at) >= LogoShapes.NUMBERS.size():
				continue
			var piece := {"shape": LogoShapes.NUMBERS[bytes.decode_u16(at)], "at": Vector2(bytes.decode_s16(at + 2), bytes.decode_s16(at + 4)) / 10.0, "size": Vector2(bytes.decode_s16(at + 6), bytes.decode_s16(at + 8)) / 10.0, "turn": bytes.decode_u16(at + 10) / 10.0, "color": Color8(bytes[at + 12], bytes[at + 13], bytes[at + 14])}
			if bytes[at + 15] < 255:
				piece.see = bytes[at + 15] / 255.0
			if bytes[at + 19] & 1:
				piece.to = Color8(bytes[at + 16], bytes[at + 17], bytes[at + 18])
			if bytes[at + 19] & 2:
				piece.cut = true
			for more: Array in [["line", bytes.decode_u16(at + 20) / 10.0], ["group", bytes.decode_u16(at + 22)], ["pair", bytes.decode_u16(at + 24)]]:
				if more[1]:
					piece[more[0]] = more[1]
			pieces.append(fit(piece))
	return {"name": head.name, "by": head.by, "pieces": pieces}


## Keeps a piece within what a logo can have.
static func fit(piece: Dictionary) -> Dictionary:
	piece.at = piece.at.clamp(Vector2(-FAR, -FAR), Vector2(FAR, FAR))
	for side in 2:
		var long: float = piece.size[side]
		piece.size[side] = (-1.0 if long < 0.0 else 1.0) * clampf(absf(long), SMALLEST, BIGGEST)
	piece.turn = fposmod(piece.turn, 360.0)
	if piece.has("line"):
		piece.line = clampf(piece.line, 1.0, WIDEST_LINE)
	return piece
