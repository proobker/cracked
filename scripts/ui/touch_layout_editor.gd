class_name TouchLayoutEditor
extends Control
## Settings > CONTROL LAYOUT: the touch controls laid over a dark screen,
## where dragging one moves it. DONE saves the layout, CANCEL puts back the
## one it opened with, RESET returns every control to its default spot.

signal closed

var _controls: TouchControls
var _before := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_controls = TouchControls.new()
	_controls.editing = true
	add_child(_controls)

	# A small card in the middle, clear of where the controls sit.
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiTheme.box(UiTheme.PANEL, Color(UiTheme.CYAN, 0.6), 2, 12)
	style.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", style)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)

	var title := Label.new()
	title.text = "CONTROL LAYOUT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var hint := Label.new()
	hint.text = "Drag any control to move it"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", UiTheme.CYAN)
	box.add_child(hint)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	_button(row, "RESET", reset)
	_button(row, "CANCEL", cancel)
	var done_button := _button(row, "DONE", done)
	done_button.add_theme_stylebox_override("normal", UiTheme.box(Color(0.05, 0.2, 0.26, 0.98), UiTheme.CYAN, 2, 8))
	done_button.add_theme_stylebox_override("hover", UiTheme.box(Color(0.08, 0.28, 0.36, 0.98), Color.WHITE, 2, 8))
	done_button.add_theme_color_override("font_color", UiTheme.CYAN)


func open() -> void:
	_before = Tuning.touch_layout.duplicate()
	visible = true
	_controls.queue_redraw()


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


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 56)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
