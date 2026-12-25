class_name UploadLine
extends HBoxContainer
## A line at the bottom of the main menu: what goes to the server, how far that is, and an [X]
## that stops it and turns uploading by itself off. With that off there is only a small
## button here, to upload by hand.

## The highlight was in here and has nowhere to go.
signal let_go

## The same as the small print under it.
const FONT := 10
## Seconds the line is there before anything goes, so that there is time to stop it.
const BEFORE := 2.0
## Seconds it says how that went.
const AFTER := 1.5

var _text := Hud._label(FONT, HORIZONTAL_ALIGNMENT_LEFT)
var _stop := Button.new()
var _bar := ProgressBar.new()
var _send := Button.new()
var _wait := 0.0


func _ready() -> void:
	modulate.a = 0.7
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	add_child(_text)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(90, 4)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.25)))
	_bar.add_theme_stylebox_override("fill", _flat(Color.WHITE))
	add_child(_bar)
	_stop.text = "[X]"
	_stop.pressed.connect(_cancel)
	_send.pressed.connect(_begin)
	for button: Button in [_stop, _send]:
		button.flat = true
		button.add_theme_font_size_override("font_size", FONT)
		button.add_theme_constant_override("outline_size", 8)
		button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		add_child(button)
	Net.uploaded.connect(_on_uploaded)
	_rest()
	if Settings.of("upload") and _send.text:
		_announce()
		_wait = BEFORE


static func _flat(color: Color) -> StyleBoxFlat:
	var made := StyleBoxFlat.new()
	made.bg_color = color
	made.set_content_margin_all(0)
	return made


## Nothing goes on. What waits can be sent by hand, if it doesn't go by itself.
func _rest() -> void:
	_text.hide()
	_bar.hide()
	_stop.hide()
	var what := _what()
	_send.text = "[Upload %s]" % what if what else ""
	_send.visible = what != "" and not Settings.of("upload")


func _what() -> String:
	var ghosts: int = Net.to_upload().ghosts
	if ghosts:
		return "1 ghost" if ghosts == 1 else "%d ghosts" % ghosts
	return "lap times" if Net.to_upload().times else ""


func _announce() -> void:
	_text.text = "Uploading " + _what()
	_text.show()
	_bar.value = 0.0
	_bar.show()
	_stop.show()
	_send.hide()


func _begin() -> void:
	_wait = 0.0
	_announce()
	let_go.emit()
	Net.upload()


func _cancel() -> void:
	_wait = 0.0
	Net.stop_upload()
	Settings.set_value("upload", false)
	_rest()
	let_go.emit()


func _on_uploaded(worked: bool) -> void:
	_bar.value = 1.0 if worked else _bar.value
	_text.text = "Uploaded" if worked else "Couldn't upload"
	if _stop.has_focus():
		let_go.emit()
	_stop.hide()
	_bar.hide()
	_wait = AFTER


func _process(delta: float) -> void:
	if Net.uploading:
		_bar.value = Net.upload_share()
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			if _stop.visible:
				Net.upload()
			else:
				_rest()


## Nothing is sent where there is no line to say so.
func _exit_tree() -> void:
	Net.stop_upload()
