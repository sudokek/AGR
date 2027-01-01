class_name ScreenBlend
extends CanvasLayer
## Lets the picture that is on the screen now fade into what comes next, so that a jump to another
## place is no hard cut. The picture is copied on the graphics card, which costs nothing to speak of.

var _shown := TextureRect.new()
var _now: Tween


func _init() -> void:
	# Under the menu.
	layer = 9
	_shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shown)
	hide()


## Call it right before the jump.
func from_here(seconds: float) -> void:
	var screen := get_viewport().get_texture()
	var copy := _copy_of(screen.get_rid(), screen.get_size())
	if copy == null:
		return
	_drop()
	_shown.texture = copy
	_shown.modulate.a = 1.0
	show()
	_now = create_tween()
	_now.tween_property(_shown, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_now.tween_callback(_drop)


func _drop() -> void:
	if _now:
		_now.kill()
		_now = null
	hide()
	var old := _shown.texture as Texture2DRD
	_shown.texture = null
	if old:
		var on_card := old.texture_rd_rid
		old.texture_rd_rid = RID()
		RenderingServer.call_on_render_thread(func() -> void: RenderingServer.get_rendering_device().free_rid(on_card))


func _exit_tree() -> void:
	_drop()


static func _copy_of(screen: RID, size: Vector2i) -> Texture2DRD:
	var card := RenderingServer.get_rendering_device()
	if card == null:
		return null
	var from := RenderingServer.texture_get_rd_texture(screen)
	if not from.is_valid():
		return null
	var was := card.texture_get_format(from)
	var format := RDTextureFormat.new()
	format.width = size.x
	format.height = size.y
	format.format = was.format
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	var made := card.texture_create(format, RDTextureView.new())
	if not made.is_valid() or card.texture_copy(from, made, Vector3.ZERO, Vector3.ZERO, Vector3(size.x, size.y, 1), 0, 0, 0, 0) != OK:
		return null
	var copy := Texture2DRD.new()
	copy.texture_rd_rid = made
	return copy
