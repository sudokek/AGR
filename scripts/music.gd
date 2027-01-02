extends Node
## Plays the music. A race has one fast song that goes round and round, and the next race
## another. Everywhere else the calmer ones play, one after another, never the same one twice
## in a row, and a song goes on from the menu into the garage and back. Songs that the player
## put in the music folder next to the game play along with them. On a server everybody hears
## what the host hears, and then the host's own are left out, unless the host turns Sync music
## off. Autoloaded as Music. To move a song to another list, move its line.

## The name of a song that begins.
signal started(title: String, artist: String)
## The player of the track editor was paused or goes on, or has nothing left to play.
signal held

const FOLDER := "res://assets/music"
## Has a folder for each list, for the player's own songs.
const OWN := "res://music"
const KINDS: Array[String] = ["mp3", "ogg", "wav"]
const NATURE := "Of Far Different Nature"
const REPHIX := "Rephix"
const ANTENNAE := "Red Antennae"
const SMITH := "Mettlesmith"
## The easier maps of the game get the brighter songs, the harder ones the darker ones, which
## begins at this difficulty. A map without one gets any.
const LIGHT := "light"
const DARK := "dark"
const DARK_FROM := 5.8
## Those the races used to have, which only the track editor plays. They were made to go round, so
## they have no end of their own.
const OLD := [
	["another_step_back.ogg", "Another Step Back", 0.0, -0.3, NATURE], ["klock_theory.ogg", "Klock Theory", 0.0, -1.4, REPHIX],
	["overklocked.ogg", "OverKlocked", 0.0, 0.4, REPHIX], ["red_antennae/cloud_ride.ogg", "Cloud Ride", 0.0, 2.4, ANTENNAE],
	["red_antennae/tree.ogg", "Tree", 0.0, 2.7, ANTENNAE], ["red_antennae/adrenaline_hillbilly.ogg", "Adrenaline Hillbilly", 0.0, 4.4, ANTENNAE],
]
## The calm ones that came with the first versions, for every menu and the track editor too.
const OLD_CALM := [
	["jellyfish.mp3", "Jellyfish", 0.0, 1.5, NATURE], ["control.mp3", "Control", 0.0, 0.3, NATURE],
	["temples.mp3", "Temples", 0.0, -0.3, NATURE], ["evolution.mp3", "Evolution", 0.0, 0.6, NATURE],
]
## What the main menu, the garages, the career and the lobby all play most.
const CALM := [
	["race_tracks/celadon.ogg", "Celadon", 0.0, 8.7, SMITH], ["race_tracks/lavender.ogg", "Lavender", 0.0, 8.7, SMITH],
	["race_tracks/onyx.ogg", "Onyx", 0.0, 8.7, SMITH], ["race_tracks/turquoise.ogg", "Turquoise", 0.0, 8.7, SMITH],
]
## The race songs from start to end, for the main menu.
const FULL := [
	["race_tracks/azure_full.ogg", "Azure", 0.0, 8.7, SMITH], ["race_tracks/carmine_full.ogg", "Carmine", 0.0, 8.7, SMITH],
	["race_tracks/cerulean_full.ogg", "Cerulean", 0.0, 8.7, SMITH], ["race_tracks/cinnabar_full.ogg", "Cinnabar", 0.0, 8.7, SMITH],
	["race_tracks/indigo_full.ogg", "Indigo", 0.0, 8.7, SMITH], ["race_tracks/obsidian_full.ogg", "Obsidian", 0.0, 8.7, SMITH],
	["race_tracks/ochre_full.ogg", "Ochre", 0.0, 8.7, SMITH], ["race_tracks/periwinkle_full.ogg", "Periwinkle", 0.0, 8.7, SMITH],
	["race_tracks/sable_full.ogg", "Sable", 0.0, 8.7, SMITH], ["race_tracks/ultramarine_full.ogg", "Ultramarine", 0.0, 8.7, SMITH],
	["race_tracks/umber_full.ogg", "Umber", 0.0, 8.7, SMITH], ["race_tracks/vermillion_full.ogg", "Vermillion", 0.0, 8.7, SMITH],
	["race_tracks/viridian_full.ogg", "Viridian", 0.0, 8.7, SMITH],
]
## How often each kind comes up outside of races, set against the others, and how often the
## player's own songs do. Then how many songs are drawn at a time, and how many others play
## before one may come round again.
## In the track editor each song has the same chance.
const SHARES := [[CALM, 60.0], [FULL, 30.0], [OLD_CALM, 20.0]]
const OWN_SHARE := 28.0
const DRAWN := 2
const APART := 3
## The songs that suit building a ship in the arcade and the campaign. They come up more there: with
## this chance when the player comes in and whenever songs are drawn, and with no fewer others in between.
const ARCADE := "race_tracks/lavender.ogg"
const CAMPAIGN := "race_tracks/celadon.ogg"
const FAVORED := 0.5
const FAVORED_APART := 2
## What every menu plays.
const MENUS := CALM + FULL + OLD_CALM
## By list, each song: its file, its name, the second it starts from, the dB that make it
## as loud as the others, and who made it (their licenses ask for the credit in docs/Credits.txt). The ones for races have one more: the second
## they go back to at their end, exactly on a beat, so that they go on without a gap. They
## start a little before that, to get going right at GO. Then the seconds one bar takes, and
## the file with the harder part, for the final lap, the same of its bars, its ending,
## and which half of the maps it is for.
const LISTS := {
	"race": [
		["race_tracks/azure.ogg", "Azure", 6.61, 8.7, SMITH, 10.105, 1.26316, "race_tracks/azure_b.ogg", 1.26316, "race_tracks/azure_end.ogg", LIGHT],
		["race_tracks/carmine.ogg", "Carmine", 9.65, 8.7, SMITH, 13.151, 1.64383, "race_tracks/carmine_b.ogg", 1.64384, "race_tracks/carmine_end.ogg", LIGHT],
		["race_tracks/cerulean.ogg", "Cerulean", 3.61, 8.7, SMITH, 7.111, 1.77778, "race_tracks/cerulean_b.ogg", 1.77778, "race_tracks/cerulean_end.ogg", LIGHT],
		["race_tracks/cinnabar.ogg", "Cinnabar", 8.35, 8.7, SMITH, 11.852, 1.48148, "race_tracks/cinnabar_b.ogg", 1.48148, "race_tracks/cinnabar_end.ogg", DARK],
		["race_tracks/indigo.ogg", "Indigo", 5.23, 8.7, SMITH, 8.727, 1.09091, "race_tracks/indigo_b.ogg", 1.09091, "race_tracks/indigo_end.ogg", LIGHT],
		["race_tracks/obsidian.ogg", "Obsidian", 11.27, 8.7, SMITH, 14.769, 1.84615, "race_tracks/obsidian_b.ogg", 1.84615, "race_tracks/obsidian_end.ogg", DARK],
		["race_tracks/ochre.ogg", "Ochre", 6.66, 8.7, SMITH, 10.159, 1.26984, "race_tracks/ochre_b.ogg", 1.26984, "race_tracks/ochre_end.ogg", LIGHT],
		["race_tracks/periwinkle.ogg", "Periwinkle", 9.30, 8.7, SMITH, 12.800, 1.60000, "race_tracks/periwinkle_b.ogg", 1.50000, "race_tracks/periwinkle_end.ogg", LIGHT],
		["race_tracks/sable.ogg", "Sable", 7.47, 8.7, SMITH, 10.971, 1.37143, "race_tracks/sable_b.ogg", 1.36364, "race_tracks/sable_end.ogg", DARK],
		["race_tracks/ultramarine.ogg", "Ultramarine", 7.66, 8.7, SMITH, 11.163, 1.39535, "race_tracks/ultramarine_b.ogg", 1.39535, "race_tracks/ultramarine_end.ogg", LIGHT],
		["race_tracks/umber.ogg", "Umber", 11.86, 8.7, SMITH, 15.360, 1.92000, "race_tracks/umber_b.ogg", 1.92000, "race_tracks/umber_end.ogg", DARK],
		["race_tracks/vermillion.ogg", "Vermillion", 9.74, 8.7, SMITH, 13.241, 1.65517, "race_tracks/vermillion_b.ogg", 1.65517, "race_tracks/vermillion_end.ogg", DARK],
		["race_tracks/viridian.ogg", "Viridian", 7.53, 8.7, SMITH, 11.034, 1.37931, "race_tracks/viridian_b.ogg", 1.37931, "race_tracks/viridian_end.ogg", DARK],
	],
	"garage": MENUS,
	"menu": MENUS,
	"editor": FULL + OLD_CALM + OLD,
}
## Part of a song that can go round for as long as something isn't ready: a file with just that
## part, as loud from its start to its end, whose end fades into its start, then the seconds of
## the song that it is, how long the song and it take to change over (s), a beat, and how long a bar is.
const ROUNDS := {"race_tracks/viridian_full.ogg": ["race_tracks/viridian_wait.wav", 2.06897, 4.82759, 0.34483, 1.37931]}
## Over the line the race song is cut off, and this plays instead: its intro once, which takes so
## many seconds, then the rest round and round, until the race is left. Then the dB, as above.
const FINISH_INTRO := 5.639093
const FINISH := ["race_tracks/race_finish.wav", FINISH_INTRO, 8.7]
## dB. How loud it plays with the slider at 100%, and how much less while paused.
const LEVEL := -10.0
const PAUSED := -9.0
## Seconds for one song to give way to another.
const FADE := 0.8
## The old ones fade out in this many seconds.
const FADES_OUT := 6.0
## A race song's harder part takes over on the first beat of a pair of bars, or on any beat if
## it has to be soon, and its ending on that of the next bar. They are started this many
## seconds early, so that their first note lands on that beat, and come up in this many.
const LEAD := 0.12
const CROSS := 0.03
## Seconds after which nobody waits any longer for a song to come to its end.
const PATIENCE := 3.0
## The seconds before GO! in which the intro comes up behind the ending of the last try.
const BACK_IN := [1.5, 0.5]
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
## The song's harder part and its ending, whether it is the final lap (see reach), the seconds
## until the newer of the two takes over, and how much of each there is by now. The main part
## goes on unheard, so that the players on a server stay together. So it does under the finish.
var _harder: AudioStreamPlayer
var _ending: AudioStreamPlayer
var _finish: AudioStreamPlayer
var _is_final := false
var _soon := false
var _until := 0.0
var _taken := 0.0
var _ended := 0.0
## The list that plays once the race song has come to its end, and the seconds it waited.
var _after := ""
var _waited := 0.0
## Whether the ending of the last try plays over the intro of the next.
var _is_back := false
## By list: the songs still to come, and the one it was left at and where.
var _coming := {}
## Which half of the maps the race now is on.
var _half := ""
var _left := {}
## The song that suits the place the player is in, if one does.
var _favorite := ""
## The last songs outside of races, the newest one at the end.
var _lately := []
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
## Plays one of ROUNDS, how much of it is heard instead of the song, whether the song is to go on,
## and whether it does.
var _round: AudioStreamPlayer
var _rounds := 0.0
var _moves_on := false
var _moved_on := false
## Whether it was paused in the track editor.
var _held := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


