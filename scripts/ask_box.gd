class_name AskBox
extends CanvasLayer
## A question over the screen with a button for each answer.

static var showing := false

var _before: Control
var _buttons: Array[Button] = []


## answers are [text, what to do]. The last one is the safe one: it starts
## highlighted, and the back button picks it. `first` highlights another one.
static func ask(parent: Node, question: String, answers: Array, first := -1) -> AskBox:
	var box := AskBox.new()
	box._build(question, answers)
	box._before = parent.get_viewport().gui_get_focus_owner()
	parent.add_child(box)
	box._buttons[first].grab_focus()
	showing = true
	return box


func _build(question: String, answers: Array) -> void:
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.75)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var back := StyleBoxEmpty.new()
	back.set_content_margin_all(40)
	# It leans, so the corners need more room, and what is picked comes out to the right.
	back.content_margin_left = 84
	back.content_margin_right = 170
	panel.add_theme_stylebox_override("panel", back)
	panel.draw.connect(func() -> void: MenuLook.sheet(panel.get_canvas_item(), Rect2(Vector2.ZERO, panel.size)))
	center.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)
	var title := Hud._label(28, HORIZONTAL_ALIGNMENT_LEFT)
	title.add_theme_constant_override("outline_size", 0)
	title.text = question
	list.add_child(title)
	for answer: Array in answers:
		_buttons.append(MenuKit.button(list, answer[0], _answer.bind(answer[1])))


func _ready() -> void:
	# The highlight goes round the answers and can't leave for the screen behind.
	for i in _buttons.size():
		var button := _buttons[i]
		button.focus_neighbor_top = button.get_path_to(_buttons[i - 1])
		button.focus_neighbor_bottom = button.get_path_to(_buttons[(i + 1) % _buttons.size()])
		button.focus_previous = button.focus_neighbor_top
		button.focus_next = button.focus_neighbor_bottom
		button.focus_neighbor_left = NodePath(".")
		button.focus_neighbor_right = NodePath(".")


func _exit_tree() -> void:
	showing = false


func _answer(action: Callable) -> void:
	get_parent().remove_child(self)
	queue_free()
	if is_instance_valid(_before) and _before.is_inside_tree() and _before.is_visible_in_tree():
		_before.grab_focus()
	action.call()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_buttons[-1].pressed.emit()
	elif (event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey) and get_viewport().gui_get_focus_owner() == null:
		_buttons[-1].grab_focus()
