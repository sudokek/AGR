extends Node
## Plays the music. A race has one fast song that goes round and round, and the next race
## another. Everywhere else the calmer ones play one after another, never the same one
## twice in a row. On a server everybody hears what the host hears. Autoloaded as Music. To
## move a song to the other list, move its line.

## The name of a song that begins.
signal started(title: String, artist: String)

const FOLDER := "res://assets/music"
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
	var songs: Array = LISTS[_list]
	var song: Array = songs[posmod(songs.find(_song) + by, songs.size())]
	_start(song, song[2])


## What the song is called that plays.
func title() -> String:
	return _song[1] if _song else ""


## The file of the song that comes next in a list.
func next_in(list: String) -> String:
	_fill(list)
	return _coming[list][0][0]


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
		var songs: Array = LISTS[list].duplicate()
		songs.shuffle()
		if songs[0] == _song:
			songs.append(songs.pop_front())
		_coming[list] = songs


static func _find(list: String, file: String) -> Array:
	for song: Array in LISTS.get(list, []):
		if song[0] == file:
			return song
	return []


# --- On a server ---

## Whether the player hears what the host hears.
func _follows() -> bool:
	return Net.is_on() and not Net.is_host()


## What the others need to know to play along: which song, and the second it is at.
func now() -> Dictionary:
	return {"list": _list, "file": _song[0], "at": _place()} if _song else {}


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
	var path := _path(song)
	var waiting := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	_player.stream = ResourceLoader.load_threaded_get(path) if waiting else load(path)
	if song.size() > 5:
		_player.stream.loop = true
		_player.stream.loop_offset = song[5]
	_player.play(from)
	if is_new:
		started.emit(song[1], song[4])
	# The one after it is read in good time, so that a race never waits for it.
	if _coming.has(_list):
		_coming[_list].erase(song)
	_fill(_list)
	ResourceLoader.load_threaded_request(_path(_coming[_list][0]))


func _path(song: Array) -> String:
	return FOLDER.path_join(song[0])


func _process(delta: float) -> void:
	_quieter = move_toward(_quieter, PAUSED if get_tree().paused else 0.0, delta * 30.0)
	if _player:
		_player.volume_db = LEVEL + _song[3] + _quieter