## Changes over to a list, with a new song, or the one in this file if there is one. Only
## the track editor and its test laps go on where they were left. A race song that is under
## way comes to its end first. `favorite` is the song that suits the place the player is in.
func play(list: String, new_song := false, file := "", favorite := "") -> void:
	var is_elsewhere := favorite != _favorite
	_favorite = favorite
	if list == "race":
		_after = ""
		_drop_parts()
	elif _finish:
		_drop_parts()
		_go_on(list)
		return
	elif _after or _list == "race" and _is_under_way():
		_waited = 0.0 if not _after else _waited
		_after = list
		return
	if list == _list and not new_song:
		if is_elsewhere and _is_favored():
			_start(_find(list, _favorite), 0.0)
		return
	if _player:
		_left[_list] = [_song, _player.get_playback_position()]
	var goes_on := _list != "race" and list != "race" and _player != null and _song in _heard(list)
	_list = list
	var wanted := _find(list, file)
	# Every time the music starts it is drawn again.
	if list != "race" and not goes_on:
		_coming.erase(list)
	if goes_on and not _follows():
		_fill(list)
		if is_elsewhere and _is_favored():
			_start(_find(list, _favorite), 0.0)
	elif _follows() and _host_now() >= 0.0:
		_start(_host.song, _host_now())
	elif wanted:
		_start(wanted, wanted[2])
	elif new_song or not _left.has(list) or not TrackLayout.from_editor:
		_next()
	else:
		_start(_left[list][0], _left[list][1])


