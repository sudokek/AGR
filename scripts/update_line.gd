class_name UpdateLine
extends HBoxContainer
## A line at the bottom of the main menu when there is a newer version. It only gets that
## if the player says so. [X] closes the line until the game is started again, but for a small
## button.

signal let_go
signal wanted

static var _closed := false
var _close: Button

var _text := Hud._label(UploadLine.FONT, HORIZONTAL_ALIGNMENT_LEFT)


func _ready() -> void:
	modulate.a = 0.7
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	hide()
	add_child(_text)
	MenuKit.small_button(self, "[Update]", wanted.emit)
	_close = MenuKit.small_button(self, "[X]", func() -> void:
		_closed = true
		_make_small()
		let_go.emit())
	if not Updater.is_wanted():
		return
	if Updater.has_looked:
		_on_looked(Updater.newer())
		return
	var updater := Updater.new()
	updater.looked.connect(func(newer: String) -> void:
		updater.queue_free()
		_on_looked(newer))
	add_child(updater)
	updater.look()


func _on_looked(newer: String) -> void:
	_text.text = "Version %s is out" % newer
	visible = newer != ""
	if _closed:
		_make_small()


## Just the button is left.
func _make_small() -> void:
	_text.hide()
	_close.hide()
