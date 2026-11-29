class_name WeaponsPanel
extends Control
## Tactical Weapon Arsenal and Loadout Screen.
## Features:
## - Left Column: Active Loadout Slots (Slot 1, Slot 2, Slot 3, and Tactical Grenade).
##   Touch any slot to select it as the target for equipment.
## - Right Section: Weapon and Ordnance Arsenal with stylish gun icons.
##   Touch any unlocked weapon to set it into the selected slot.
## - Touch friendly with large hitboxes, visual target indicators, and
##   instant "ALREADY IN SLOT" warning if an equipped gun is selected.
## - Clean design matching CRACKED theme with NO currency dollar signs.

signal closed
signal practice_requested

const GOLD := Color(1.0, 0.82, 0.22)
const GOLD_MUTED := Color(0.85, 0.68, 0.18)
const CYAN := Color(0.2, 0.9, 1.0)
const WARNING_RED := Color(1.0, 0.35, 0.25)
const PANEL_DARK := Color(0.04, 0.06, 0.1, 0.95)
const CARD_BG := Color(0.08, 0.11, 0.16, 0.92)
const CARD_HOVER := Color(0.14, 0.18, 0.26, 0.95)
const CARD_EQUIPPED := Color(0.12, 0.16, 0.24, 0.98)
const BORDER_DEFAULT := Color(0.2, 0.25, 0.32, 0.75)
const BORDER_EQUIPPED := Color(1.0, 0.82, 0.25, 0.95)
const BORDER_SELECTED := Color(0.2, 0.9, 1.0, 1.0)

const WEAPONS_COLUMNS := [
	# Column 1: Light / Starter
	[
		{"id": "rifle", "name": "ASSAULT RIFLE", "role": "Automatic", "req": 0},
		{"id": "smg", "name": "SUBMACHINE GUN", "role": "High RPM", "req": 3},
		{"id": "burst", "name": "BURST RIFLE", "role": "3-Burst", "req": 8}
	],
	# Column 2: Mid-Tier & Scatter
	[
		{"id": "shotgun", "name": "PUMP SHOTGUN", "role": "8-Pellet Scatter", "req": 0},
		{"id": "lmg", "name": "HEAVY LMG", "role": "Suppression", "req": 15},
		{"id": "plasma", "name": "PLASMA CANNON", "role": "Splash Energy", "req": 25}
	],
	# Column 3: Rifles & Heavy Precision
	[
		{"id": "marksman", "name": "MARKSMAN RIFLE", "role": "Scoped Sniper", "req": 0},
		{"id": "railgun", "name": "RAILGUN", "role": "Linear Penetrator", "req": 35},
		{"id": "arc", "name": "ARC PROJECTOR", "role": "Tesla Chain", "req": 45}
	]
]

const GRENADES_ROW := [
	{"id": "frag", "name": "FRAG GRENADE", "role": "High Explosive", "req": 1},
	{"id": "emp", "name": "EMP GRENADE", "role": "Shield Disrupt", "req": 10},
	{"id": "incendiary", "name": "INCENDIARY", "role": "Area Denial", "req": 20}
]