## When the first beat of a race song is, and how long one of its bars (s).
func beat_of(file: String) -> Vector2:
	var song := _find("race", file)
	return Vector2(song[5], song[6]) if song else Vector2(11.0, 1.4)


## The second this song is at, or -1 if it isn't the one that plays.
func at(file: String) -> float:
	if lingers() and _song[0] == file:
		return ROUNDS[file][1] + _round.get_playback_position()
	return _place() if _player and _player.playing and _song and _song[0] == file else -1.0


## The song stays in its part that can go round, until move_on.
func linger(file: String) -> void:
	if _round or not ROUNDS.has(file) or at(file) < 0.0:
		return
	var part: Array = ROUNDS[file]
	var stream := load(FOLDER.path_join(part[0])) as AudioStreamWAV
	if stream == null:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_round = AudioStreamPlayer.new()
	_round.bus = "Music"
	_round.stream = stream
	_round.volume_db = -80.0
	add_child(_round)
	_round.play(fposmod(_player.get_playback_position() - part[1], part[2] - part[1]))


func lingers() -> bool:
	return _round != null and not _moved_on


## The song goes on, from the same place in the last bar of that part, so that it stays in time.
func move_on() -> void:
	_moves_on = _round != null


## From the song to its part that goes round, and back.
func _mix_round(delta: float) -> void:
	if _round == null:
		return
	var part: Array = ROUNDS[_song[0]]
	if _moves_on and not _moved_on:
		_moved_on = true
		_player.play(part[2] - part[4] + fposmod(_round.get_playback_position(), part[4]))
	_rounds = move_toward(_rounds, 0.0 if _moved_on else 1.0, delta / part[3])
	# Both are as loud together as each of them alone.
	_round.volume_db = LEVEL + _song[3] + _quieter + linear_to_db(maxf(sin(_rounds * PI * 0.5), 0.0001))
	if _moved_on and _rounds <= 0.0:
		_drop_round()
	elif not _moved_on and _rounds >= 1.0 and _player.playing:
		_player.stop()


