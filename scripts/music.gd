extends Node
## Plays the music. A race has one fast song that goes round and round, and the next race
## another. Everywhere else the calmer ones play one after another, never the same one
## twice in a row. Songs that the player put in the music folder next to the game play along
## with them. On a server everybody hears what the host hears, and then the host's own are
## left out, unless the host turns Sync music off. Autoloaded as Music. To move a song to the other list, move its line.

## The name of a song that begins.
signal started(title: String, artist: String)

const FOLDER := "res://assets/music"
## Has a folder for each list, for the player's own songs.
const OWN := "res://music"
const KINDS: Array[String] = ["mp3", "ogg", "wav"]
const NATURE := "Of Far Different Nature"
const REPHIX := "Rephix"
const ANTENNAE := "Red Antennae"
## By list, each song: its file, its name, the second it starts from, the dB that make it
## as loud as the others, and who made it (their licenses ask for the credit in docs/Credits.txt). The ones for races have one more: the second
## they go back to at their end, exactly on a beat, so that they go on without a gap. They
## start a little before that, to get going right at GO.
const LISTS := {
	"race": [
		["another_step_back.ogg", "Another Step Back", 7.9, -0.3, NATURE, 11.361],
		["klock_theory.ogg", "Klock Theory", 12.5, -1.4, REPHIX, 2.215],
		["overklocked.ogg", "OverKlocked", 14.8, 0.4, REPHIX, 18.332],
		["red_antennae/cloud_ride.ogg", "Cloud Ride", 17.8, 2.4, ANTENNAE, 21.333],
		["red_antennae/tree.ogg", "Tree", 19.6, 2.7, ANTENNAE, 23.133],
		["red_antennae/adrenaline_hillbilly.ogg", "Adrenaline Hillbilly", 7.9, 4.4, ANTENNAE, 11.429],
	],
	"menu": [
		["jellyfish.mp3", "Jellyfish", 0.0, 1.5, NATURE], ["control.mp3", "Control", 0.0, 0.3, NATURE],
		["temples.mp3", "Temples", 0.0, -0.3, NATURE], ["evolution.mp3", "Evolution", 0.0, 0.6, NATURE],
	],
}
## dB. How loud it plays with the slider at 100%, and how much less while paused.
const LEVEL := -10.0
const PAUSED := -9.0
## Seconds for one song to give way to another.
const FADE := 0.8
## Seconds that the player's song may be off the host's before it is put right.
const OFF := 0.12
## Seconds that word from the host counts, and that a song that is over waits for it.
const HEARD := 10.0
const WAIT := 3.0
## Seconds between two skips, for somebody who holds the button.
const SKIP := 0.25

var _list := ""
var _song := []
var _player: AudioStreamPlayer
var _quieter := 0.0
## By list: the songs still to come, and the one it was left at and where.
var _coming := {}
var _left := {}
## What the host plays: {list, song, at, when}. `at` is the second it was at, `when` on
## this computer's clock.
var _host := {}
## Whether it was off the last time too. A single late message doesn't count.
var _was_off := true
var _skipped := 0
## One of the player's own songs that is read ahead: its file, the task, and what came out.
var _ahead := {}
## Those that can't be played.
var _bad := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


## Changes over to a list, with a new song, or the one in this file if there is one. Only
## the track editor and its test laps go on where they were left.
func play(list: String, new_song := false, file := "") -> void:
	if list == _list and not new_song:
		return
	if _player:
		_left[_list] = [_song, _player.get_playback_position()]
	_list = list
	var wanted := _find(list, file)
	if _follows() and _host_now() >= 0.0:
		_start(_host.song, _host_now())
	elif wanted:
		_start(wanted, wanted[2])
	elif new_song or not _left.has(list) or not TrackLayout.from_editor:
		_next()
	else:
		_start(_left[list][0], _left[list][1])


## The next song of the list, or the one before.
func skip(by: int) -> void:
	if not _song or Time.get_ticks_msec() - _skipped < SKIP * 1000.0:
		return
	_skipped = Time.get_ticks_msec()
	var songs := _songs(_list)
	var song: Array = songs[posmod(songs.find(_song) + by, songs.size())]
	_start(song, song[2])


## What the song is called that plays.
func title() -> String:
	return _song[1] if _song else ""


## The file of the song that comes next in a list, for the others on a server. Nothing if
## it is one of the player's own, as they don't have that.
func next_in(list: String) -> String:
	_fill(list)
	return "" if _is_own(_coming[list][0]) else _coming[list][0][0]


## The songs of a list, those that the player put in the music folder included. They have
## the whole path for a file, and in a race they go round from the start.
func _songs(list: String) -> Array:
	var songs: Array = LISTS[list].duplicate()
	var folder := DataPack.on_disk(OWN.path_join(list))
	if not _leads() and DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.get_extension().to_lower() in KINDS and not _bad.has(folder.path_join(file)):
				var song := [folder.path_join(file), file.get_basename().left(30), 0.0, 0.0, ""]
				songs.append(song + [0.0] if list == "race" else song)
	return songs


## Whether the others hear what plays here, so that it has to be a song everybody has.
func _leads() -> bool:
	return Net.is_on() and Net.music_from() == Net.me


## Who hears whom has changed.
func look_again() -> void:
	_coming.clear()
	if _leads() and _song and _is_own(_song):
		_next()


static func _is_own(song: Array) -> bool:
	return song[0].is_absolute_path()


