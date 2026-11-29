class_name Menu
extends Node3D
## Main Menu screen for CRACKED.
## Features:
## - Dynamic moving 3D Plaza background with rotating cyber-city skyline and glowing landmarks.
## - Centered 3D customizable Bean Hero standing on a glowing pedestal.
## - Interactive 3D rotation by dragging across the screen.
## - Stylized vector SVG Title logo and cyber navigation buttons.
## - Top-left Profile Box with avatar, Google Play Games status, player level and XP bar.
## - Top-right Resource indicators with coins (pure count), clears/stars, wave record, and settings.
## - Bottom Navigation Bar: HEROES, WEAPONS (Arsenal Loadout), SKILLS, PRACTICE, and CAMPAIGN DEPLOY.

const GOLD := Color(1.0, 0.82, 0.2)
const CYAN := Color(0.2, 0.9, 1.0)
const MAGENTA := Color(1.0, 0.2, 0.65)
const PANEL_DARK := Color(0.03, 0.04, 0.08, 0.88)
const ACCENT_BLUE := Color(0.12, 0.25, 0.42, 0.95)

const BeanHero = preload("res://scripts/player/bean_hero.gd")
const WeaponsPanel = preload("res://scripts/ui/weapons_panel.gd")
const SkillsPanel = preload("res://scripts/ui/skills_panel.gd")
const HeroPanel = preload("res://scripts/ui/hero_panel.gd")

var _camera: Camera3D
var _cam_base_pos := Vector3(0.0, 1.25, 2.7)
var _cam_time := 0.0

var _plaza: Plaza
var _bean_hero: BeanHero
var _hero_light: OmniLight3D
var _bean_pedestal: MeshInstance3D

var _main_ui: Control
var _profile_name: Label
var _profile_level: Label
var _profile_xp_bar: ProgressBar
var _gpg_status_btn: Button
var _coins_label: Label
var _stars_label: Label
var _record_label: Label
var _deploy_sector_label: Label

var _weapons_panel: WeaponsPanel
var _skills_panel: SkillsPanel
var _hero_panel: HeroPanel
var _settings: SettingsPanel
var _levels: LevelSelect
var _armory: Armory

var _is_dragging_bean := false
var _last_drag_pos := Vector2.ZERO


func _ready() -> void:
	if not DeviceTest.scene().is_empty() and get_tree().current_scene == self:
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(DeviceTest.scene())
		return
	
	get_tree().paused = false
	PlayerInput.set_mouse_capture(false)
	get_window().focus_entered.connect(_on_pointer_focus_entered)
	get_window().focus_exited.connect(_on_pointer_focus_exited)
	
	# Moving 3D Plaza Background
	_plaza = Plaza.new()
	add_child(_plaza)
	
	# 3D Camera centered facing hero and plaza
	_camera = Camera3D.new()
	_camera.fov = 65.0
	_camera.position = _cam_base_pos
	add_child(_camera)
	_camera.make_current()
	_camera.look_at(Vector3(0.0, 0.95, 0.0))
	
	# 3D Customizable Bean Hero standing centered in foreground
	_spawn_bean_hero()
	
	Audio.play_music(&"menu")
	Audio.set_intensity(1.0)
	
	# Canvas Layer for 2D UI
	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)
	
	_main_ui = Control.new()
	_main_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(_main_ui)
	
	_build_top_bar()
	_build_center_logo()
	_build_bottom_bar()
	_build_panels(ui_layer)
	
	PlayGames.signed_in_changed.connect(_refresh_profile)
	Progress.changed.connect(_refresh_profile)
	Progress.changed.connect(_refresh_resources)
	_refresh_profile()
	_refresh_resources()
	
	if LevelSelect.travel_from > 0:
		_open_levels()


func _exit_tree() -> void:
	Blockout.clear_materials()


func _spawn_bean_hero() -> void:
	# Hero Pedestal centered
	_bean_pedestal = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.75
	cyl.height = 0.15
	_bean_pedestal.mesh = cyl
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color(0.1, 0.14, 0.22)
	ped_mat.metallic = 0.8
	ped_mat.roughness = 0.2
	ped_mat.emission_enabled = true
	ped_mat.emission = Color(0.15, 0.7, 0.95)
	ped_mat.emission_energy_multiplier = 0.8
	_bean_pedestal.material_override = ped_mat
	_bean_pedestal.position = Vector3(0.0, 0.075, 0.8)
	add_child(_bean_pedestal)
	
	# Bean Hero centered
	_bean_hero = BeanHero.new()
	_bean_hero.position = Vector3(0.0, 0.18, 0.8)
	_bean_hero.rotation.y = deg_to_rad(0)
	add_child(_bean_hero)
	
	# Dedicated Spotlight on Bean Hero
	_hero_light = OmniLight3D.new()
	_hero_light.position = Vector3(0.0, 2.0, 1.8)
	_hero_light.omni_range = 6.0
	_hero_light.light_energy = 2.5
	_hero_light.light_color = Color(1.0, 0.98, 0.92)
	add_child(_hero_light)


