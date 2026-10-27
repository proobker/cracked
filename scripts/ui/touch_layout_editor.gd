class_name TouchLayoutEditor
extends Control
## Settings > CONTROL LAYOUT: the touch controls laid over a dark screen,
## where dragging one moves it. DONE saves the layout, CANCEL puts back the
## one it opened with, RESET returns every control to its default spot.

signal closed

var _controls: TouchControls
var _before := {}
var _done: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.0, 0.08, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_controls = TouchControls.new()
	_controls.editing = true
	add_child(_controls)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(box)

	var title := Label.new()
	title.text = "DRAG A CONTROL TO MOVE IT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	box.add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	_button(row, "RESET", reset)
	_button(row, "CANCEL", cancel)
	_done = _button(row, "DONE", done)


func open() -> void:
	_before = Tuning.touch_layout.duplicate()
	visible = true
	_controls.queue_redraw()
	_done.grab_focus.call_deferred()


## Every control back to its default spot. Still undone by CANCEL.
func reset() -> void:
	Audio.play(&"ui_click")
	Tuning.touch_layout.clear()
	_controls.queue_redraw()


func cancel() -> void:
	Tuning.touch_layout = _before
	_close()


func done() -> void:
	Tuning.save_settings()
	_close()


func _close() -> void:
	Audio.play(&"ui_click")
	_controls.reset() # drops a drag still in progress
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		cancel()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 64)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
