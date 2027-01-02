extends Node
## What "Check for updates.bat" starts: the game without a window. It looks for a newer
## version, puts it in place, and says in the window of the .bat how far it is. Nothing else
## of the game runs then, so this works even if the game doesn't start any more.

## How the .bat asks for it.
const ASKED := "check-for-updates"
## What it ends with. The .bat goes by these.
const NEWEST := 0
const CHANGED := 10
const FAILED := 20
## Seconds between two lines on how far the download is.
const APART := 0.25

var _updater := Updater.new()
var _said_at := 0
var _is_on_line := false


static func is_asked() -> bool:
	return ASKED in OS.get_cmdline_user_args()


func _ready() -> void:
	# The rest of the game stays still.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.process_mode = Node.PROCESS_MODE_DISABLED
	# What the engine has to say as it closes is nothing for the player.
	Engine.print_error_messages = false
	if not Updater.is_wanted():
		_end("This version of SCRAMJET doesn't look for updates by itself.", FAILED)
		return
	_say("You have SCRAMJET %s. Looking for a newer one..." % Updater.version())
	# It doesn't start the game by itself once it is done. The .bat asks first.
	_updater.waits = true
	_updater.looked.connect(_on_looked)
	_updater.moved.connect(_on_moved)
	_updater.made_ready.connect(_on_ready)
	_updater.failed.connect(func(why: String) -> void: _end(why + " Nothing was changed. Try again, or get it from " + Updater.PAGE, FAILED))
	add_child(_updater)
	_updater.look()


func _on_looked(version: String) -> void:
	if not _updater.reached:
		_end("Couldn't look. Is your internet on?", FAILED)
	elif version == "":
		_end("That is the newest one. Nothing to do.", NEWEST)
	elif not _updater.can_fetch():
		_end("SCRAMJET %s is out, but it can't be put in this folder. Get it from %s" % [version, Updater.PAGE], FAILED)
	else:
		_say("SCRAMJET %s is out." % version)
		# Whoever starts this wants it, also after a [Not now] in the game.
		Updater.allow()
		_updater.fetch()


func _on_moved(doing: String, _share: float) -> void:
	if Time.get_ticks_msec() - _said_at < APART * 1000.0:
		return
	_said_at = Time.get_ticks_msec()
	printraw("\r" + doing.rpad(60))
	_is_on_line = true


func _on_ready() -> void:
	_say("Putting it in place...")
	var why := _updater._put_in_place()
	if why:
		_end(why + " Nothing was changed. Close SCRAMJET and try again.", FAILED)
	else:
		_end("Done. You have SCRAMJET %s now." % Updater.newer(), CHANGED)


func _say(what: String) -> void:
	if _is_on_line:
		printraw("\n")
		_is_on_line = false
	print(what)


func _end(what: String, code: int) -> void:
	_say(what)
	get_tree().quit(code)