func _process(delta: float) -> void:
	_cam_time += delta
	# Moving 3D background: slowly orbit the city plaza and neon skyline
	if is_instance_valid(_plaza):
		_plaza.rotate_y(delta * 0.05)
	
	# Subtle floating camera sway
	var sway_x: float = sin(_cam_time * 0.4) * 0.04
	var sway_y: float = cos(_cam_time * 0.3) * 0.02
	_camera.position = _cam_base_pos + Vector3(sway_x, sway_y, 0)
	_camera.look_at(Vector3(0.0, 0.95, 0.0))


func _input(event: InputEvent) -> void:
	# Drag anywhere on the main screen to spin the 3D Bean Hero
	if not _main_ui.visible:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging_bean = event.pressed
			_last_drag_pos = event.position
	elif event is InputEventMouseMotion and _is_dragging_bean:
		var delta_x: float = event.position.x - _last_drag_pos.x
		_last_drag_pos = event.position
		if is_instance_valid(_bean_hero):
			_bean_hero.rotate_bean(delta_x * 0.015)


func _build_top_bar() -> void:
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 12
	top_bar.offset_bottom = 74
	top_bar.add_theme_constant_override("separation", 16)
	_main_ui.add_child(top_bar)
	
	# === LEFT: Profile Card (Avatar, Name, Google Games, Level & XP) ===
	var profile_card := PanelContainer.new()
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.04, 0.06, 0.12, 0.9)
	p_style.border_color = Color(0.2, 0.45, 0.75, 0.8)
	p_style.set_border_width_all(1)
	p_style.set_corner_radius_all(10)
	p_style.set_content_margin_all(6)
	profile_card.add_theme_stylebox_override("panel", p_style)
	top_bar.add_child(profile_card)
	
	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 10)
	profile_card.add_child(profile_row)
	
	# Avatar Frame
	var avatar_box := PanelContainer.new()
	avatar_box.custom_minimum_size = Vector2(50, 50)
	var av_style := StyleBoxFlat.new()
	av_style.bg_color = Color(0.12, 0.18, 0.3)
	av_style.border_color = GOLD
	av_style.set_border_width_all(2)
	av_style.set_corner_radius_all(8)
	avatar_box.add_theme_stylebox_override("panel", av_style)
	profile_row.add_child(avatar_box)
	
	var av_icon := TextureRect.new()
	av_icon.texture = UiIcons.texture("runner")
	av_icon.custom_minimum_size = Vector2(40, 40)
	av_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_icon.modulate = CYAN
	avatar_box.add_child(av_icon)
	
	# Name, Google Games Status, and Level Info
	var info_vbox := VBoxContainer.new()
	info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vbox.add_theme_constant_override("separation", 2)
	profile_row.add_child(info_vbox)
	
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	info_vbox.add_child(name_row)
	
	_profile_name = Label.new()
	_profile_name.text = PlayGames.player_name if not PlayGames.player_name.is_empty() else "Player"
	_profile_name.add_theme_font_size_override("font_size", 16)
	_profile_name.add_theme_color_override("font_color", Color.WHITE)
	name_row.add_child(_profile_name)
	
	_profile_level = Label.new()
	_profile_level.text = "Lv. 1"
	_profile_level.add_theme_font_size_override("font_size", 14)
	_profile_level.add_theme_color_override("font_color", GOLD)
	name_row.add_child(_profile_level)
	
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 8)
	info_vbox.add_child(status_row)
	
	_gpg_status_btn = Button.new()
	_gpg_status_btn.flat = true
	_gpg_status_btn.custom_minimum_size = Vector2(0, 20)
	_gpg_status_btn.add_theme_font_size_override("font_size", 11)
	_gpg_status_btn.pressed.connect(_on_google_games_pressed)
	status_row.add_child(_gpg_status_btn)
	
	_profile_xp_bar = ProgressBar.new()
	_profile_xp_bar.show_percentage = false
	_profile_xp_bar.custom_minimum_size = Vector2(80, 6)
	_profile_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = CYAN
	xp_fill.set_corner_radius_all(3)
	_profile_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	var xp_track := StyleBoxFlat.new()
	xp_track.bg_color = Color(1, 1, 1, 0.15)
	xp_track.set_corner_radius_all(3)
	_profile_xp_bar.add_theme_stylebox_override("background", xp_track)
	status_row.add_child(_profile_xp_bar)
	
	# Spacer
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)
	
	# === RIGHT: Currencies & Controls (Coins, Clears/Stars, Records, Settings) ===
	var res_box := HBoxContainer.new()
	res_box.add_theme_constant_override("separation", 10)
	top_bar.add_child(res_box)
	
	# Coins Badge (Pure number, NO $)
	var coin_badge := _make_resource_badge("coin", GOLD)
	_coins_label = coin_badge.label
	res_box.add_child(coin_badge.panel)
	
	# Clears/Stars Badge
	var star_badge := _make_resource_badge("armory", CYAN)
	_stars_label = star_badge.label
	res_box.add_child(star_badge.panel)
	
	# Endless Record Badge
	var rec_badge := _make_resource_badge("play", MAGENTA)
	_record_label = rec_badge.label
	res_box.add_child(rec_badge.panel)
	
	# Settings Gear Button
	var settings_btn := Button.new()
	settings_btn.text = "⚙"
	settings_btn.add_theme_font_size_override("font_size", 22)
	settings_btn.custom_minimum_size = Vector2(48, 48)
	settings_btn.tooltip_text = "Settings"
	settings_btn.pressed.connect(_open_settings)
	res_box.add_child(settings_btn)
	
	# Quit Button (if not on mobile)
	if not OS.has_feature("mobile"):
		var quit_btn := Button.new()
		quit_btn.text = "✕"
		quit_btn.custom_minimum_size = Vector2(40, 48)
		quit_btn.add_theme_font_size_override("font_size", 18)
		quit_btn.tooltip_text = "Quit Game"
		quit_btn.pressed.connect(func() -> void: get_tree().quit())
		res_box.add_child(quit_btn)


