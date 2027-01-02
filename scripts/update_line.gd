class_name UpdateLine
extends HBoxContainer
## A line at the bottom of the main menu when there is a newer version: how far the game is
## with getting it, and then that it is ready. [Not now] keeps this version, and leaves only a
## small button.

signal let_go
## It can't be got from here, so the multiplayer screen has to say why.
signal wanted

var _text := Hud._label(UploadLine.FONT, HORIZONTAL_ALIGNMENT_LEFT)
var _update: Button
var _refuse: Button


func _ready() -> void:
	modulate.a = 0.7
	add_theme_constant_override("separation", 8)
	hide()
	add_child(_text)
	_update = MenuKit.small_button(self, "", _on_update)
	_refuse = MenuKit.small_button(self, "[Not now]", func() -> void:
		Updater.refuse()
		_show()
		let_go.emit())
	if not Updater.is_wanted():
		return
	UpdateWatch.start(get_tree())
	UpdateWatch.here.found.connect(_on_found)
	_on_found()


func _on_found() -> void:
	visible = Updater.newer() != ""
	if visible:
		if not Updater.is_refused():
			_follow()
		_show()


## Gets it, unless that is going on already.
func _follow() -> bool:
	if not Updater.begin(get_tree()):
		return false
	if Updater.quiet.made_ready.is_connected(_show):
		return true
	Updater.quiet.moved.connect(func(doing: String, _share: float) -> void: _show(doing))
	Updater.quiet.made_ready.connect(_show)
	Updater.quiet.failed.connect(_show.unbind(1))
	return true


func _show(doing := "") -> void:
	var quiet := Updater.quiet
	var is_refused := Updater.is_refused()
	_text.visible = not is_refused
	_refuse.visible = not is_refused
	_update.show()
	if is_refused:
		_update.text = "[Update to play online]"
	elif not quiet or quiet.has_failed:
		_text.text = "Version %s is out" % Updater.newer()
		_update.text = "[Update]"
	elif quiet.is_ready:
		_text.text = "Version %s is ready for the next start" % Updater.newer()
		_update.text = "[Restart now]"
	else:
		_text.text = "Version %s is out. %s" % [Updater.newer(), doing if doing else "Getting it"]
		_update.hide()


func _on_update() -> void:
	if Updater.quiet and Updater.quiet.is_ready:
		Updater.quiet.put_in()
		return
	Updater.allow()
	if Updater.quiet or not _follow():
		wanted.emit()
		return
	_show()
	let_go.emit()