var practice := false
var _selected_slot := 0 # 0, 1, 2 for gun slots; 3 for grenade
var _cards: Dictionary = {} # id -> PanelContainer
var _slot_cards: Array[PanelContainer] = []
var _grenade_slot_card: PanelContainer
var _coins_label: Label
var _practice_btn: Button
var _banner_label: Label

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer := 0.0
var _flashing_slot := -1
var _flash_timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Darkened Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.06, 0.88)
	add_child(bg)
	
	# Center Container
	var center_box := CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center_box)
	
	# Main Loadout & Arsenal Panel
	var main_panel := PanelContainer.new()
	main_panel.custom_minimum_size = Vector2(1040, 600)
	var bp_style := StyleBoxFlat.new()
	bp_style.bg_color = PANEL_DARK
	bp_style.border_color = Color(0.18, 0.32, 0.48, 0.8)
	bp_style.set_border_width_all(2)
	bp_style.set_corner_radius_all(6)
	bp_style.set_content_margin_all(14)
	main_panel.add_theme_stylebox_override("panel", bp_style)
	center_box.add_child(main_panel)
	
	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 8)
	main_panel.add_child(main_vbox)
	
	# Top Header Bar
	_build_header(main_vbox)
	
	# Interactive Toast / Warning Notice Banner
	_build_toast_banner(main_vbox)
	
	# Content Row: Left Slots (Loadout) + Right Arsenal (Catalog)
	var content_row := HBoxContainer.new()
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_row.add_theme_constant_override("separation", 16)
	main_vbox.add_child(content_row)
	
	# === LEFT: Loadout Slots ===
	_build_slots_column(content_row)
	
	# Vertical separator
	var sep := VSeparator.new()
	sep.modulate = Color(0.25, 0.35, 0.5, 0.5)
	content_row.add_child(sep)
	
	# === RIGHT: Weapons & Grenades Arsenal ===
	_build_arsenal_column(content_row)
	
	# Bottom Hint Footer
	_build_footer(main_vbox)
	
	set_process(true)
	_refresh()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_flashing_slot = -1
			_refresh()


func _build_header(parent: VBoxContainer) -> void:
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	parent.add_child(top_row)
	
	var icon_badge := TextureRect.new()
	icon_badge.texture = UiIcons.texture("armory")
	icon_badge.custom_minimum_size = Vector2(24, 24)
	icon_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_badge.modulate = GOLD
	top_row.add_child(icon_badge)
	
	_banner_label = Label.new()
	_banner_label.text = "TACTICAL ARSENAL // LOADOUT MATRIX"
	_banner_label.add_theme_font_size_override("font_size", 16)
	_banner_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	top_row.add_child(_banner_label)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	
	# Coins readout (Pure number, NO $)
	var coin_icon := TextureRect.new()
	coin_icon.texture = UiIcons.texture("coin")
	coin_icon.custom_minimum_size = Vector2(22, 22)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.modulate = GOLD
	top_row.add_child(coin_icon)
	
	_coins_label = Label.new()
	_coins_label.text = "0"
	_coins_label.add_theme_font_size_override("font_size", 16)
	_coins_label.add_theme_color_override("font_color", GOLD)
	top_row.add_child(_coins_label)
	
	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(10, 0)
	top_row.add_child(spacer2)
	
	_practice_btn = Button.new()
	_practice_btn.text = "PRACTICE BUILD: OFF"
	_practice_btn.custom_minimum_size = Vector2(160, 36)
	_practice_btn.pressed.connect(_toggle_practice)
	top_row.add_child(_practice_btn)
	
	var range_btn := Button.new()
	range_btn.text = "ENTER RANGE"
	range_btn.custom_minimum_size = Vector2(120, 36)
	range_btn.pressed.connect(func() -> void: practice_requested.emit())
	top_row.add_child(range_btn)
	
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(38, 36)
	close_btn.pressed.connect(close)
	top_row.add_child(close_btn)


func _build_toast_banner(parent: VBoxContainer) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.custom_minimum_size = Vector2(0, 32)
	
	var t_style := StyleBoxFlat.new()
	t_style.bg_color = Color(0.12, 0.06, 0.06, 0.95)
	t_style.border_color = WARNING_RED
	t_style.set_border_width_all(1)
	t_style.set_corner_radius_all(4)
	t_style.set_content_margin_all(4)
	_toast_panel.add_theme_stylebox_override("panel", t_style)
	parent.add_child(_toast_panel)
	
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	_toast_panel.add_child(_toast_lbl)


func _show_warning(msg: String) -> void:
	var style: StyleBoxFlat = _toast_panel.get_theme_stylebox("panel")
	style.bg_color = Color(0.18, 0.05, 0.05, 0.95)
	style.border_color = WARNING_RED
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.85))
	_toast_panel.visible = true
	_toast_timer = 2.8


