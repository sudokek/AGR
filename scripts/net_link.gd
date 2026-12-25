@warning_ignore_start("unused_signal")
class_name NetLink
extends RefCounted
## How the players' computers reach each other. Net uses nothing but this, so another
## way of doing it only has to be another NetLink. NetRelay goes through our own
## server. A Steam one can take its place later.

## In a room, as player `me`. Player 1 is the host. `players` is what each of them
## has said about themselves, by number, and `race` what they are racing right now, or empty.
signal opened(me: int, code: String, settings: Dictionary, players: Dictionary, race: Dictionary)
## It didn't work, or it is over. `why` is a key of Net.REASONS.
signal closed(why: String)
signal joined(id: int, about: Dictionary)
signal left(id: int)
signal told(id: int, about: Dictionary)
signal settings_changed(settings: Dictionary)
signal started(race: Dictionary)
signal ended
signal said(from: int, what: Dictionary)
## `waited` is how many seconds it lay around on the way.
signal packet(from: int, waited: float, data: PackedByteArray)

## Seconds a message takes to the middle of the way, where the server is, at its quickest.
var delay := 0.0


## `game` has to be the same for everybody in a room.
func host(_game: String, _about: Dictionary, _settings: Dictionary) -> void:
	pass


func join(_code: String, _game: String, _about: Dictionary) -> void:
	pass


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