func _build_center_logo() -> void:
	var logo_vbox := VBoxContainer.new()
	logo_vbox.anchor_left = 0.5
	logo_vbox.anchor_right = 0.5
	logo_vbox.offset_left = -260
	logo_vbox.offset_right = 260
	logo_vbox.offset_top = 74
	logo_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_vbox.add_theme_constant_override("separation", 2)
	logo_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_ui.add_child(logo_vbox)
	
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 14)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_vbox.add_child(title_row)
	
	# App Icon emblem (Crosshair cracked circle from icon.png matching app logo)
	var icon_rect := TextureRect.new()
	if ResourceLoader.exists("res://icon.png"):
		icon_rect.texture = load("res://icon.png")
	icon_rect.custom_minimum_size = Vector2(56, 56)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(icon_rect)
	
	# Title matching the app's logo font and colors: Magenta core with bright Cyan outline
	var title_lbl := Label.new()
	title_lbl.text = "CRACKED"
	title_lbl.add_theme_font_size_override("font_size", 62)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.2, 0.65))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.2, 0.95, 1.0))
	title_lbl.add_theme_constant_override("outline_size", 6)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(title_lbl)
	
	var tagline := Label.new()
	tagline.text = "a neon-lit death run across a hostile galaxy"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 14)
	tagline.add_theme_color_override("font_color", Color(0.8, 0.92, 1.0, 0.85))
	tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_vbox.add_child(tagline)


func _make_resource_badge(icon_name: String, tint: Color) -> Dictionary:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.07, 0.12, 0.88)
	style.border_color = Color(tint, 0.4)
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 14
	panel.add_theme_stylebox_override("panel", style)
	
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	
	var icon := TextureRect.new()
	icon.texture = UiIcons.texture(icon_name)
	icon.custom_minimum_size = Vector2(22, 22)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = tint
	row.add_child(icon)
	
	var lbl := Label.new()
	lbl.name = "Value"
	lbl.text = "0"
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(lbl)
	
	return {"panel": panel, "label": lbl}