func _show_notice(msg: String, color: Color) -> void:
	var style: StyleBoxFlat = _toast_panel.get_theme_stylebox("panel")
	style.bg_color = Color(0.04, 0.12, 0.16, 0.95)
	style.border_color = color
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	_toast_panel.visible = true
	_toast_timer = 2.2


func _flash_slot(slot_idx: int) -> void:
	_flashing_slot = slot_idx
	_flash_timer = 1.0
	_refresh()


func _build_slots_column(parent: HBoxContainer) -> void:
	var slot_vbox := VBoxContainer.new()
	slot_vbox.custom_minimum_size = Vector2(260, 0)
	slot_vbox.add_theme_constant_override("separation", 8)
	parent.add_child(slot_vbox)
	
	var slot_header := Label.new()
	slot_header.text = "EQUIPPED LOADOUT (TOUCH TO SELECT)"
	slot_header.add_theme_font_size_override("font_size", 12)
	slot_header.add_theme_color_override("font_color", CYAN)
	slot_vbox.add_child(slot_header)
	
	var slot_labels := ["SLOT 1 · PRIMARY", "SLOT 2 · SECONDARY", "SLOT 3 · HEAVY"]
	for slot_idx in 3:
		var scard := _create_slot_card(slot_idx, slot_labels[slot_idx])
		slot_vbox.add_child(scard)
		_slot_cards.append(scard)
	
	_grenade_slot_card = _create_grenade_slot_card()
	slot_vbox.add_child(_grenade_slot_card)
	
	var slot_footer := Label.new()
	slot_footer.text = "1. Touch slot on left\n2. Touch weapon on right"
	slot_footer.add_theme_font_size_override("font_size", 11)
	slot_footer.modulate = Color(1, 1, 1, 0.6)
	slot_vbox.add_child(slot_footer)


