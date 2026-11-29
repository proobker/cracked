class_name SkillsPanel
extends Control
## Dedicated Skill Tree and Upgrades management screen ("Inventory").
## Restyled to match the Tactical Arsenal / Loadout Matrix UI:
## - Left Column: Equipped Active Skills Slots with touch interaction.
## - Right Section: Cybernetic Tree with branch tabs, zoom controls, and Inspector.
## - Clean design matching CRACKED theme with NO currency dollar signs.

signal closed

const GOLD := Color(1.0, 0.82, 0.22)
const CYAN := Color(0.2, 0.9, 1.0)
const WARNING_RED := Color(1.0, 0.35, 0.25)
const PANEL_DARK := Color(0.04, 0.06, 0.1, 0.95)
const CARD_BG := Color(0.08, 0.11, 0.16, 0.92)
const BORDER_DEFAULT := Color(0.2, 0.25, 0.32, 0.75)
const BORDER_SELECTED := Color(0.2, 0.9, 1.0, 1.0)

const Armory = preload("res://scripts/ui/armory.gd")

var practice := false
var _branch := 0
var _selected := "swap_speed"

var _level_lbl: Label
var _xp_bar: ProgressBar
var _coins_lbl: Label
var _slot_pips: Armory.Pips
var _tree: SkillTree
var _practice_btn: Button

var _active_slots_box: VBoxContainer
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer := 0.0

var _icon: TextureRect
var _title: Label
var _rank: Armory.Pips
var _detail: Label
var _stats: Label
var _notice: Label
var _buy: Button
var _equip: Button
var _fit: Button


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
	
	# Main PanelContainer matching WeaponsPanel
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
	
	# Header
	_build_header(main_vbox)
	
	# Toast Notification Banner
	_build_toast_banner(main_vbox)
	
	# Content Row: Left Slots (Active Skills) + Right Tree & Inspector
	var content_row := HBoxContainer.new()
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_row.add_theme_constant_override("separation", 14)
	main_vbox.add_child(content_row)
	
	# === LEFT: Active Skills Slots ===
	_build_slots_column(content_row)
	
	# Vertical separator
	var sep := VSeparator.new()
	sep.modulate = Color(0.25, 0.35, 0.5, 0.5)
	content_row.add_child(sep)
	
	# === RIGHT: Tree & Inspector ===
	_build_tree_column(content_row)
	
	set_process(true)
	_refresh()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


func _build_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	parent.add_child(header)
	
	var icon_badge := TextureRect.new()
	icon_badge.texture = UiIcons.texture("power")
	icon_badge.custom_minimum_size = Vector2(24, 24)
	icon_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_badge.modulate = CYAN
	header.add_child(icon_badge)
	
	var title_lbl := Label.new()
	title_lbl.text = "CYBERNETIC MATRIX // SKILLS & PASSIVES"
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	header.add_child(title_lbl)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	
	# XP & Level
	var xp_icon := TextureRect.new()
	xp_icon.texture = UiIcons.texture("xp")
	xp_icon.custom_minimum_size = Vector2(20, 20)
	xp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	xp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	xp_icon.modulate = CYAN
	header.add_child(xp_icon)
	
	_level_lbl = Label.new()
	_level_lbl.add_theme_font_size_override("font_size", 15)
	_level_lbl.add_theme_color_override("font_color", CYAN)
	header.add_child(_level_lbl)
	
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(100, 10)
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = CYAN
	xp_fill.set_corner_radius_all(4)
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	var xp_track := StyleBoxFlat.new()
	xp_track.bg_color = Color(1, 1, 1, 0.1)
	xp_track.set_corner_radius_all(4)
	_xp_bar.add_theme_stylebox_override("background", xp_track)
	header.add_child(_xp_bar)
	
	# Coins (Pure number, NO $)
	var coin_icon := TextureRect.new()
	coin_icon.texture = UiIcons.texture("coin")
	coin_icon.custom_minimum_size = Vector2(20, 20)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.modulate = GOLD
	header.add_child(coin_icon)
	
	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 15)
	_coins_lbl.add_theme_color_override("font_color", GOLD)
	header.add_child(_coins_lbl)
	
	_slot_pips = Armory.Pips.new()
	_slot_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_slot_pips)
	
	_practice_btn = Button.new()
	_practice_btn.text = "PRACTICE: OFF"
	_practice_btn.custom_minimum_size = Vector2(140, 36)
	_practice_btn.pressed.connect(_toggle_practice)
	header.add_child(_practice_btn)
	
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(38, 36)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)