func _next() -> void:
	_fill(_list)
	var song: Array = _coming[_list][0]
	_start(song, song[2])


## A song is over. On a server the host says what comes next.
func _on_finished() -> void:
	if _follows():
		var over := _player
		await get_tree().create_timer(WAIT).timeout
		if _player != over:
			return
	_next()


## Every song has its turn before any comes round again.
func _fill(list: String) -> void:
	if _coming.get(list, []).is_empty():
		var songs := _songs(list)
		songs.shuffle()
		if songs[0] == _song:
			songs.append(songs.pop_front())
		_coming[list] = songs


## What the game's own song in this file is called. Nothing if there is none.
static func name_of(list: String, file: String) -> String:
	var song := _find(list, file)
	return song[1] if song else ""


static func _find(list: String, file: String) -> Array:
	for song: Array in LISTS.get(list, []):
		if song[0] == file:
			return song
	return []


# --- On a server ---

## Whether the player hears what the host hears.
func _follows() -> bool:
	return Net.hears_others()


## What the others need to know to play along: which song, and the second it is at.
func now() -> Dictionary:
	return {"list": _list, "file": "" if _is_own(_song) else _song[0], "at": _place()} if _song else {}


## Word from the host. `at` is the second its song is at by now.
func follow(list: String, file: String, at: float) -> void:
	_host = {"list": list, "song": _find(list, file), "at": at, "when": Time.get_ticks_msec()}
	var there := _host_now()
	if not _player or there < 0.0:
		return
	if _song != _host.song:
		_start(_host.song, there)
		return
	var off := absf(_between(_place(), there)) > OFF
	if off and _was_off:
		_start(_song, there)
	_was_off = off


## The second the host's song is at, or -1 if there is no telling, or it is in another list.
func _host_now() -> float:
	var waited: float = (Time.get_ticks_msec() - _host.get("when", 0)) / 1000.0
	if not _host.get("song") or _host.list != _list or waited > HEARD:
		return -1.0
	var at: float = maxf(_host.at + waited, 0.0)
	if _host.song != _song or _song.size() < 6:
		return at
	var length := _player.stream.get_length()
	return at if at < length else _song[5] + fmod(at - _song[5], length - _song[5])


func _place() -> float:
	return _player.get_playback_position() + AudioServer.get_time_since_last_mix()


## Seconds from one place in the song to another. One that goes round has a short way
## across its end too.
func _between(one: float, other: float) -> float:
	if _song.size() < 6 or one < _song[5] or other < _song[5]:
		return other - one
	var round_trip: float = _player.stream.get_length() - _song[5]
	return fposmod(other - one + round_trip / 2.0, round_trip) - round_trip / 2.0


func _start(song: Array, from: float) -> void:
	var stream := _read(song)
	if stream == null:
		_bad[song[0]] = true
		for list: String in _coming:
			_coming[list].erase(song)
		_next()
		return
	var is_new := song != _song
	if _player:
		var old := _player
		old.finished.disconnect(_on_finished)
		var fade := old.create_tween()
		fade.tween_property(old, "volume_db", -50.0, FADE)
		fade.tween_callback(old.queue_free)
	_song = song
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.volume_db = LEVEL + _song[3] + _quieter
	_player.finished.connect(_on_finished)
	# The first word from the host counts at once.
	_was_off = true
	add_child(_player)
	_player.stream = stream
	if song.size() > 5 and stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif song.size() > 5:
		stream.loop = true
		stream.loop_offset = song[5]
	_player.play(from)
	if is_new:
		started.emit(song[1], song[4])
	# The one after it is read in good time, so that a race never waits for it.
	if _coming.has(_list):
		_coming[_list].erase(song)
	_fill(_list)
	_read_ahead(_coming[_list][0])


func _read_ahead(song: Array) -> void:
	if not _is_own(song):
		ResourceLoader.load_threaded_request(FOLDER.path_join(song[0]))
	elif _ahead.get("file") != song[0]:
		_drop_ahead()
		var next := {"file": song[0], "stream": null}
		next.task = WorkerThreadPool.add_task(func() -> void: next.stream = _open(song[0]))
		_ahead = next


func _drop_ahead() -> void:
	if _ahead:
		WorkerThreadPool.wait_for_task_completion(_ahead.task)
	_ahead = {}


func _exit_tree() -> void:
	_drop_ahead()


func _read(song: Array) -> AudioStream:
	if _is_own(song):
		if _ahead.get("file") != song[0]:
			return _open(song[0])
		var next := _ahead
		_drop_ahead()
		return next.stream
	var path := FOLDER.path_join(song[0])
	var waiting := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	return ResourceLoader.load_threaded_get(path) if waiting else load(path)


## One of the player's own songs, or null if it can't be played.
static func _open(path: String) -> AudioStream:
	var stream: AudioStream
	match path.get_extension().to_lower():
		"mp3": stream = AudioStreamMP3.load_from_file(path)
		"ogg": stream = AudioStreamOggVorbis.load_from_file(path)
		"wav": stream = AudioStreamWAV.load_from_file(path)
	return stream if stream and stream.get_length() > 0.0 else null


func _process(delta: float) -> void:
	_quieter = move_toward(_quieter, PAUSED if get_tree().paused else 0.0, delta * 30.0)
	if _player:
		_player.volume_db = LEVEL + _song[3] + _quieter
