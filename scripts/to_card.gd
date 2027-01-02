class_name ToCard
## Sends what a map is made of to the graphics card, a little in each frame. Maps are built on
## other threads while a menu shows, but only the main thread can hand their models over. When
## many come at once the picture stops for it, so the thread that builds them waits here
## until there is room again. While a loading screen shows nobody waits.

## Bytes in one frame, while a menu shows.
const ROOM := 600000
## What each one costs besides its size, as if it were so many bytes more.
const EACH := 40000

static var _lock := Mutex.new()
static var _room := ROOM
static var _gentle := false
## The models whose faces are being read right now, by their number.
static var _read := {}


## Whether to spread it over many frames.
static func be_gentle(yes: bool) -> void:
	_lock.lock()
	_gentle = yes
	_lock.unlock()


## A new frame has begun. Something larger than a frame's share takes up the next ones too.
static func next_frame() -> void:
	_lock.lock()
	_room = mini(_room + ROOM, ROOM)
	_lock.unlock()


## Call this after handing over a model of this size, from the thread that made it.
static func sent(bytes: int) -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		return
	_lock.lock()
	_room -= bytes + EACH
	_lock.unlock()
	while true:
		_lock.lock()
		var go := not _gentle or _room > 0
		_lock.unlock()
		if go:
			return
		OS.delay_usec(500)


## The same for a model that was just made from these arrays.
static func sent_arrays(arrays: Array) -> void:
	sent((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 36)


## The corners of all triangles of a model, like Mesh.get_faces(), which must never run on two threads
## at once for the same model: the second one then gets half of them or takes the whole game down.
## Maps and the things on them are built side by side from the same models, so they all ask here.
static func faces_of(mesh: Mesh) -> PackedVector3Array:
	var id := mesh.get_instance_id()
	while true:
		_lock.lock()
		var mine := not _read.has(id)
		if mine:
			_read[id] = true
		_lock.unlock()
		if mine:
			break
		# The thread that reads it may be waiting for the main one to fetch it from the graphics card.
		if OS.get_thread_caller_id() == OS.get_main_thread_id():
			RenderingServer.force_sync()
		OS.delay_usec(200)
	var faces := mesh.get_faces()
	_lock.lock()
	_read.erase(id)
	_lock.unlock()
	return faces


## Does these one after another: all at once, or one in each frame so that the picture never
## stops for it. False if whoever waits for it went away meanwhile.
static func one_by_one(node: Node, steps: Array[Callable], slowly: bool) -> bool:
	for step in steps:
		await step.call()
		if slowly:
			if not node.is_inside_tree():
				return false
			await node.get_tree().process_frame
	return true


## Places all copies of a mesh in one go. One at a time, each of them is an order of its own
## for the main thread, and a map has thousands. `colors` and `custom` may be left out.
static func place(node: MultiMeshInstance3D, mesh: Mesh, spots: Array, colors := [], custom := []) -> void:
	var multi := MultiMesh.new()
	multi.mesh = mesh
	# With it on, all of them are fetched back from the graphics card when the node comes into
	# the scene, and everything waits for that.
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh = multi
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not colors.is_empty()
	multi.use_custom_data = not custom.is_empty()
	multi.instance_count = spots.size()
	if spots.is_empty():
		return
	var each := 12 + (4 if multi.use_colors else 0) + (4 if multi.use_custom_data else 0)
	var all := PackedFloat32Array()
	all.resize(spots.size() * each)
	var at := 0
	for i in spots.size():
		var spot: Transform3D = spots[i]
		var x := spot.basis.x
		var y := spot.basis.y
		var z := spot.basis.z
		var o := spot.origin
		all[at] = x.x
		all[at + 1] = y.x
		all[at + 2] = z.x
		all[at + 3] = o.x
		all[at + 4] = x.y
		all[at + 5] = y.y
		all[at + 6] = z.y
		all[at + 7] = o.y
		all[at + 8] = x.z
		all[at + 9] = y.z
		all[at + 10] = z.z
		all[at + 11] = o.z
		at += 12
		for list: Array in [colors, custom]:
			if not list.is_empty():
				var color: Color = list[i]
				all[at] = color.r
				all[at + 1] = color.g
				all[at + 2] = color.b
				all[at + 3] = color.a
				at += 4
	multi.buffer = all
	sent(all.size() * 4)