func _build_toast_banner(parent: VBoxContainer) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.custom_minimum_size = Vector2(0, 30)
	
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
	_toast_lbl.add_theme_font_size_override("font_size", 12)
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


func _build_slots_column(parent: HBoxContainer) -> void:
	var left_vbox := VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(250, 0)
	left_vbox.add_theme_constant_override("separation", 8)
	parent.add_child(left_vbox)
	
	var slot_header := Label.new()
	slot_header.text = "ACTIVE SKILLS LOADOUT"
	slot_header.add_theme_font_size_override("font_size", 12)
	slot_header.add_theme_color_override("font_color", CYAN)
	left_vbox.add_child(slot_header)
	
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vbox.add_child(scroll)
	
	_active_slots_box = VBoxContainer.new()
	_active_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_slots_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_active_slots_box)
	
	var slot_footer := Label.new()
	slot_footer.text = "Touch active skill to inspect\nor DEACTIVATE below."
	slot_footer.add_theme_font_size_override("font_size", 11)
	slot_footer.modulate = Color(1, 1, 1, 0.6)
	left_vbox.add_child(slot_footer)


func _build_tree_column(parent: HBoxContainer) -> void:
	var tree_vbox := VBoxContainer.new()
	tree_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_vbox.add_theme_constant_override("separation", 8)
	parent.add_child(tree_vbox)
	
	# Branch Selection and Controls Row
	var branch_row := HBoxContainer.new()
	branch_row.add_theme_constant_override("separation", 8)
	tree_vbox.add_child(branch_row)
	
	for i in 3:
		var branch_idx := i
		var tab := Button.new()
		tab.text = ["RUNNER", "GUNNER", "DEMOLITION"][i]
		tab.custom_minimum_size = Vector2(130, 40)
		tab.add_theme_color_override("font_color", SkillTree.COLORS[i])
		tab.pressed.connect(func() -> void:
			_branch = branch_idx
			_selected = SkillCatalog.ROOTS[branch_idx]
			_tree.branch = branch_idx
			_tree.focus_node(_selected)
			_refresh_detail())
		branch_row.add_child(tab)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	branch_row.add_child(spacer)
	
	_fit = Button.new()
	_fit.text = "FIT"
	_fit.custom_minimum_size = Vector2(56, 40)
	_fit.pressed.connect(func() -> void: _tree.fit_all())
	branch_row.add_child(_fit)
	
	var zoom_in := Button.new()
	zoom_in.text = "+"
	zoom_in.custom_minimum_size = Vector2(44, 40)
	zoom_in.pressed.connect(func() -> void: _tree.zoom_by(1.4))
	branch_row.add_child(zoom_in)
	
	var zoom_out := Button.new()
	zoom_out.text = "-"
	zoom_out.custom_minimum_size = Vector2(44, 40)
	zoom_out.pressed.connect(func() -> void: _tree.zoom_by(1.0 / 1.4))
	branch_row.add_child(zoom_out)
	
	# SkillTree
	_tree = SkillTree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.custom_minimum_size.y = 200
	_tree.selected.connect(func(id: String) -> void:
		_selected = id
		_refresh_detail())
	tree_vbox.add_child(_tree)
	
	# Bottom Inspector Panel
	var inspector_panel := PanelContainer.new()
	var ip_style := StyleBoxFlat.new()
	ip_style.bg_color = CARD_BG
	ip_style.border_color = BORDER_DEFAULT
	ip_style.set_border_width_all(1)
	ip_style.set_corner_radius_all(6)
	ip_style.set_content_margin_all(8)
	inspector_panel.add_theme_stylebox_override("panel", ip_style)
	tree_vbox.add_child(inspector_panel)
	
	var inspector := HBoxContainer.new()
	inspector.add_theme_constant_override("separation", 12)
	inspector_panel.add_child(inspector)
	
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(52, 52)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inspector.add_child(_icon)
	
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	inspector.add_child(words)
	
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	words.add_child(name_row)
	
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 17)
	name_row.add_child(_title)
	
	_rank = Armory.Pips.new()
	_rank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_rank)
	
	_detail = Label.new()
	_detail.clip_text = true
	_detail.add_theme_font_size_override("font_size", 13)
	_detail.modulate = Color(1, 1, 1, 0.75)
	words.add_child(_detail)
	
	_stats = Label.new()
	_stats.clip_text = true
	_stats.add_theme_font_size_override("font_size", 11)
	_stats.modulate = Color(1, 1, 1, 0.5)
	words.add_child(_stats)
	
	_notice = Label.new()
	_notice.add_theme_font_size_override("font_size", 11)
	_notice.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	words.add_child(_notice)
	
	_buy = Button.new()
	_buy.custom_minimum_size = Vector2(130, 44)
	_buy.add_theme_font_size_override("font_size", 14)
	_buy.pressed.connect(_purchase)
	inspector.add_child(_buy)
	
	_equip = Button.new()
	_equip.text = "ACTIVATE"
	_equip.custom_minimum_size = Vector2(120, 44)
	_equip.add_theme_font_size_override("font_size", 14)
	_equip.pressed.connect(_toggle_active)
	inspector.add_child(_equip)