func _drop_round() -> void:
	if _round:
		_round.queue_free()
	_round = null
	_rounds = 0.0
	_moves_on = false
	_moved_on = false


## The race is in its final lap, where the song's harder part takes over. `soon` is for what
## the player does themselves: it doesn't wait for its first beat then. It comes in on the very
## next one, as far into its bars as the song is.
func reach(soon := false) -> void:
	_is_final = true
	_soon = _soon or soon


## The player is over the line, and it is heard at once: the song is cut off, wherever it is.
func finish() -> void:
	var path := FOLDER.path_join(FINISH[0])
	if _finish or _after or _list != "race" or TrackLayout.from_editor or not ResourceLoader.exists(path):
		return
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = roundi(FINISH[1] * stream.mix_rate)
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_ended = 1.0
	_finish = AudioStreamPlayer.new()
	_finish.bus = "Music"
	_finish.stream = stream
	_finish.volume_db = LEVEL + FINISH[2] + _quieter
	add_child(_finish)
	_finish.play()


## Whether a race song is past its intro, in a race of the game.
func _is_under_way() -> bool:
	return _song.size() > 9 and _player != null and _player.get_playback_position() >= _song[5] and not TrackLayout.from_editor


## A race starts over, and so does its song. If it was under way, its ending plays over the
## intro.
func again() -> void:
	_after = ""
	# On a server the song goes by the host's.
	if Net.is_on():
		return
	if _finish:
		_drop_parts()
		_start(_song, _song[2])
	elif _list == "race" and _is_under_way():
		_drop_parts()
		_is_back = true
		_start(_song, _song[2])
	elif _list == "race" and _song.size() > 9 and not TrackLayout.from_editor and _player.get_playback_position() > _song[2] + 0.3:
		_start(_song, _song[2])


