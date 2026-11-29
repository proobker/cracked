class_name HeroPanel
extends Control
## Dedicated Hero Customization Panel ("Heroes" tab in MLBB layout).
## Customizes the 3D Bean character with Colors, Glasses, Headwear, and Expressions.

signal closed

const CYAN := Color(0.2, 0.9, 1.0)
const GOLD := Color(1.0, 0.8, 0.2)
const PANEL_BG := Color(0.04, 0.06, 0.1, 0.92)
const BTN_BG := Color(0.08, 0.12, 0.18, 0.9)
const BTN_ACTIVE := Color(0.12, 0.35, 0.45, 0.98)

const BeanHero = preload("res://scripts/player/bean_hero.gd")

var bean: BeanHero

var _category := 0 # 0: Colors, 1: Glasses, 2: Accessories, 3: Expressions
var _options_container: GridContainer
var _tab_buttons: Array[Button] = []
var _info_label: Label
var _is_dragging := false
var _last_drag_pos := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	
	# Transparent background overlay so 3D Bean is visible behind/beside it
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.02, 0.04, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	
	# Top Header
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 24
	top_bar.offset_right = -24
	top_bar.offset_top = 16
	top_bar.offset_bottom = 60
	top_bar.add_theme_constant_override("separation", 16)
	add_child(top_bar)
	
	var back_btn := Button.new()
	back_btn.text = " BACK"
	back_btn.icon = UiIcons.texture("back")
	back_btn.custom_minimum_size = Vector2(100, 44)
	back_btn.pressed.connect(close)
	top_bar.add_child(back_btn)
	
	var title := Label.new()
	title.text = "HERO CUSTOMIZATION"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", CYAN)
	top_bar.add_child(title)
	
	var subtitle := Label.new()
	subtitle.text = "· THE BEAN"
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", GOLD)
	top_bar.add_child(subtitle)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)
	
	var rand_btn := Button.new()
	rand_btn.text = "🎲 RANDOMIZE"
	rand_btn.custom_minimum_size = Vector2(140, 44)
	rand_btn.pressed.connect(_randomize)
	top_bar.add_child(rand_btn)
	
	# Rotate Prompt / Hint (Center bottom)
	var drag_hint := Label.new()
	drag_hint.text = "↔ DRAG ANYWHERE ON SCREEN TO ROTATE BEAN"
	drag_hint.anchor_top = 1.0
	drag_hint.anchor_bottom = 1.0
	drag_hint.offset_left = 40
	drag_hint.offset_top = -48
	drag_hint.add_theme_font_size_override("font_size", 14)
	drag_hint.modulate = Color(1, 1, 1, 0.5)
	add_child(drag_hint)
	
	# Right Side Panel: Customization Controls
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -460
	panel.offset_right = -20
	panel.offset_top = 74
	panel.offset_bottom = -20
	
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = PANEL_BG
	p_style.border_color = Color(0.2, 0.35, 0.5, 0.8)
	p_style.set_border_width_all(1)
	p_style.set_corner_radius_all(10)
	p_style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", p_style)
	add_child(panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	
	# Category Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tab_row)
	
	var tabs := ["COLOR", "GLASSES", "HEADWEAR", "EXPR"]
	for i in tabs.size():
		var tab_idx := i
		var tb := Button.new()
		tb.text = tabs[i]
		tb.custom_minimum_size = Vector2(0, 44)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void: _set_category(tab_idx))
		tab_row.add_child(tb)
		_tab_buttons.append(tb)
	
	_info_label = Label.new()
	_info_label.text = "Select an option to equip:"
	_info_label.add_theme_font_size_override("font_size", 14)
	_info_label.modulate = Color(1, 1, 1, 0.7)
	vbox.add_child(_info_label)
	
	var sep := HSeparator.new()
	vbox.add_child(sep)
	
	# Options Grid (Scrollable)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	
	_options_container = GridContainer.new()
	_options_container.columns = 2
	_options_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options_container.add_theme_constant_override("h_separation", 8)
	_options_container.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_options_container)
	
	_set_category(0)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = event.pressed
			_last_drag_pos = event.position
	elif event is InputEventMouseMotion and _is_dragging:
		var delta_x: float = event.position.x - _last_drag_pos.x
		_last_drag_pos = event.position
		if is_instance_valid(bean):
			bean.rotate_bean(delta_x * 0.015)

