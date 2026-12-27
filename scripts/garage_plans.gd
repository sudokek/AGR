class_name GaragePlans
## The courses of the maps as thin lines from above, in a square from 0 to 1. Worked out on
## another thread, as each takes a moment.

static var _kept := {}
static var _lock := Mutex.new()


## A map's course by the path of its file, or nothing while it isn't worked out yet.
static func of(path: String) -> PackedVector2Array:
	_lock.lock()
	var found: PackedVector2Array = _kept.get(path, PackedVector2Array())
	_lock.unlock()
	return found


## Works these out in the background, and calls `done` with the path after each.
static func prepare(paths: Array, done: Callable) -> void:
	WorkerThreadPool.add_task(func() -> void:
		for path: String in paths:
			if of(path).is_empty():
				_work_out(path)
			done.call_deferred(path), false, "Courses for the garage")


static func _work_out(path: String) -> void:
	var lap := TrackLayout.load_file(path)
	var line := PackedVector2Array()
	for i in 121:
		var spot := lap.point(fposmod(lap.length * i / 120.0, lap.length - 0.01), 0.0, 0.0)
		line.append(Vector2(spot.x, spot.z))
	var area := Rect2(line[0], Vector2.ZERO)
	for spot in line:
		area = area.expand(spot)
	var wide := maxf(area.size.x, area.size.y)
	for i in line.size():
		line[i] = (line[i] - area.get_center()) / wide + Vector2(0.5, 0.5)
	_lock.lock()
	_kept[path] = line
	_lock.unlock()