func _mix(delta: float) -> void:
	if _list != "race" or _song.size() < 10 or not _player or _finish:
		return
	if _is_back:
		if not _ending:
			_ending = _on_the_beat(_player, _song[5], _song[6] / 4.0, _song[9], false, true)
		elif not _ending.playing:
			_drop_parts()
		return
	if _after:
		_waited += delta
	if _ending:
		_until -= delta
		_ended = clampf(1.0 - _until / CROSS, 0.0, 1.0)
		if not _ending.playing:
			_go_on(_after)
	elif _after and _waited > PATIENCE:
		_go_on(_after)
	elif _after and (not _harder or _taken == 1.0):
		# Nobody waits for more than a beat on the way out.
		_ending = _on_the_beat(_harder, 0.0, _song[8] / 4.0, _song[9], false) if _harder else _on_the_beat(_player, _song[5], _song[6] / 4.0, _song[9], false)
	elif _harder:
		_until -= delta
		_taken = clampf(1.0 - _until / CROSS, 0.0, 1.0)
	elif _is_final:
		_harder = _on_the_beat(_player, _song[5], _song[6] / 4.0 if _soon else _song[6] * 2.0, _song[7], true)


## The race is left behind, and its song is over.
func _go_on(list: String) -> void:
	_after = ""
	_list = ""
	play(list, false, "", _favorite)


## Starts a part just before the next of these beats in what plays now. Null while that is
## still too far off, or in the intro, unless that is fine.
func _on_the_beat(now_plays: AudioStreamPlayer, from: float, every: float, file: String, goes_round: bool, in_intro := false) -> AudioStreamPlayer:
	var at := now_plays.get_playback_position()
	var left := every - fposmod(at - from, every)
	if at < from and not in_intro or left > LEAD or left < CROSS:
		return null
	var stream: AudioStreamOggVorbis = load(FOLDER.path_join(file))
	stream.loop = goes_round
	var part := AudioStreamPlayer.new()
	part.bus = "Music"
	part.stream = stream
	part.volume_db = -80.0
	add_child(part)
	# An ending has that much of what comes before it at its start. A harder part starts on
	# the beat of its first two bars that the song is on.
	if goes_round:
		var beat := posmod(roundi((at + left - from) / _song[6] * 4.0), 8)
		part.play(fposmod(beat * _song[8] / 4.0 - left, stream.get_length()))
	else:
		part.play(LEAD - left)
	_until = left
	return part


func _drop_parts() -> void:
	for part: AudioStreamPlayer in [_harder, _ending, _finish]:
		if part:
			var fade := part.create_tween()
			fade.tween_property(part, "volume_db", -50.0, FADE)
			fade.tween_callback(part.queue_free)
	_harder = null
	_ending = null
	_finish = null
	_is_final = false
	_soon = false
	_taken = 0.0
	_ended = 0.0
	_waited = 0.0
	_is_back = false


## Whether the player may change the song: not where it is the host's.
func can_skip() -> bool:
	return not _follows()


## The next song of the list, or the one before.
func skip(by: int) -> void:
	if not _song or _follows() or Time.get_ticks_msec() - _skipped < SKIP * 1000.0:
		return
	_skipped = Time.get_ticks_msec()
	if _after:
		_go_on(_after)
		return
	_step(by)


## Songs that the player doesn't want to hear in the track editor are passed over.
func _step(by: int) -> void:
	var songs := _songs(_list)
	var heard := _heard(_list)
	var at := songs.find(_song)
	for i in songs.size():
		at = posmod(at + by, songs.size())
		if songs[at] in heard:
			_start(songs[at], songs[at][2])
			return
	_stop()


## Pauses it in the track editor and on its test laps until it is told to go on. The rest of the game
## has its music all the same.
func hold(yes: bool) -> void:
	_held = yes
	_still()
	held.emit()


func is_held() -> bool:
	return _held and (_list == "editor" or TrackLayout.from_editor)


