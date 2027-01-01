class_name VersionLine
extends HBoxContainer
## Which build this is, in the small print of the main menu, and a button that looks for a newer one
## right away. If there is one, UpdateLine takes over. The project itself is "dev" and has no button.

const FONT := 12
## Seconds it says what came of it.
const SAYS := 4.0

var _check: Button


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = MOUSE_FILTER_IGNORE
	var build := Hud._label(FONT, HORIZONTAL_ALIGNMENT_LEFT)
	build.text = "V" + Updater.version() if Updater.version() != "" else "dev"
	build.modulate.a = 0.7
	add_child(build)
	if not Updater.is_wanted():
		return
	_check = MenuKit.small_button(self, "[Check for updates]", _look)
	_check.add_theme_font_size_override("font_size", FONT)
	_check.modulate.a = 0.85


func _look() -> void:
	if _check.text != "[Check for updates]" or UpdateWatch.here == null:
		return
	_check.text = "Checking..."
	UpdateWatch.here.look_now(_on_looked)


func _on_looked(reached: bool) -> void:
	_check.text = "Version %s is out" % Updater.newer() if Updater.newer() else "You have the newest version" if reached else "Couldn't check. Are you online?"
	await get_tree().create_timer(SAYS).timeout
	_check.text = "[Check for updates]"
