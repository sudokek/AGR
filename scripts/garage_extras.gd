class_name GarageExtras
extends HBoxContainer
## Two small things every garage has: the song that plays, to change it, and the way to the view
## of the whole ship, however the camera stands. On a page about a part zooming stands there too.

var look: GarageLook
var _zooms := false


func _init(for_look: GarageLook) -> void:
	look = for_look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 26)


func _ready() -> void:
	Music.started.connect(_show.unbind(2))
	Prompts.device_changed.connect(_show)
	_show()


## Along the bottom of the screen, for places whose top line is taken.
static func at_the_bottom(for_look: GarageLook, under: Node) -> void:
	var layer := CanvasLayer.new()
	# Over the shade behind the pictures of parts.
	layer.layer = 2
	under.add_child(layer)
	var made := GarageExtras.new(for_look)
	layer.add_child(made)
	made.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	made.grow_vertical = Control.GROW_DIRECTION_BEGIN
	made.offset_left = GarageNotes.EDGE
	made.offset_bottom = -22.0


## Zooming is only there on a page about a part.
func _process(_delta: float) -> void:
	if look.can_zoom() != _zooms:
		_show()


func _show() -> void:
	_zooms = look.can_zoom()
	for old in get_children():
		remove_child(old)
		old.queue_free()
	add_child(GarageArcadeStats.small_button(Prompts.icons("camera"), "Reset camera", look.reset_view))
	if _zooms:
		add_child(GarageArcadeStats.small_button(Prompts.icons("zoom"), "Zoom"))
	if Music.can_skip():
		add_child(GarageArcadeStats.small_button(Prompts.icons("song"), "Song: " + Music.title(), Music.skip.bind(1)))
