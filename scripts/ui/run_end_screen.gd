class_name RunEndScreen
extends Control
## Shared full-screen animated cyber-cosmic shell for end-of-run screens
## (LevelCleared and RunFailed): animated backdrop, glowing card container,
## stat cards, pill badges, and touch-friendly action buttons.

signal action(id: StringName)

const GOLD := Color(1.0, 0.82, 0.22)
const CYAN := Color(0.2, 0.9, 1.0)
const MAGENTA := Color(1.0, 0.2, 0.65)
const CRIMSON := Color(1.0, 0.22, 0.32)
const PANEL_DARK := Color(0.04, 0.06, 0.11, 0.94)
const CARD_BG := Color(0.07, 0.1, 0.16, 0.95)


class _Backdrop extends Control:
	var trim := Color(0.2, 0.9, 1.0)
	var accent := Color(1.0, 0.2, 0.65)
	var sky := Color(0.04, 0.02, 0.09)
	var seed_value := 1
	var spin_scale := 1.0

	var _stars: Array[Dictionary] = []
	var _time := 0.0
	var _redraw_wait := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 4099 * seed_value + 71
		for i in 68:
			var tint := Color.WHITE.lerp(trim, rng.randf_range(0.0, 0.55))
			if i % 5 == 0:
				tint = Color.WHITE.lerp(accent, rng.randf_range(0.2, 0.65))
			_stars.append({
				"uv": Vector2(rng.randf(), rng.randf()),
				"r": rng.randf_range(1.0, 2.8),
				"phase": rng.randf() * TAU,
				"speed": rng.randf_range(1.2, 2.8),
				"color": tint,
			})

	func _process(delta: float) -> void:
		_time += delta
		_redraw_wait -= delta
		if _redraw_wait <= 0.0:
			_redraw_wait = 1.0 / 30.0
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var base := Color(0.02, 0.028, 0.065).lerp(sky, 0.55)
		draw_rect(rect, base)

		# Subtle horizon/cyber grid lines at the lower half.
		var horizon_y := size.y * 0.58
		var grid_color := Color(trim, 0.07)
		var cols := 12
		for i in range(-cols, cols + 1):
			var t := float(i) / float(cols)
			var top_pt := Vector2(size.x * 0.5 + t * size.x * 0.18, horizon_y)
			var bot_pt := Vector2(size.x * 0.5 + t * size.x * 0.95, size.y)
			draw_line(top_pt, bot_pt, grid_color, 1.0, true)
		for row in 6:
			var f := pow(float(row + 1) / 6.0, 1.6)
			var y := lerpf(horizon_y, size.y, f)
			draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(trim, 0.05 + 0.04 * f), 1.0, true)

		# Atmospheric nebula & center star halo.
		var center := size * 0.5
		var pulse := 0.88 + 0.12 * sin(_time * 1.8)
		for i in 4:
			var f := float(4 - i) / 4.0
			draw_circle(Vector2(size.x * 0.18, size.y * 0.22), size.y * 0.48 * f, Color(trim, 0.016))
			draw_circle(Vector2(size.x * 0.84, size.y * 0.78), size.y * 0.50 * f, Color(accent, 0.016))
		for i in 5:
			var r := (420.0 - i * 68.0) * pulse
			draw_circle(center, r, Color(trim, 0.022 + i * 0.012))

		# Rotating outer orbital arcs behind the card.
		var ring_r := minf(size.x, size.y) * 0.44
		var rot_a := _time * 0.14 * spin_scale
		var rot_b := -_time * 0.10 * spin_scale
		draw_arc(center, ring_r, rot_a, rot_a + PI * 0.72, 48, Color(trim, 0.16), 2.0, true)
		draw_arc(center, ring_r, rot_a + PI, rot_a + PI * 1.72, 48, Color(trim, 0.16), 2.0, true)
		draw_arc(center, ring_r * 0.86, rot_b, rot_b + PI * 0.55, 40, Color(accent, 0.13), 1.5, true)
		draw_arc(center, ring_r * 0.86, rot_b + PI, rot_b + PI * 1.55, 40, Color(accent, 0.13), 1.5, true)

		# Twinkling stars.
		for s: Dictionary in _stars:
			var pos: Vector2 = (s["uv"] as Vector2) * size
			var twinkle := 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
			var col: Color = s["color"]
			col.a = twinkle * 0.85
			draw_circle(pos, float(s["r"]), col)

		# Crisp cyber corner brackets.
		var pad := 22.0
		var arm := 34.0
		var corner_col := Color(trim, 0.45)
		draw_line(Vector2(pad, pad), Vector2(pad + arm, pad), corner_col, 2.0)
		draw_line(Vector2(pad, pad), Vector2(pad, pad + arm), corner_col, 2.0)
		draw_line(Vector2(size.x - pad, pad), Vector2(size.x - pad - arm, pad), corner_col, 2.0)
		draw_line(Vector2(size.x - pad, pad), Vector2(size.x - pad, pad + arm), corner_col, 2.0)
		draw_line(Vector2(pad, size.y - pad), Vector2(pad + arm, size.y - pad), corner_col, 2.0)
		draw_line(Vector2(pad, size.y - pad), Vector2(pad, size.y - pad - arm), corner_col, 2.0)
		draw_line(Vector2(size.x - pad, size.y - pad), Vector2(size.x - pad - arm, size.y - pad), corner_col, 2.0)
		draw_line(Vector2(size.x - pad, size.y - pad), Vector2(size.x - pad, size.y - pad - arm), corner_col, 2.0)


