class_name DriverLines
## What the drivers say in the career, from data/driver_lines.json. Its own text says when
## each line is for.

const FILE := "res://data/driver_lines.json"

static var _all := {}


## One of a driver's lines for a moment, or nothing if there is none. A driver with several
## doesn't say the same one twice in a row.
static func of(racer: String, moment: String) -> String:
	if _all.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		_all = data if data is Dictionary else {"": {}}
	var said = _all.get(racer, {}).get(moment, "")
	if said is Array:
		if said.is_empty():
			return ""
		var line: String = said.pop_at(randi() % maxi(said.size() - 1, 1))
		# The last one said waits at the back.
		said.append(line)
		return line
	return str(said)
