class_name ButtonHints
extends HFlowContainer
## A line of button icons with what they do, redrawn when the player changes device.

const ICON_SIZE := 38.0

## What to show: pairs of a hint in Prompts and its label.
var hints: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", 20)
	add_theme_constant_override("v_separation", 4)
	Prompts.device_changed.connect(_draw_hints)
	_draw_hints()


func _draw_hints() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for hint in hints:
		var icons := Prompts.icons(hint[0])
		if icons.is_empty():
			continue
		var pair := HBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_theme_constant_override("separation", 4)
		for icon in icons:
			if icon is String:
				var key := Hud._label(18, HORIZONTAL_ALIGNMENT_CENTER)
				key.text = icon if icon == "+" else "[%s]" % icon
				pair.add_child(key)
				continue
			var picture := TextureRect.new()
			picture.texture = icon
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pair.add_child(picture)
		var label := Hud._label(18, HORIZONTAL_ALIGNMENT_LEFT)
		label.text = hint[1]
		pair.add_child(label)
		add_child(pair)
