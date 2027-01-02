extends Node
## Notices that the game crashed, and sends its log to the server the next time it starts,
## as a game that has crashed can't send anything any more.
##
## While the game runs it keeps a note open of what is on the screen, and throws that away
## when it closes. A note from before that nobody has open is from a game that never got
## there: it crashed, or it hung and was ended. It comes early under autoload, so that
## nothing is loaded yet if the game has to start again on another graphics driver.

const NOTES := "user://crashes/running"
## What still has to be sent, each named after when it happened.
const WAITING := "user://crashes"
const LOGS := "user://logs"
## Seconds between two looks at what is on the screen.
const EVERY := 5.0
const UPDATE_NOW := preload("res://scripts/update_now.gd")
## Seconds between two looks at whether the graphics card still answers, and how many in a
## row have to fail.
const CARD_EVERY := 1.0
const CARD_TRIES := 3
## Room for a note, in bytes, as it is written over the last one.
const ROOM := 6000
const MOST_WAITING := 10
## Bytes of the beginning and of the end of a long log.
const FIRST_PART := 50000
const LAST_PART := 250000

var _id := "%08x" % (randi() ^ Time.get_ticks_usec())
var _note: FileAccess
var _next := 0.0
var _card_in := CARD_EVERY
var _card_failed := 0
var _link: NetLink


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Stopping it from the editor isn't a crash.
	if OS.has_feature("editor") and not OS.has_environment("AGR_SERVER"):
		set_process(false)
		return
	if UPDATE_NOW.is_asked():
		set_process(false)
		get_tree().root.add_child.call_deferred(UPDATE_NOW.new())
		return
	DirAccess.make_dir_recursive_absolute(NOTES)
	var left: Array[String] = []
	for file in DirAccess.get_files_at(NOTES):
		# Windows doesn't let go of it as long as another game has it open.
		var aside := WAITING.path_join(file)
		if DirAccess.rename_absolute(NOTES.path_join(file), aside) == OK:
			left.append(aside)
	if GraphicsDriver.has_to_change():
		# Before that start puts the logs aside once more.
		left.map(_report)
		left.clear()
		if GraphicsDriver.change():
			set_process(false)
			get_tree().quit()
			return
	if Updater.finish():
		left.map(_report)
		set_process(false)
		get_tree().quit()
		return
	# How the log of this run is found if it comes to that.
	print("SCRAMJET %s, run %s" % [Updater.version(), _id])
	_note = FileAccess.open(NOTES.path_join(_id + ".note"), FileAccess.WRITE)
	_write_down()
	_next = 0.0
	if left:
		var task := WorkerThreadPool.add_task(func() -> void: left.map(_report))
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
	else:
		await get_tree().process_frame
	_send_next()


func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		_write_down()
	_card_in -= delta
	if _card_in <= 0.0:
		_card_in = CARD_EVERY
		RenderingServer.call_on_render_thread(_look_for_card)
	if _link:
		_link.poll(delta)


func _exit_tree() -> void:
	if _note:
		_note = null
		DirAccess.remove_absolute(NOTES.path_join(_id + ".note"))


func _write_down() -> void:
	_next = EVERY
	if not _note:
		return
	var graphics := {}
	# This comes before the settings under autoload.
	if Settings.is_node_ready():
		for option: Array in Settings.PAGES.Graphics:
			graphics[option[0]] = Settings.of(option[0])
	var text := JSON.stringify({"run": _id, "version": Updater.version(), "at": Time.get_datetime_string_from_system(), "after": Time.get_ticks_msec() / 1000,
		"screen": _on_screen(), "driver": RenderingServer.get_current_rendering_driver_name(), "graphics": graphics})
	_note.seek(0)
	_note.store_string(text + " ".repeat(maxi(ROOM - text.to_utf8_buffer().size(), 0)))
	_note.flush()