func _create_slot_card(slot_idx: int, title: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "slot_card_%d" % slot_idx
	card.custom_minimum_size = Vector2(260, 80)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = BORDER_DEFAULT
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)
	
	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.pressed.connect(func() -> void:
		_selected_slot = slot_idx
		Audio.play(&"ui_click")
		_show_notice("SELECTED %s — TOUCH A WEAPON TO EQUIP" % title, CYAN)
		_refresh())
	card.add_child(btn)
	
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)
	
	# Top line: slot title on left, select indicator on right
	var top := HBoxContainer.new()
	vbox.add_child(top)
	
	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", CYAN)
	top.add_child(title_lbl)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	
	var target_tag := Label.new()
	target_tag.name = "TargetTag"
	target_tag.text = ""
	target_tag.add_theme_font_size_override("font_size", 10)
	target_tag.add_theme_color_override("font_color", GOLD)
	top.add_child(target_tag)
	
	# Center line: Gun Icon + Gun Name
	var center_row := HBoxContainer.new()
	center_row.add_theme_constant_override("separation", 10)
	vbox.add_child(center_row)
	
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiIcons.texture("gun_rifle")
	icon.custom_minimum_size = Vector2(48, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = GOLD
	center_row.add_child(icon)
	
	var name_lbl := Label.new()
	name_lbl.name = "GunName"
	name_lbl.text = "EMPTY"
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	center_row.add_child(name_lbl)
	
	card.set_meta("name_lbl", name_lbl)
	card.set_meta("icon", icon)
	card.set_meta("target_tag", target_tag)
	return card


func _create_grenade_slot_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "grenade_slot_card"
	card.custom_minimum_size = Vector2(260, 80)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = BORDER_DEFAULT
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)
	
	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.pressed.connect(func() -> void:
		_selected_slot = 3
		Audio.play(&"ui_click")
		_show_notice("SELECTED TACTICAL SLOT — TOUCH A GRENADE TO EQUIP", Color(1.0, 0.4, 0.7))
		_refresh())
	card.add_child(btn)
	
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)
	
	var top := HBoxContainer.new()
	vbox.add_child(top)
	
	var title_lbl := Label.new()
	title_lbl.text = "TACTICAL · GRENADE"
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.4, 0.7))
	top.add_child(title_lbl)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	
	var target_tag := Label.new()
	target_tag.name = "TargetTag"
	target_tag.text = ""
	target_tag.add_theme_font_size_override("font_size", 10)
	target_tag.add_theme_color_override("font_color", GOLD)
	top.add_child(target_tag)
	
	var center_row := HBoxContainer.new()
	center_row.add_theme_constant_override("separation", 10)
	vbox.add_child(center_row)
	
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiIcons.texture("gun_frag")
	icon.custom_minimum_size = Vector2(48, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = Color(1.0, 0.4, 0.7)
	center_row.add_child(icon)
	
	var nade_lbl := Label.new()
	nade_lbl.name = "NadeName"
	nade_lbl.text = "EMPTY"
	nade_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nade_lbl.add_theme_font_size_override("font_size", 14)
	nade_lbl.add_theme_color_override("font_color", Color.WHITE)
	center_row.add_child(nade_lbl)
	
	card.set_meta("nade_lbl", nade_lbl)
	card.set_meta("icon", icon)
	card.set_meta("target_tag", target_tag)
	return card


func _build_arsenal_column(parent: HBoxContainer) -> void:
	var arsenal_vbox := VBoxContainer.new()
	arsenal_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arsenal_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arsenal_vbox.add_theme_constant_override("separation", 8)
	parent.add_child(arsenal_vbox)
	
	# Weapons Category Titles
	var col_header := HBoxContainer.new()
	col_header.add_theme_constant_override("separation", 10)
	arsenal_vbox.add_child(col_header)
	
	var col_titles := ["1  Light / CQB", "2  Scatter & Heavy", "3  Rifles & Energy"]
	for title in col_titles:
		var lbl := Label.new()
		lbl.text = title
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
		col_header.add_child(lbl)
	
	# 3 Weapons Columns Grid
	var columns_row := HBoxContainer.new()
	columns_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns_row.add_theme_constant_override("separation", 10)
	arsenal_vbox.add_child(columns_row)
	
	for col_idx in 3:
		var col_vbox := VBoxContainer.new()
		col_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_vbox.add_theme_constant_override("separation", 8)
		columns_row.add_child(col_vbox)
		
		var weapons_list: Array = WEAPONS_COLUMNS[col_idx]
		for row_idx in weapons_list.size():
			var winfo: Dictionary = weapons_list[row_idx]
			var card := _create_weapon_card(winfo, row_idx + 1)
			col_vbox.add_child(card)
			_cards[winfo.id] = card
	
	# Grenades Section
	var nade_lbl := Label.new()
	nade_lbl.text = "TACTICAL ORDNANCE (GRENADES)"
	nade_lbl.add_theme_font_size_override("font_size", 12)
	nade_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
	arsenal_vbox.add_child(nade_lbl)
	
	var nade_row := HBoxContainer.new()
	nade_row.add_theme_constant_override("separation", 10)
	arsenal_vbox.add_child(nade_row)
	
	for i in GRENADES_ROW.size():
		var ninfo: Dictionary = GRENADES_ROW[i]
		var card := _create_grenade_card(ninfo, i + 1)
		nade_row.add_child(card)
		_cards[ninfo.id] = card


func _create_weapon_card(winfo: Dictionary, index: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "card_" + winfo.id
	card.custom_minimum_size = Vector2(210, 76)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = BORDER_DEFAULT
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", style)
	
	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.pressed.connect(func() -> void: _on_weapon_clicked(winfo.id))
	card.add_child(btn)
	
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)
	
	# Top line: number shortcut on left, name on right
	var top := HBoxContainer.new()
	vbox.add_child(top)
	
	var num := Label.new()
	num.text = str(index)
	num.add_theme_font_size_override("font_size", 11)
	num.modulate = Color(1, 1, 1, 0.45)
	top.add_child(num)
	
	var name_lbl := Label.new()
	name_lbl.name = "Name"
	name_lbl.text = winfo.name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	top.add_child(name_lbl)
	
	# Center: Specific Gun Silhouette SVG Icon
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiIcons.texture("gun_" + winfo.id)
	icon.custom_minimum_size = Vector2(48, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = GOLD
	vbox.add_child(icon)
	
	# Bottom line: Role on left, Status on right (NO $)
	var btm := HBoxContainer.new()
	vbox.add_child(btm)
	
	var role_lbl := Label.new()
	role_lbl.name = "Role"
	role_lbl.text = winfo.role
	role_lbl.add_theme_font_size_override("font_size", 11)
	role_lbl.modulate = Color(1, 1, 1, 0.5)
	btm.add_child(role_lbl)
	
	var status_lbl := Label.new()
	status_lbl.name = "Status"
	status_lbl.text = "READY"
	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", GOLD_MUTED)
	btm.add_child(status_lbl)
	
	card.set_meta("name_lbl", name_lbl)
	card.set_meta("status_lbl", status_lbl)
	card.set_meta("icon", icon)
	return card


func _create_grenade_card(ninfo: Dictionary, index: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "card_" + ninfo.id
	card.custom_minimum_size = Vector2(210, 68)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = BORDER_DEFAULT
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", style)
	
	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.pressed.connect(func() -> void: _on_grenade_clicked(ninfo.id))
	card.add_child(btn)
	
	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)
	
	var top := HBoxContainer.new()
	vbox.add_child(top)
	
	var num := Label.new()
	num.text = str(index)
	num.add_theme_font_size_override("font_size", 11)
	num.modulate = Color(1, 1, 1, 0.45)
	top.add_child(num)
	
	var name_lbl := Label.new()
	name_lbl.name = "Name"
	name_lbl.text = ninfo.name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	top.add_child(name_lbl)
	
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiIcons.texture("gun_" + ninfo.id)
	icon.custom_minimum_size = Vector2(40, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = Color(1.0, 0.4, 0.7)
	vbox.add_child(icon)
	
	var btm := HBoxContainer.new()
	vbox.add_child(btm)
	
	var role_lbl := Label.new()
	role_lbl.name = "Role"
	role_lbl.text = ninfo.role
	role_lbl.add_theme_font_size_override("font_size", 11)
	role_lbl.modulate = Color(1, 1, 1, 0.5)
	btm.add_child(role_lbl)
	
	var status_lbl := Label.new()
	status_lbl.name = "Status"
	status_lbl.text = "READY"
	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", GOLD_MUTED)
	btm.add_child(status_lbl)
	
	card.set_meta("name_lbl", name_lbl)
	card.set_meta("status_lbl", status_lbl)
	card.set_meta("icon", icon)
	return card


func _build_footer(parent: VBoxContainer) -> void:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 24)
	parent.add_child(footer)
	
	var hint1 := Label.new()
	hint1.text = "◀ [1] TOUCH A SLOT ON LEFT"
	hint1.add_theme_font_size_override("font_size", 12)
	hint1.add_theme_color_override("font_color", CYAN)
	footer.add_child(hint1)
	
	var hint2 := Label.new()
	hint2.text = "▶ [2] TOUCH WEAPON TO EQUIP"
	hint2.add_theme_font_size_override("font_size", 12)
	hint2.add_theme_color_override("font_color", GOLD)
	footer.add_child(hint2)
	
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	
	var hint3 := Label.new()
	hint3.text = "[ESC] BACK"
	hint3.add_theme_font_size_override("font_size", 12)
	hint3.modulate = Color(1, 1, 1, 0.6)
	footer.add_child(hint3)


func _on_weapon_clicked(id: String) -> void:
	var guns: Array = (Progress.practice_guns if practice else Progress.guns).duplicate()
	while guns.size() < 3:
		guns.append(Arsenal.DEFAULT[guns.size()])
	
	# Check if the gun is ALREADY equipped in any slot
	var existing_idx: int = guns.find(id)
	if existing_idx != -1:
		_show_warning("⚠ %s IS ALREADY EQUIPPED IN SLOT %d!" % [_get_gun_display_name(id), existing_idx + 1])
		_flash_slot(existing_idx)
		return
	
	# Check if the gun is unlocked
	var unlocked: bool = practice or Arsenal.available(id, Progress.clears)
	if not unlocked:
		var req: int = int(Arsenal.GUNS.get(id, 0))
		_show_warning("🔒 %s IS LOCKED (REQUIRES %d CAMPAIGN CLEARS)" % [_get_gun_display_name(id), req])
		return
	
	# Equip into the selected target slot
	var target_slot := _selected_slot if _selected_slot < 3 else 0
	guns[target_slot] = id
	
	var active_skills: Array = Progress.practice_active if practice else Progress.active
	var nade: String = Progress.practice_grenade if practice else Progress.grenade
	Progress.select_build(active_skills, guns, nade, practice)
	
	Audio.play(&"ui_click")
	_show_notice("✓ EQUIPPED %s TO SLOT %d" % [_get_gun_display_name(id), target_slot + 1], CYAN)
	
	# Step to the next slot for quick loadout configuration
	_selected_slot = (target_slot + 1) % 3
	_refresh()


func _on_grenade_clicked(id: String) -> void:
	var nade: String = Progress.practice_grenade if practice else Progress.grenade
	if nade == id:
		_show_warning("⚠ %s IS ALREADY EQUIPPED IN TACTICAL SLOT!" % _get_gun_display_name(id))
		_flash_slot(3)
		return
	
	var unlocked: bool = practice or Arsenal.available(id, Progress.clears)
	if not unlocked:
		var req: int = int(Arsenal.GRENADES.get(id, 0))
		_show_warning("🔒 %s IS LOCKED (REQUIRES %d CAMPAIGN CLEARS)" % [_get_gun_display_name(id), req])
		return
	
	var guns: Array = Progress.practice_guns if practice else Progress.guns
	var active_skills: Array = Progress.practice_active if practice else Progress.active
	Progress.select_build(active_skills, guns, id, practice)
	
	Audio.play(&"ui_click")
	_show_notice("✓ EQUIPPED %s TO TACTICAL SLOT" % _get_gun_display_name(id), Color(1.0, 0.4, 0.7))
	_selected_slot = 3
	_refresh()


func _toggle_practice() -> void:
	practice = not practice
	_practice_btn.text = "PRACTICE BUILD: ON" if practice else "PRACTICE BUILD: OFF"
	_practice_btn.add_theme_color_override("font_color", Color(1, 0.4, 0.7) if practice else Color.WHITE)
	_refresh()


func prepare_campaign() -> void:
	if practice:
		practice = false
		_practice_btn.text = "PRACTICE BUILD: OFF"
		_practice_btn.add_theme_color_override("font_color", Color.WHITE)
		Game.notice = "PRACTICE BUILD IS TURNED OFF"


func _refresh() -> void:
	var guns: Array = Progress.practice_guns if practice else Progress.guns
	var nade: String = Progress.practice_grenade if practice else Progress.grenade
	
	# Update Coins readout (Pure number, NO $)
	if is_instance_valid(_coins_label):
		_coins_label.text = str(Progress.ledger.coins)
	
	# Update Slot cards
	for i in 3:
		var scard: PanelContainer = _slot_cards[i]
		var style: StyleBoxFlat = scard.get_theme_stylebox("panel")
		var gun_id: String = guns[i] if i < guns.size() else "rifle"
		var is_selected: bool = (_selected_slot == i)
		var is_flashing: bool = (_flashing_slot == i)
		
		if is_flashing:
			style.bg_color = Color(0.25, 0.08, 0.08, 0.98)
			style.border_color = WARNING_RED
			style.set_border_width_all(3)
		elif is_selected:
			style.bg_color = Color(0.1, 0.16, 0.25, 0.95)
			style.border_color = BORDER_SELECTED
			style.set_border_width_all(2)
		else:
			style.bg_color = CARD_BG
			style.border_color = BORDER_DEFAULT
			style.set_border_width_all(1)
		
		if scard.has_meta("name_lbl"):
			var lbl: Label = scard.get_meta("name_lbl")
			lbl.text = _get_gun_display_name(gun_id)
		
		if scard.has_meta("icon"):
			var icon: TextureRect = scard.get_meta("icon")
			icon.texture = UiIcons.texture("gun_" + gun_id)
			icon.modulate = WARNING_RED if is_flashing else (CYAN if is_selected else GOLD)
		
		if scard.has_meta("target_tag"):
			var tag: Label = scard.get_meta("target_tag")
			if is_flashing:
				tag.text = "⚠ ALREADY USED"
				tag.add_theme_color_override("font_color", WARNING_RED)
			elif is_selected:
				tag.text = "▶ TARGET"
				tag.add_theme_color_override("font_color", CYAN)
			else:
				tag.text = ""
	
	# Update Grenade Slot Card
	if is_instance_valid(_grenade_slot_card):
		var g_style: StyleBoxFlat = _grenade_slot_card.get_theme_stylebox("panel")
		var is_g_selected: bool = (_selected_slot == 3)
		var is_g_flashing: bool = (_flashing_slot == 3)
		if is_g_flashing:
			g_style.bg_color = Color(0.25, 0.08, 0.08, 0.98)
			g_style.border_color = WARNING_RED
			g_style.set_border_width_all(3)
		elif is_g_selected:
			g_style.bg_color = Color(0.18, 0.1, 0.2, 0.95)
			g_style.border_color = Color(1.0, 0.4, 0.7)
			g_style.set_border_width_all(2)
		else:
			g_style.bg_color = CARD_BG
			g_style.border_color = BORDER_DEFAULT
			g_style.set_border_width_all(1)
		
		if _grenade_slot_card.has_meta("nade_lbl"):
			var nade_lbl: Label = _grenade_slot_card.get_meta("nade_lbl")
			nade_lbl.text = _get_gun_display_name(nade)
		
		if _grenade_slot_card.has_meta("icon"):
			var g_icon: TextureRect = _grenade_slot_card.get_meta("icon")
			g_icon.texture = UiIcons.texture("gun_" + nade) if not nade.is_empty() else UiIcons.texture("gun_frag")
			g_icon.modulate = WARNING_RED if is_g_flashing else Color(1.0, 0.4, 0.7)
		
		if _grenade_slot_card.has_meta("target_tag"):
			var g_tag: Label = _grenade_slot_card.get_meta("target_tag")
			if is_g_flashing:
				g_tag.text = "⚠ ALREADY USED"
				g_tag.add_theme_color_override("font_color", WARNING_RED)
			elif is_g_selected:
				g_tag.text = "▶ TARGET"
				g_tag.add_theme_color_override("font_color", Color(1.0, 0.4, 0.7))
			else:
				g_tag.text = ""
	
	# Update Weapon cards styling
	for col in WEAPONS_COLUMNS:
		for winfo: Dictionary in col:
			var id: String = winfo.id
			if not _cards.has(id):
				continue
			var card: PanelContainer = _cards[id]
			var style: StyleBoxFlat = card.get_theme_stylebox("panel")
			var unlocked: bool = practice or Arsenal.available(id, Progress.clears)
			var slot_idx: int = guns.find(id)
			var is_equipped: bool = (slot_idx != -1)
			
			if not card.has_meta("status_lbl") or not card.has_meta("name_lbl"):
				continue
			var status_lbl: Label = card.get_meta("status_lbl")
			var name_lbl: Label = card.get_meta("name_lbl")
			
			if not unlocked:
				style.bg_color = Color(0.06, 0.07, 0.09, 0.6)
				style.border_color = Color(0.2, 0.2, 0.2, 0.4)
				status_lbl.text = "🔒 CLEARS %d" % winfo.req
				status_lbl.add_theme_color_override("font_color", Color(0.9, 0.35, 0.35))
				name_lbl.modulate.a = 0.5
			elif is_equipped:
				style.bg_color = CARD_EQUIPPED
				style.border_color = BORDER_EQUIPPED
				style.set_border_width_all(2)
				status_lbl.text = "SLOT %d" % (slot_idx + 1)
				status_lbl.add_theme_color_override("font_color", GOLD)
				name_lbl.modulate.a = 1.0
			else:
				style.bg_color = CARD_BG
				style.border_color = BORDER_DEFAULT
				style.set_border_width_all(1)
				status_lbl.text = "READY"
				status_lbl.add_theme_color_override("font_color", GOLD_MUTED)
				name_lbl.modulate.a = 1.0
	
	# Update Grenade cards styling
	for ninfo: Dictionary in GRENADES_ROW:
		var id: String = ninfo.id
		if not _cards.has(id):
			continue
		var card: PanelContainer = _cards[id]
		var style: StyleBoxFlat = card.get_theme_stylebox("panel")
		var unlocked: bool = practice or Arsenal.available(id, Progress.clears)
		var is_equipped: bool = (id == nade)
		
		if not card.has_meta("status_lbl") or not card.has_meta("name_lbl"):
			continue
		var status_lbl: Label = card.get_meta("status_lbl")
		var name_lbl: Label = card.get_meta("name_lbl")
		
		if not unlocked:
			style.bg_color = Color(0.06, 0.07, 0.09, 0.6)
			style.border_color = Color(0.2, 0.2, 0.2, 0.4)
			status_lbl.text = "🔒 CLEARS %d" % ninfo.req
			status_lbl.add_theme_color_override("font_color", Color(0.9, 0.35, 0.35))
			name_lbl.modulate.a = 0.5
		elif is_equipped:
			style.bg_color = CARD_EQUIPPED
			style.border_color = Color(1.0, 0.4, 0.7)
			style.set_border_width_all(2)
			status_lbl.text = "EQUIPPED"
			status_lbl.add_theme_color_override("font_color", Color(1.0, 0.5, 0.8))
			name_lbl.modulate.a = 1.0
		else:
			style.bg_color = CARD_BG
			style.border_color = BORDER_DEFAULT
			style.set_border_width_all(1)
			status_lbl.text = "READY"
			status_lbl.add_theme_color_override("font_color", GOLD_MUTED)
			name_lbl.modulate.a = 1.0


func _get_gun_display_name(id: String) -> String:
	match id:
		"rifle": return "ASSAULT RIFLE"
		"shotgun": return "PUMP SHOTGUN"
		"marksman": return "MARKSMAN RIFLE"
		"smg": return "SUBMACHINE GUN"
		"burst": return "BURST RIFLE"
		"lmg": return "HEAVY LMG"
		"plasma": return "PLASMA CANNON"
		"railgun": return "RAILGUN"
		"arc": return "ARC PROJECTOR"
		"frag": return "FRAG GRENADE"
		"emp": return "EMP GRENADE"
		"incendiary": return "INCENDIARY"
		_: return id.to_upper()


func open(for_practice := false) -> void:
	practice = for_practice
	_practice_btn.text = "PRACTICE BUILD: ON" if practice else "PRACTICE BUILD: OFF"
	_practice_btn.add_theme_color_override("font_color", Color(1, 0.4, 0.7) if practice else Color.WHITE)
	_selected_slot = 0
	_toast_panel.visible = false
	_flashing_slot = -1
	visible = true
	_refresh()


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