func _build_bottom_bar() -> void:
	# Bottom Navigation Container
	var bottom_bar := PanelContainer.new()
	bottom_bar.anchor_left = 0.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = -94
	bottom_bar.offset_bottom = 0
	
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	b_style.border_color = Color(0.15, 0.35, 0.55, 0.6)
	b_style.set_border_width_all(1)
	b_style.border_width_bottom = 0
	b_style.border_width_left = 0
	b_style.border_width_right = 0
	b_style.content_margin_left = 12
	b_style.content_margin_right = 12
	b_style.content_margin_top = 10
	b_style.content_margin_bottom = 12
	bottom_bar.add_theme_stylebox_override("panel", b_style)
	_main_ui.add_child(bottom_bar)
	
	var h_row := HBoxContainer.new()
	h_row.alignment = BoxContainer.ALIGNMENT_CENTER
	h_row.add_theme_constant_override("separation", 14)
	bottom_bar.add_child(h_row)
	
	# 1. HERO TAB (Customization) with icon and visible text beside it
	var hero_btn := _make_nav_button("HEROES", "runner", CYAN, _open_hero_customization)
	h_row.add_child(hero_btn)
	
	# 2. WEAPONS TAB (Loadout / Arsenal) with icon and visible text beside it
	var weapons_btn := _make_nav_button("WEAPONS", "armory", GOLD, _open_weapons)
	h_row.add_child(weapons_btn)
	
	# 3. SKILLS TAB (Inventory) with icon and visible text beside it
	var skills_btn := _make_nav_button("SKILLS", "power", Color(0.3, 0.85, 1.0), _open_skills)
	h_row.add_child(skills_btn)
	
	# 4. PRACTICE TAB (Practice Build / Range) with icon and visible text beside it
	var practice_btn := _make_nav_button("PRACTICE", "practice", MAGENTA, _open_practice_hub)
	h_row.add_child(practice_btn)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_row.add_child(spacer)
	
	# === 5. RIGHT CORNER: LEVEL / MAP (Campaign Deploy) ===
	var start_box := PanelContainer.new()
	start_box.custom_minimum_size = Vector2(240, 68)
	start_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s_style := StyleBoxFlat.new()
	s_style.bg_color = Color(0.12, 0.08, 0.02, 0.95)
	s_style.border_color = GOLD
	s_style.set_border_width_all(2)
	s_style.set_corner_radius_all(10)
	s_style.content_margin_left = 8
	s_style.content_margin_right = 8
	s_style.content_margin_top = 4
	s_style.content_margin_bottom = 4
	s_style.shadow_color = Color(1.0, 0.75, 0.2, 0.35)
	s_style.shadow_size = 10
	start_box.add_theme_stylebox_override("panel", s_style)
	h_row.add_child(start_box)
	
	var start_btn := Button.new()
	start_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_btn.flat = true
	start_btn.pressed.connect(_open_levels)
	start_box.add_child(start_btn)
	
	var s_vbox := VBoxContainer.new()
	s_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	s_vbox.add_theme_constant_override("separation", 1)
	start_box.add_child(s_vbox)
	
	var crest_lbl := Label.new()
	crest_lbl.text = "★ ★ ★  CAMPAIGN  ★ ★ ★"
	crest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crest_lbl.add_theme_font_size_override("font_size", 10)
	crest_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	s_vbox.add_child(crest_lbl)
	
	var mode_title := Label.new()
	mode_title.text = "LEVEL MAP"
	mode_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_title.add_theme_font_size_override("font_size", 20)
	mode_title.add_theme_color_override("font_color", GOLD)
	s_vbox.add_child(mode_title)
	
	var sub_lvl := Label.new()
	_deploy_sector_label = sub_lvl
	sub_lvl.text = "SECTOR %d · DEPLOY" % Progress.unlocked
	sub_lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lvl.add_theme_font_size_override("font_size", 10)
	sub_lvl.add_theme_color_override("font_color", CYAN)
	s_vbox.add_child(sub_lvl)


func _make_nav_button(text: String, icon_name: String, tint: Color, action: Callable) -> Control:
	var container := PanelContainer.new()
	container.custom_minimum_size = Vector2(150, 52)
	container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.14, 0.95)
	style.border_color = tint
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	container.add_theme_stylebox_override("panel", style)
	
	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.pressed.connect(func() -> void:
		Audio.play(&"ui_click")
		action.call())
	container.add_child(btn)
	
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	container.add_child(row)
	
	var icon := TextureRect.new()
	icon.texture = UiIcons.texture(icon_name)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = tint
	row.add_child(icon)
	
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(lbl)
	
	btn.mouse_entered.connect(func() -> void:
		style.bg_color = Color(0.12, 0.18, 0.28, 0.98)
		style.border_color = Color.WHITE)
	btn.mouse_exited.connect(func() -> void:
		style.bg_color = Color(0.05, 0.08, 0.14, 0.95)
		style.border_color = tint)
	
	return container