## On Direct3D 12 the game goes on unseen when the graphics card is lost. So it ends itself
## then, and leaves the note for the next start. On Vulkan it stops there anyway.
func _look_for_card() -> void:
	var device := RenderingServer.get_rendering_device()
	if not device:
		return
	var probe := device.vertex_buffer_create(16)
	if probe.is_valid():
		device.free_rid(probe)
		_card_failed = 0
		return
	_card_failed += 1
	if _card_failed >= CARD_TRIES:
		print("The graphics card is lost, so the game ends here.")
		OS.kill(OS.get_process_id())


func _on_screen() -> String:
	var scene := get_tree().current_scene
	if not scene:
		return "between two screens"
	var what := scene.scene_file_path.get_file().get_basename()
	if what == "race":
		what += " on " + TrackLayout.current_path.get_file().get_basename()
	return what + (", online" if Net.is_on() else "")


## Makes something to send out of a note that was left behind. On another thread, as
## Windows takes its time to say which graphics driver it has.
func _report(path: String) -> void:
	var note: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	DirAccess.remove_absolute(path)
	if not note is Dictionary:
		return
	var at := str(note.at).split("T")
	var lines := ["SCRAMJET %s" % note.version,
		"Stopped at %s on %s, or up to %d seconds later, after running for %d min %d s" % [at[1], at[0], EVERY, int(note.after) / 60, int(note.after) % 60],
		"On the screen: %s" % note.screen,
		"Graphics card: %s, driver %s, on %s" % [RenderingServer.get_video_adapter_name(), " ".join(OS.get_video_adapter_driver_info()), note.driver],
		"System: %s %s, %s" % [OS.get_name(), OS.get_version(), OS.get_processor_name()],
		"Graphics settings: %s" % JSON.stringify(note.graphics),
		"", _log_of(str(note.run))]
	var waiting := Array(DirAccess.get_files_at(WAITING)).map(func(file: String) -> String: return WAITING.path_join(file))
	waiting.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(a) < FileAccess.get_modified_time(b))
	while waiting.size() >= MOST_WAITING:
		DirAccess.remove_absolute(waiting.pop_front())
	var file := FileAccess.open(WAITING.path_join("%s %s.log" % [at[1].replace(":", "."), at[0]]), FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines))


## Godot puts the log of the last run aside when the game starts. Without the name of the
## Windows user, which is in the paths of files.
func _log_of(run: String) -> String:
	for file in DirAccess.get_files_at(LOGS):
		var text := _text_of(LOGS.path_join(file))
		if not text.contains("run " + run):
			continue
		var user := OS.get_environment("USERPROFILE").replace("\\", "/").get_file()
		if user:
			for slash: String in ["/", "\\"]:
				text = text.replacen("Users" + slash + user, "Users" + slash + "...")
		return text
	return "Its log is gone."


static func _text_of(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return ""
	var length := file.get_length()
	if length <= FIRST_PART + LAST_PART:
		return file.get_buffer(length).get_string_from_utf8()
	var first := file.get_buffer(FIRST_PART).get_string_from_utf8()
	file.seek(length - LAST_PART)
	return first + "\n\n[...]\n\n" + file.get_buffer(LAST_PART).get_string_from_utf8()


## One after another. What doesn't get there waits for the next start.
func _send_next() -> void:
	_link = null
	var server := Net.address()
	var files := DirAccess.get_files_at(WAITING)
	if files.is_empty() or not server or not Settings.of("upload"):
		return
	var path := WAITING.path_join(files[0])
	var done := func() -> void:
		DirAccess.remove_absolute(path)
		_send_next()
	_link = NetRelay.new(str(server.get("host", "")), int(server.get("port", 0)))
	_link.posted.connect(done)
	_link.closed.connect(func(why: String) -> void:
		if why == "nonsense":
			done.call()
		else:
			_link = null)
	_link.post_crash(Net.my_name(), files[0].get_basename(), FileAccess.get_file_as_bytes(path))