func _toggle_practice() -> void:
	practice = not practice
	_practice_btn.text = "PRACTICE: ON" if practice else "PRACTICE: OFF"
	_practice_btn.add_theme_color_override("font_color", Color(1, 0.4, 0.7) if practice else Color.WHITE)
	_refresh()


func _owned() -> Dictionary:
	if not practice:
		return Progress.ledger.owned
	var ranks := {}
	for id: String in SkillCatalog.nodes():
		ranks[id] = SkillCatalog.nodes()[id].max
	return ranks


func _active() -> Array:
	return Progress.practice_active if practice else Progress.active


func _refresh() -> void:
	if not is_instance_valid(_tree):
		return
	var level := 30 if practice else Progress.player_level()
	_level_lbl.text = "Lv. %d" % level
	_coins_lbl.text = str(Progress.ledger.coins)
	if level < 30:
		_xp_bar.min_value = SkillCatalog.xp_for_level(level)
		_xp_bar.max_value = SkillCatalog.xp_for_level(level + 1)
		_xp_bar.value = Progress.ledger.xp
	else:
		_xp_bar.min_value = 0
		_xp_bar.max_value = 1
		_xp_bar.value = 1
	
	var total_slots: int = SkillCatalog.slots(level)
	var active_list: Array = _active()
	_slot_pips.set_to(active_list.size(), total_slots, Color.WHITE)
	
	_refresh_active_slots_list(active_list, total_slots)
	
	_tree.branch = _branch
	_tree.owned = _owned()
	_tree.active = active_list
	_tree.level = level
	_tree.rebuild()
	
	if not _tree._positions.has(_selected):
		_selected = SkillCatalog.ROOTS[_branch]
	_refresh_detail()


func _refresh_active_slots_list(active_list: Array, total_slots: int) -> void:
	for child in _active_slots_box.get_children():
		child.queue_free()
	
	for i in total_slots:
		var has_skill: bool = i < active_list.size()
		var skill_id: String = active_list[i] if has_skill else ""
		
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 60)
		var style := StyleBoxFlat.new()
		style.bg_color = CARD_BG
		style.border_color = CYAN if has_skill else Color(0.2, 0.25, 0.32, 0.5)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", style)
		
		var btn := Button.new()
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		if has_skill:
			btn.pressed.connect(func() -> void:
				_selected = skill_id
				var node: Dictionary = SkillCatalog.nodes()[skill_id]
				_branch = int(node.branch)
				_tree.branch = _branch
				_tree.focus_node(skill_id)
				_refresh_detail()
				_show_notice("INSPECTING %s" % SkillCatalog.title(skill_id), CYAN))
		card.add_child(btn)
		
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if has_skill:
			icon.texture = SkillCatalog.icon(skill_id)
			var node: Dictionary = SkillCatalog.nodes()[skill_id]
			icon.modulate = SkillTree.COLORS[int(node.branch)].lightened(0.3)
		else:
			icon.texture = UiIcons.texture("power")
			icon.modulate = Color(1, 1, 1, 0.2)
		row.add_child(icon)
		
		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 1)
		row.add_child(vbox)
		
		var slot_num := Label.new()
		slot_num.text = "SLOT %d" % (i + 1)
		slot_num.add_theme_font_size_override("font_size", 10)
		slot_num.modulate = CYAN if has_skill else Color(1, 1, 1, 0.4)
		vbox.add_child(slot_num)
		
		var name_lbl := Label.new()
		name_lbl.text = SkillCatalog.title(skill_id) if has_skill else "EMPTY SLOT"
		name_lbl.add_theme_font_size_override("font_size", 12)
		name_lbl.add_theme_color_override("font_color", Color.WHITE if has_skill else Color(1, 1, 1, 0.4))
		vbox.add_child(name_lbl)
		
		_active_slots_box.add_child(card)