func _build_shell(trim: Color, accent: Color, sky: Color, seed_value: int, spin_scale := 1.0) -> Dictionary:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP

	var backdrop := _Backdrop.new()
	backdrop.trim = trim
	backdrop.accent = accent
	backdrop.sky = sky
	backdrop.seed_value = seed_value
	backdrop.spin_scale = spin_scale
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = PANEL_DARK
	card_style.border_color = Color(trim, 0.85)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(14)
	card_style.content_margin_left = 36
	card_style.content_margin_right = 36
	card_style.content_margin_top = 28
	card_style.content_margin_bottom = 28
	card_style.shadow_color = Color(trim, 0.3)
	card_style.shadow_size = 24
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	return {"card": card, "vbox": vbox}


func _animate_in(card: PanelContainer) -> void:
	card.modulate.a = 0.0
	card.scale = Vector2(0.93, 0.93)
	card.resized.connect(func() -> void: card.pivot_offset = card.size * 0.5)
	var tween := create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.25).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_header(parent: VBoxContainer, icon_name: String, subtitle: String, title: String, trim: Color, accent: Color, title_size := 52) -> void:
	var header_box := VBoxContainer.new()
	header_box.alignment = BoxContainer.ALIGNMENT_CENTER
	header_box.add_theme_constant_override("separation", 8)
	parent.add_child(header_box)

	var emblem_frame := PanelContainer.new()
	emblem_frame.custom_minimum_size = Vector2(68, 68)
	emblem_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var em_style := StyleBoxFlat.new()
	em_style.bg_color = Color(trim.r * 0.16, trim.g * 0.16, trim.b * 0.20, 0.95)
	em_style.border_color = trim
	em_style.set_border_width_all(2)
	em_style.set_corner_radius_all(34)
	em_style.set_content_margin_all(12)
	em_style.shadow_color = Color(trim, 0.4)
	em_style.shadow_size = 10
	emblem_frame.add_theme_stylebox_override("panel", em_style)
	header_box.add_child(emblem_frame)

	var emblem_icon := TextureRect.new()
	emblem_icon.texture = UiIcons.texture(icon_name)
	emblem_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem_icon.modulate = Color.WHITE.lerp(trim, 0.35)
	emblem_frame.add_child(emblem_icon)

	var sub_lbl := Label.new()
	sub_lbl.text = subtitle
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", trim.lightened(0.35))
	header_box.add_child(sub_lbl)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", title_size)
	title_lbl.add_theme_color_override("font_color", Color.WHITE.lerp(trim, 0.2))
	title_lbl.add_theme_color_override("font_outline_color", accent)
	title_lbl.add_theme_constant_override("outline_size", 6)
	parent.add_child(title_lbl)


func _pill(text: String, tint: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(tint.r * 0.14, tint.g * 0.14, tint.b * 0.14, 0.92)
	style.border_color = Color(tint, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", tint)
	pill.add_child(lbl)
	return pill


func _stat_card(label_text: String, value_text: String, icon_name: String, tint: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(190, 82)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = Color(tint, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var icon := TextureRect.new()
	icon.texture = UiIcons.texture(icon_name)
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = tint
	row.add_child(icon)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)

	var k_lbl := Label.new()
	k_lbl.text = label_text
	k_lbl.add_theme_font_size_override("font_size", 11)
	k_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 0.75))
	col.add_child(k_lbl)

	var v_lbl := Label.new()
	v_lbl.text = value_text
	v_lbl.add_theme_font_size_override("font_size", 24)
	v_lbl.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(v_lbl)

	return panel


func _action_button(text: String, id: StringName, icon_name: String, tint: Color, primary: bool) -> PanelContainer:
	var container := PanelContainer.new()
	container.custom_minimum_size = Vector2(220 if primary else 164, 62)

	var base_bg := Color(tint.r * 0.15, tint.g * 0.12, tint.b * 0.10, 0.98) if primary else Color(0.06, 0.09, 0.15, 0.96)
	var hover_bg := Color(tint.r * 0.24, tint.g * 0.19, tint.b * 0.15, 0.98) if primary else Color(0.12, 0.17, 0.26, 0.98)
	var style := StyleBoxFlat.new()
	style.bg_color = base_bg
	style.border_color = tint if primary else Color(tint, 0.75)
	style.set_border_width_all(2 if primary else 1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	if primary:
		style.shadow_color = Color(tint, 0.35)
		style.shadow_size = 12
	container.add_theme_stylebox_override("panel", style)

	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func() -> void:
		Audio.play(&"ui_click")
		action.emit(id))
	btn.mouse_entered.connect(func() -> void:
		style.bg_color = hover_bg
		style.border_color = Color.WHITE)
	btn.mouse_exited.connect(func() -> void:
		style.bg_color = base_bg
		style.border_color = tint if primary else Color(tint, 0.75))
	container.add_child(btn)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	container.add_child(row)

	if not icon_name.is_empty():
		var icon := TextureRect.new()
		icon.texture = UiIcons.texture(icon_name)
		icon.custom_minimum_size = Vector2(22, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = tint
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 20 if primary else 18)
	lbl.add_theme_color_override("font_color", tint if primary else Color.WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	return container


func _format_number(n: int) -> String:
	if n < 1000:
		return str(n)
	var s := str(n)
	var res := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		res = s[i] + res
		count += 1
		if count % 3 == 0 and i > 0:
			res = "," + res
	return res
