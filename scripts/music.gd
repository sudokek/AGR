extends Node
## Plays the music. A race has one fast song that goes round and round, and the next race
## another. Everywhere else the calmer ones play one after another. Autoloaded as Music. To move a song to the
## other list, move its line.

## The name of a song that begins.
signal started(title: String, artist: String)

const FOLDER := "res://assets/music"
const NATURE := "Of Far Different Nature"
const REPHIX := "Rephix"
const ANTENNAE := "Red Antennae"
## The licenses ask for this, so it has to stay where players can see it.
const CREDIT := "Music by Of Far Different Nature (fardifferent.bandcamp.com) and Rephix (rephix.itch.io), CC BY 4.0, and by Red Antennae"
## By list, each song: its file, its name, the second it starts from, the dB that make it
## as loud as the others, and who made it. The ones for races have one more: the second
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

var _list := ""
var _song := []
var _player: AudioStreamPlayer
var _quieter := 0.0
## By list: the songs still to come, and the one it was left at and where.
var _coming := {}
var _left := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


## Changes over to a list. It goes on where it was left, or with a new song.
func play(list: String, new_song := false) -> void:
	if list == _list and not new_song:
		return
	if _player:
		_left[_list] = [_song, _player.get_playback_position()]
	_list = list
	if new_song or not _left.has(list):
		_next()
	else:
		_start(_left[list][0], _left[list][1])


func _next() -> void:
	_fill()
	var song: Array = _coming[_list].pop_front()
	_start(song, song[2])


## Every song has its turn before any comes round again.
func _fill() -> void:
	if _coming.get(_list, []).is_empty():
		var songs: Array = LISTS[_list].duplicate()
		songs.shuffle()
		if songs[0] == _song:
			songs.append(songs.pop_front())
		_coming[_list] = songs


func _start(song: Array, from: float) -> void:
	if _player:
		var old := _player
		old.finished.disconnect(_next)
		var fade := old.create_tween()
		fade.tween_property(old, "volume_db", -50.0, FADE)
		fade.tween_callback(old.queue_free)
	_song = song
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.volume_db = LEVEL + _song[3] + _quieter
	_player.finished.connect(_next)
	add_child(_player)
	var path := _path(song)
	var waiting := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	_player.stream = ResourceLoader.load_threaded_get(path) if waiting else load(path)
	if song.size() > 5:
		_player.stream.loop = true
		_player.stream.loop_offset = song[5]
	_player.play(from)
	started.emit(song[1], song[4])
	# The one after it is read in good time, so that a race never waits for it.
	_fill()
	ResourceLoader.load_threaded_request(_path(_coming[_list][0]))


func _path(song: Array) -> String:
	return FOLDER.path_join(song[0])


func _process(delta: float) -> void:
	_quieter = move_toward(_quieter, PAUSED if get_tree().paused else 0.0, delta * 30.0)
	if _player:
		_player.volume_db = LEVEL + _song[3] + _quieter