func _refresh_detail() -> void:
	var node: Dictionary = SkillCatalog.nodes()[_selected]
	var rank := int(_owned().get(_selected, 0))
	var color: Color = SkillTree.COLORS[int(node.branch)]
	_icon.texture = SkillCatalog.icon(_selected)
	_icon.modulate = color.lightened(0.35)
	_title.text = SkillCatalog.title(_selected)
	_title.add_theme_color_override("font_color", color.lightened(0.2))
	_detail.text = SkillCatalog.meaning(_selected)
	_rank.set_to(rank, int(node.max), color.lightened(0.35))
	_stats.text = "%s | %s | Tier %d | %s" % [SkillCatalog.discipline(_selected), SkillCatalog.requirements(_selected), node.tier, SkillCatalog.description(_selected)]
	
	var maxed := rank >= int(node.max)
	_buy.icon = UiIcons.texture("check" if maxed else "coin")
	_buy.text = "MAX RANK" if maxed else "%d COINS" % SkillCatalog.cost(_selected, rank + 1)
	_buy.disabled = practice or maxed or Progress.ledger.purchase_record(_selected).is_empty()
	
	var on := _active().has(_selected)
	_equip.text = "DEACTIVATE" if on else "ACTIVATE"
	_equip.add_theme_color_override("font_color", CYAN if on else Color.WHITE)
	_equip.disabled = rank == 0


func _purchase() -> void:
	_notice.text = ""
	var success := Progress.purchase(_selected)
	if success:
		Audio.play(&"ui_click")
		_show_notice("✓ UPGRADED %s" % SkillCatalog.title(_selected), GOLD)
	else:
		_show_warning("🔒 NEED MORE COINS OR PREREQUISITE RANK")
	_refresh()


func _toggle_active() -> void:
	var ids := _active().duplicate()
	if ids.has(_selected):
		ids.erase(_selected)
		_show_notice("DEACTIVATED %s" % SkillCatalog.title(_selected), Color(1, 1, 1, 0.7))
	else:
		var level: int = 30 if practice else Progress.player_level()
		var total_slots: int = SkillCatalog.slots(level)
		if ids.size() >= total_slots:
			_show_warning("⚠ ACTIVE SLOTS FULL (%d / %d)!" % [ids.size(), total_slots])
			return
		ids.append(_selected)
	
	var valid := SkillCatalog.valid_active(ids, _owned(), 30 if practice else Progress.player_level())
	if ids.has(_selected) and not valid.has(_selected):
		_show_warning("⚠ CANNOT ACTIVATE: ROUTE OR CAPSTONE LIMIT")
		return
	
	if ids.has(_selected):
		_show_notice("✓ ACTIVATED %s" % SkillCatalog.title(_selected), CYAN)
	Audio.play(&"ui_click")
	Progress.select_build(valid, Progress.practice_guns if practice else Progress.guns, Progress.practice_grenade if practice else Progress.grenade, practice)
	_refresh()


func open(for_practice := false) -> void:
	practice = for_practice
	_practice_btn.text = "PRACTICE: ON" if practice else "PRACTICE: OFF"
	_practice_btn.add_theme_color_override("font_color", Color(1, 0.4, 0.7) if practice else Color.WHITE)
	_toast_panel.visible = false
	visible = true
	_refresh()
	_tree.fit_all.call_deferred()


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