func _build_panels(ui_layer: CanvasLayer) -> void:
	# Weapons Panel (Loadout & Arsenal)
	_weapons_panel = WeaponsPanel.new()
	_weapons_panel.visible = false
	_weapons_panel.closed.connect(_on_subpanel_closed)
	_weapons_panel.practice_requested.connect(func() -> void: _start(Game.Mode.PRACTICE))
	ui_layer.add_child(_weapons_panel)
	
	# Skills Panel (Inventory)
	_skills_panel = SkillsPanel.new()
	_skills_panel.visible = false
	_skills_panel.closed.connect(_on_subpanel_closed)
	ui_layer.add_child(_skills_panel)
	
	# Hero Panel (Customization)
	_hero_panel = HeroPanel.new()
	_hero_panel.bean = _bean_hero
	_hero_panel.visible = false
	_hero_panel.closed.connect(_on_subpanel_closed)
	ui_layer.add_child(_hero_panel)
	
	# Settings Panel
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(_on_subpanel_closed)
	ui_layer.add_child(_settings)
	
	# Level Select (Map)
	_levels = LevelSelect.new()
	_levels.visible = false
	_levels.closed.connect(_on_subpanel_closed)
	_levels.chosen.connect(func(n: int) -> void:
		Game.level = n
		_start(Game.Mode.RUN))
	_levels.armory_requested.connect(_open_weapons)
	ui_layer.add_child(_levels)
	
	# Legacy armory support
	_armory = Armory.new()
	_armory.visible = false
	_armory.closed.connect(_on_subpanel_closed)
	ui_layer.add_child(_armory)


func _open_hero_customization() -> void:
	_main_ui.visible = false
	_hero_panel.open()


func _open_weapons() -> void:
	_main_ui.visible = false
	_weapons_panel.open(false)


func _open_skills() -> void:
	_main_ui.visible = false
	_skills_panel.open(false)


func _open_levels() -> void:
	_main_ui.visible = false
	_levels.open()


func _open_settings() -> void:
	_main_ui.visible = false
	_settings.open()


func _open_practice_hub() -> void:
	_main_ui.visible = false
	_weapons_panel.open(true)


func _on_subpanel_closed() -> void:
	_main_ui.visible = true
	_refresh_profile()
	_refresh_resources()


func _on_google_games_pressed() -> void:
	PlayGames.sign_in()


func _refresh_profile() -> void:
	if not PlayGames.player_name.is_empty():
		_profile_name.text = PlayGames.player_name
	else:
		_profile_name.text = "Player"
	
	if PlayGames.signed_in:
		_gpg_status_btn.text = "🎮 GOOGLE PLAY: CONNECTED"
		_gpg_status_btn.add_theme_color_override("font_color", Color(0.3, 0.95, 0.4))
	else:
		_gpg_status_btn.text = "🎮 SIGN IN WITH GOOGLE"
		_gpg_status_btn.add_theme_color_override("font_color", CYAN)
	
	var lvl: int = Progress.player_level()
	_profile_level.text = "Lv. %d" % lvl
	if lvl < 30:
		_profile_xp_bar.min_value = SkillCatalog.xp_for_level(lvl)
		_profile_xp_bar.max_value = SkillCatalog.xp_for_level(lvl + 1)
		_profile_xp_bar.value = Progress.ledger.xp
	else:
		_profile_xp_bar.min_value = 0
		_profile_xp_bar.max_value = 1
		_profile_xp_bar.value = 1


func _refresh_resources() -> void:
	if is_instance_valid(_deploy_sector_label):
		_deploy_sector_label.text = "SECTOR %d · DEPLOY" % Progress.unlocked
	if is_instance_valid(_coins_label):
		_coins_label.text = _format_number(Progress.ledger.coins)
	if is_instance_valid(_stars_label):
		_stars_label.text = "%d / %d" % [Progress.clears.size(), Levels.COUNT]
	if is_instance_valid(_record_label):
		_record_label.text = "WAVE %d" % Progress.endless_wave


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


func _start(mode: Game.Mode) -> void:
	if mode == Game.Mode.RUN:
		_weapons_panel.prepare_campaign()
	Game.mode = mode
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


func _on_pointer_focus_entered() -> void:
	PlayerInput.set_mouse_capture(false)


func _on_pointer_focus_exited() -> void:
	PlayerInput.release_pointer()