func _still() -> void:
	for part: AudioStreamPlayer in [_player, _harder, _ending]:
		if part and part.stream_paused != is_held():
			part.stream_paused = is_held()


## All songs of the list that plays, and the one that is on, as in LISTS.
func songs() -> Array:
	return _songs(_list) if _list else []


func playing() -> Array:
	return _song


## Whether the track editor plays this one by itself. Turned off, it goes on to the next if that is
## the one that plays, and if none is left the music is off.
func wants(song: Array) -> bool:
	return song[0] not in Settings.unheard


func want(song: Array, yes: bool) -> void:
	if yes == wants(song):
		return
	if yes:
		Settings.unheard.erase(song[0])
	else:
		Settings.unheard.append(song[0])
	Settings.save()
	_coming.erase("editor")
	if _list != "editor":
		return
	if yes and not _song:
		_start(song, song[2])
	elif not yes and song == _song:
		_step(1)
	else:
		_fill("editor")


## Plays one of them from its start, even if it was paused or is one that is left out.
func pick(song: Array) -> void:
	if _follows():
		return
	hold(false)
	_start(song, song[2])


## What the song is called that plays.
func title() -> String:
	return _song[1] if _song else ""


## The file of the song that comes next in a list, for the others on a server. Nothing if
## it is one of the player's own, as they don't have that.
func next_in(list: String) -> String:
	_fill(list)
	var songs: Array = _coming[_key(list)]
	return "" if songs.is_empty() or _is_own(songs[0]) else songs[0][0]


## The songs of a list, those that the player put in the music folder included. They have
## the whole path for a file, and in a race they go round from the start.
func _songs(list: String) -> Array:
	var songs: Array = LISTS[list].filter(func(song: Array) -> bool: return ResourceLoader.exists(FOLDER.path_join(song[0])) and not _bad.has(song[0]) and (song.size() < 11 or _half in ["", song[10]]))
	# The player's songs for the menus play in the garages and the track editor too.
	var folder := DataPack.on_disk(OWN.path_join("menu" if list in ["garage", "editor"] else list))
	if not _leads() and DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.get_extension().to_lower() in KINDS and not _bad.has(folder.path_join(file)):
				var song := [folder.path_join(file), file.get_basename().left(30), 0.0, 0.0, ""]
				songs.append(song + [0.0] if list == "race" else song)
	return songs


## Those of them that come up by themselves.
func _heard(list: String) -> Array:
	return _songs(list).filter(wants) if list == "editor" else _songs(list)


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
	if _coming[_key(_list)].is_empty():
		if _list == "editor":
			_stop()
		return
	var songs: Array = _coming[_key(_list)]
	# The menu and the garages have some in common.
	var song: Array = songs[1] if (songs[0] == _song or _lately and songs[0] == _lately[-1]) and songs.size() > 1 else songs[0]
	_start(song, song[2])


## A song is over. On a server the host says what comes next.
func _on_finished() -> void:
	if _follows():
		var over := _player
		await get_tree().create_timer(WAIT).timeout
		if _player != over:
			return
	_next()


## Which songs the races from now on get.
func suit(difficulty: float) -> void:
	_half = "" if difficulty <= 0.0 else (DARK if difficulty >= DARK_FROM else LIGHT)


## Every half of the maps has its own songs still to come.
func _key(list: String) -> String:
	return list + _half if list == "race" else list


## In races every song has its turn before any comes round again. Elsewhere it is drawn which
## kind comes next, by its share, and then any song of that kind.
func _fill(list: String) -> void:
	if _coming.get(_key(list), []).is_empty():
		var songs := _heard(list)
		songs.shuffle()
		if list == "editor":
			var fresh := songs.filter(func(song: Array) -> bool: return song not in _lately)
			songs = (fresh if fresh else songs).slice(0, DRAWN)
		elif list != "race":
			songs = _draw(songs)
			if _is_favored():
				var favorite := _find(list, _favorite)
				songs.erase(favorite)
				songs = [favorite] + songs.slice(0, DRAWN - 1)
		elif songs.size() > 1 and songs[0] == _song:
			songs.append(songs.pop_front())
		_coming[_key(list)] = songs


