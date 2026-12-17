class_name SettingsPanel
extends Control
## The v1 settings (§11): look sensitivity, FOV, aim assist, touch control
## size and opacity, volume, and 3D resolution. Changes apply live and save on close.
## CONTROL LAYOUT opens the editor for where the touch controls sit.

signal closed

const ROWS := [
	["sensitivity", "LOOK SENSITIVITY", 0.05],
	["fov", "FIELD OF VIEW", 1.0],
	["aim_assist_strength", "AIM ASSIST", 0.05],
	["touch_scale", "CONTROL SIZE", 0.05],
	["touch_opacity", "CONTROL OPACITY", 0.05],
	["master_volume", "VOLUME", 0.05],
	["music_volume", "MUSIC", 0.05],
	["render_scale", "3D RESOLUTION", 0.05],
]

var _values := {}
var _layout: TouchLayoutEditor


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	# Same frame and header as the Weapons and Skills panels.
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 760
	var frame_style := UiTheme.box(UiTheme.PANEL, Color(0.18, 0.32, 0.48, 0.8), 2)
	frame_style.set_content_margin_all(18)
	frame.add_theme_stylebox_override("panel", frame_style)
	center.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	frame.add_child(box)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 16)
	box.add_child(title)
	box.add_child(HSeparator.new())

	for row: Array in ROWS:
		var key: String = row[0]
		var range_: Array = Tuning.SETTINGS[key]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var name_label := Label.new()
		name_label.text = row[1]
		name_label.custom_minimum_size.x = 240
		name_label.add_theme_font_size_override("font_size", 18)
		line.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = range_[0]
		slider.max_value = range_[1]
		slider.step = row[2]
		slider.value = Tuning.get(key)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.y = 48
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(slider)
		var value_label := Label.new()
		value_label.custom_minimum_size.x = 80
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.add_theme_font_size_override("font_size", 18)
		line.add_child(value_label)
		_values[key] = value_label
		slider.value_changed.connect(_on_changed.bind(key))
		_show_value(key)
		box.add_child(line)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(HSeparator.new())
	box.add_child(buttons)
	# Touch devices, plus debug builds so the editor can be tried with a mouse.
	if DisplayServer.is_touchscreen_available() or OS.is_debug_build():
		var layout := Button.new()
		layout.text = "CONTROL LAYOUT"
		layout.custom_minimum_size = Vector2(220, 56)
		layout.focus_mode = Control.FOCUS_NONE
		layout.add_theme_font_size_override("font_size", 18)
		layout.pressed.connect(_open_layout)
		buttons.add_child(layout)

	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(160, 56)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(close)
	buttons.add_child(back)

	_layout = TouchLayoutEditor.new()
	_layout.visible = false
	add_child(_layout)


func open() -> void:
	visible = true


func close() -> void:
	Audio.play(&"ui_click")
	Tuning.save_settings()
	visible = false
	closed.emit()


func _open_layout() -> void:
	Audio.play(&"ui_click")
	_layout.open()


func _on_changed(value: float, key: String) -> void:
	Tuning.set(key, value)
	_show_value(key)
	if key.ends_with("volume"):
		Audio.apply_volumes()
	elif key == "render_scale":
		Tuning.apply_graphics()


func _show_value(key: String) -> void:
	var v: float = Tuning.get(key)
	var label: Label = _values[key]
	if key == "fov":
		label.text = "%d°" % roundi(v)
	elif key == "sensitivity" or key == "touch_scale":
		label.text = "%.2fx" % v
	else:
		label.text = "%d%%" % roundi(v * 100.0)
