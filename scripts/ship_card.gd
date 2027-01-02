class_name ShipCard
extends Button
## The ship the player races in, with its picture and its name, on Arcade's page of maps. Pressing
## it leads to all of them, see ShipSelect.

const HIGH := 64.0
const PICTURE := 150.0
const BESIDE := 16.0
const GOLD := Color(1.0, 0.78, 0.3)
const SOFT := Color(1, 1, 1, 0.55)

var _picture := TextureRect.new()


## `pictures` takes the picture if there is none yet.
func _init(pictures: ShipPictures) -> void:
	custom_minimum_size = Vector2(520, HIGH)
	MenuLook.dress(self)
	size_flags_horizontal = SIZE_EXPAND_FILL
	var id := ShipBuild.flying()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.mouse_filter = MOUSE_FILTER_IGNORE
	_picture.texture = ShipPictures.of(id)
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	_picture.offset_left = BESIDE
	_picture.offset_right = BESIDE + PICTURE
	pictures.taken.connect(func(one: String) -> void:
		if one == id:
			_picture.texture = ShipPictures.of(id))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", -3)
	add_child(words)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = BESIDE + PICTURE + 14.0
	for line: Array in [["YOUR SHIP", 13, GOLD], [ShipBuild.choice_of(id).name, 24, Color.WHITE]]:
		var label := Hud._label(line[1], HORIZONTAL_ALIGNMENT_LEFT)
		label.text = line[0]
		label.modulate = line[2]
		words.add_child(label)
	var change := Hud._label(18, HORIZONTAL_ALIGNMENT_RIGHT)
	change.text = "Change"
	change.modulate = SOFT
	change.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(change)
	change.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	change.offset_right = -30.0