## Whether the song that suits this place has its turn. On a server everybody hears the host's.
func _is_favored() -> bool:
	return _favorite != "" and not Net.is_on() and not _lately.slice(-FAVORED_APART).any(func(song: Array) -> bool: return song[0] == _favorite) and randf() < FAVORED


## Some of these songs, which are in no order.
func _draw(songs: Array) -> Array:
	var fresh := songs.filter(func(song: Array) -> bool: return song not in _lately)
	if fresh.size() < DRAWN:
		fresh = songs
	var kinds := SHARES.map(func(kind: Array) -> Array: return [fresh.filter(func(song: Array) -> bool: return song in kind[0]), kind[1]])
	kinds.append([fresh.filter(_is_own), OWN_SHARE])
	var drawn := []
	while drawn.size() < DRAWN:
		kinds = kinds.filter(func(kind: Array) -> bool: return not kind[0].is_empty())
		if kinds.is_empty():
			break
		var at: float = randf() * kinds.reduce(func(sum: float, kind: Array) -> float: return sum + kind[1], 0.0)
		for kind: Array in kinds:
			at -= kind[1]
			if at < 0.0 or kind == kinds[-1]:
				drawn.append(kind[0].pop_back())
				break
	return drawn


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


## No song at all, until one is asked for.
func _stop() -> void:
	_left.erase(_list)
	_song = []
	if _player:
		_player.finished.disconnect(_on_finished)
		var fade := _player.create_tween()
		fade.tween_property(_player, "volume_db", -50.0, FADE)
		fade.tween_callback(_player.queue_free)
		_player = null
	held.emit()


func _start(song: Array, from: float) -> void:
	var stream := _read(song)
	if stream == null:
		_bad[song[0]] = true
		for list: String in _coming:
			_coming[list].erase(song)
		_next()
		return
	var is_new := song != _song
	if is_new:
		_drop_parts()
	_drop_round()
	if _player:
		var old := _player
		old.finished.disconnect(_on_finished)
		var fade := old.create_tween()
		fade.tween_property(old, "volume_db", -50.0, FADE)
		fade.tween_callback(old.queue_free)
	_song = song
	if _list != "race":
		_lately = (_lately + [song]).slice(-APART)
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.volume_db = LEVEL + _song[3] + _quieter + linear_to_db(maxf(0.0 if _is_back else (1.0 - _taken) * (1.0 - _ended), 0.0001))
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
	_still()
	if is_new:
		started.emit(song[1], song[4])
	# The one after it is read in good time, so that a race never waits for it.
	if _coming.has(_key(_list)):
		_coming[_key(_list)].erase(song)
	_fill(_list)
	if song.size() > 7:
		ResourceLoader.load_threaded_request(FOLDER.path_join(song[7]))
		ResourceLoader.load_threaded_request(FOLDER.path_join(song[9]))
		ResourceLoader.load_threaded_request(FOLDER.path_join(FINISH[0]))
	if _coming[_key(_list)]:
		_read_ahead(_coming[_key(_list)][0])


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
	_still()
	if not is_held():
		_mix(delta)
	_mix_round(delta)
	if _player:
		var share := (1.0 - _taken) * (1.0 - _ended) * cos(_rounds * PI * 0.5)
		if _is_back:
			share = clampf(inverse_lerp(_song[5] - BACK_IN[0], _song[5] - BACK_IN[1], _player.get_playback_position()), 0.0, 1.0)
		if _song in OLD:
			share *= clampf((_player.stream.get_length() - _player.get_playback_position()) / FADES_OUT, 0.0, 1.0)
		_player.volume_db = LEVEL + _song[3] + _quieter + linear_to_db(maxf(share, 0.0001))
	if _harder:
		_harder.volume_db = LEVEL + _song[3] + _quieter + linear_to_db(maxf(_taken * (1.0 - _ended), 0.0001))
	if _ending:
		_ending.volume_db = LEVEL + _song[3] + _quieter + linear_to_db(1.0 if _is_back else maxf(_ended, 0.0001))
	if _finish:
		_finish.volume_db = LEVEL + FINISH[2] + _quieter
