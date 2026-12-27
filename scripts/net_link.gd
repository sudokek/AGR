@warning_ignore_start("unused_signal")
class_name NetLink
extends RefCounted
## How the players' computers reach each other. Net uses nothing but this, so another
## way of doing it only has to be another NetLink. NetRelay goes through our own
## server. A Steam one can take its place later.

## On server number `server`, as player `me`. `players` is what each of them has said
## about themselves, by number, and `race` what they are racing right now, or empty.
signal opened(me: int, server: int, host: int, settings: Dictionary, players: Dictionary, race: Dictionary)
## It didn't work, or it is over. `why` is a key of Net.REASONS.
signal closed(why: String)
signal joined(id: int, about: Dictionary)
## `dropped` is when they never said that they would: during a race they may be back.
signal left(id: int, dropped: bool)
## The host left or was replaced, and this player is the next one.
signal host_changed(id: int)
signal told(id: int, about: Dictionary)
signal settings_changed(settings: Dictionary)
signal started(race: Dictionary)
signal ended
signal said(from: int, what: Dictionary)
## From player number `from`, or from 0: whoever runs the server.
signal chatted(from: int, text: String)
## Something the server has to say, like the answer to a command.
signal noted(text: String)
## The server knows this player's key: they can do what a host can.
signal trusted
## Somebody else who can do that doesn't want the race to wait any longer.
signal hurried
## The lap times have arrived.
signal posted
## A ghost that was shared has this code now, and one that was asked for by its code is here.
signal shared(code: String)
signal fetched(file: PackedByteArray)
## The fastest ghosts of a map that anybody sent in, as {time, by, on, game, file}.
signal topped(runs: Array)
## `waited` is how many seconds it lay around on the way.
signal packet(from: int, waited: float, data: PackedByteArray)

## Seconds a message takes to the middle of the way, where the server is, at its quickest.
var delay := 0.0
## Whether a connection that has gone quiet counts as lost. In a race every second does.
var is_strict := false
## Once it has opened: whether the player has the place in a race again that they had when
## their connection was lost, and what the others who lost theirs have said about themselves,
## by number.
var is_back := false
var away := {}


## Goes to where the others are. `game` has to be the same for everybody there, and
## `settings` are for whoever comes first. `files` is what Updater.sum_of_files says, and `back`
## is what ticket() said on the connection that was lost.
func play(_game: String, _about: Dictionary, _settings: Dictionary, _files := "", _back := "") -> void:
	pass


## What gets the player their place in a race back.
func ticket() -> String:
	return ""


## Something new about this player.
func tell(_about: Dictionary) -> void:
	pass


## For the host: what is going to be raced, that a race starts, and that it is over.
func set_settings(_settings: Dictionary) -> void:
	pass


func start(_race: Dictionary) -> void:
	pass


func end() -> void:
	pass


## For whoever is trusted but isn't the host: the race should start with those who are there.
func hurry() -> void:
	pass


## For whoever is trusted: to be the host instead of whoever it is now, between two races.
func claim() -> void:
	pass


## Shows the server the key that lets its owner do what a host can, without sending it.
func prove(_key: PackedByteArray) -> void:
	pass


## To everybody, or a command if it starts with a /.
func chat(_text: String) -> void:
	pass


## This player's time for a lap of the race, for the server's list.
func tell_lap(_number: int, _seconds: float) -> void:
	pass


## Instead of play(): hands in lap times from Time Trial, each {track, shape, time}, and
## goes again. `who` is the same every time from the same player.
func post(_who: String, _name: String, _laps: Array) -> void:
	pass


## The same for a ghost, as the file it is kept in.
func post_ghost(_name: String, _file: PackedByteArray) -> void:
	pass


## Bytes of it that still have to go.
func unsent() -> int:
	return 0


## To everybody else, or only to one. It arrives for certain, and in order.
func say(_what: Dictionary, _to := 0) -> void:
	pass


## To everybody else, as quickly as possible. It may get lost.
func send(_data: PackedByteArray) -> void:
	pass


func poll(_delta: float) -> void:
	pass


func close() -> void:
	pass