func _set_category(cat: int) -> void:
	_category = cat
	for i in _tab_buttons.size():
		var btn: Button = _tab_buttons[i]
		if i == _category:
			btn.add_theme_color_override("font_color", CYAN)
		else:
			btn.add_theme_color_override("font_color", Color.WHITE)
	_build_options()

func _build_options() -> void:
	for child in _options_container.get_children():
		child.queue_free()
	
	if not is_instance_valid(bean):
		return
	
	match _category:
		0:
			# Colors
			_info_label.text = "Body Color & Shaders:"
			for id: String in BeanHero.COLORS:
				var cinfo: Dictionary = BeanHero.COLORS[id]
				var btn := Button.new()
				btn.text = cinfo.name
				btn.custom_minimum_size = Vector2(180, 50)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var is_sel: bool = (bean.color_id == id)
				if is_sel:
					btn.add_theme_color_override("font_color", CYAN)
					btn.text = "✓ " + cinfo.name
				else:
					btn.add_theme_color_override("font_color", cinfo.color)
				btn.pressed.connect(func() -> void:
					bean.set_color(id)
					_build_options())
				_options_container.add_child(btn)
		
		1:
			# Glasses
			_info_label.text = "Eyewear & Visors:"
			var names := {
				"none": "No Glasses",
				"shades": "Cool Shades",
				"visor": "Cyber Visor",
				"3d": "Retro 3D",
				"nerd": "Nerd Glasses",
				"aviator": "Gold Aviators",
				"monocle": "Victorian Monocle"
			}
			for id: String in BeanHero.GLASSES_LIST:
				var btn := Button.new()
				var display_name: String = names.get(id, id.capitalize())
				var is_sel: bool = (bean.glasses_id == id)
				btn.text = ("✓ " if is_sel else "") + display_name
				btn.custom_minimum_size = Vector2(180, 50)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if is_sel:
					btn.add_theme_color_override("font_color", CYAN)
				btn.pressed.connect(func() -> void:
					bean.set_glasses(id)
					_build_options())
				_options_container.add_child(btn)
		
		2:
			# Accessories / Headwear
			_info_label.text = "Headwear & Accessories:"
			var names := {
				"none": "None",
				"halo": "Angel Halo",
				"headphones": "DJ Headphones",
				"crown": "Royal Crown",
				"beanie": "Street Beanie",
				"top_hat": "Classy Top Hat",
				"horns": "Cyber Horns",
				"antenna": "Robot Antenna"
			}
			for id: String in BeanHero.STUFF_LIST:
				var btn := Button.new()
				var display_name: String = names.get(id, id.capitalize())
				var is_sel: bool = (bean.stuff_id == id)
				btn.text = ("✓ " if is_sel else "") + display_name
				btn.custom_minimum_size = Vector2(180, 50)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if is_sel:
					btn.add_theme_color_override("font_color", CYAN)
				btn.pressed.connect(func() -> void:
					bean.set_stuff(id)
					_build_options())
				_options_container.add_child(btn)
		
		3:
			# Expressions
			_info_label.text = "Facial Expressions:"
			var names := {
				"normal": "Normal Focus",
				"happy": "Happy Curve",
				"cool": "Cool Narrowed",
				"wink": "Playful Wink"
			}
			for id: String in BeanHero.EXPRESSIONS:
				var btn := Button.new()
				var display_name: String = names.get(id, id.capitalize())
				var is_sel: bool = (bean.expression_id == id)
				btn.text = ("✓ " if is_sel else "") + display_name
				btn.custom_minimum_size = Vector2(180, 50)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if is_sel:
					btn.add_theme_color_override("font_color", CYAN)
				btn.pressed.connect(func() -> void:
					bean.set_expression(id)
					_build_options())
				_options_container.add_child(btn)

func _randomize() -> void:
	if not is_instance_valid(bean):
		return
	var colors: Array = BeanHero.COLORS.keys()
	bean.set_color(colors[randi() % colors.size()])
	bean.set_glasses(BeanHero.GLASSES_LIST[randi() % BeanHero.GLASSES_LIST.size()])
	bean.set_stuff(BeanHero.STUFF_LIST[randi() % BeanHero.STUFF_LIST.size()])
	bean.set_expression(BeanHero.EXPRESSIONS[randi() % BeanHero.EXPRESSIONS.size()])
	_build_options()

func open() -> void:
	visible = true
	_set_category(_category)

func close() -> void:
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
