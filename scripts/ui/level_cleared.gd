class_name LevelCleared
extends "res://scripts/ui/run_end_screen.gd"
## Victory screen shown after clearing a campaign level (1..99).
## Uses RunEndScreen's animated cosmic/cyber shell tinted to the cleared
## star's theme, with milestone badges, stat cards, and NEXT STAR / REPLAY / MENU.

var level := 1
var score := 0
var best_combo := 1
var first_clear := false
var is_record := false


func _ready() -> void:
	var theme_data: Dictionary = Levels.theme_for(level)
	var trim: Color = (theme_data["trim"] as Color).lightened(0.1)
	var accent: Color = theme_data["accent"]
	var sky: Color = theme_data["sky"]

	var shell := _build_shell(trim, accent, sky, level)
	var card: PanelContainer = shell["card"]
	var vbox: VBoxContainer = shell["vbox"]

	var icon_name := "boss" if Levels.is_boss_level(level) else "check"
	var subtitle := "BOSS SECTOR CONQUERED" if Levels.is_boss_level(level) else "SECTOR CONQUERED"
	_build_header(vbox, icon_name, subtitle, Levels.name_for(level).to_upper(), trim, accent)

	# Room completion pips & milestone pills.
	var meta_row := HBoxContainer.new()
	meta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_row.add_theme_constant_override("separation", 10)
	vbox.add_child(meta_row)

	var rooms := Levels.room_count_for(level)
	for _i in rooms:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(12, 12)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pip_style := StyleBoxFlat.new()
		pip_style.bg_color = trim
		pip_style.set_corner_radius_all(3)
		pip.add_theme_stylebox_override("panel", pip_style)
		meta_row.add_child(pip)

	if is_record:
		meta_row.add_child(_pill("★ NEW BEST", GOLD))
	if first_clear and level < Levels.COUNT:
		meta_row.add_child(_pill("✦ NEW STAR CHARTED", CYAN))

	# Stats Cards Row.
	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 14)
	vbox.add_child(stats_row)

	stats_row.add_child(_stat_card("SCORE", _format_number(score), "xp", trim))
	stats_row.add_child(_stat_card("BEST COMBO", "x%d" % best_combo, "power", accent.lightened(0.2)))
	stats_row.add_child(_stat_card("BANK", _format_number(Progress.ledger.coins), "coin", GOLD))

	var sep := HSeparator.new()
	sep.modulate = Color(trim, 0.3)
	vbox.add_child(sep)

	# Action Buttons Row.
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	btn_row.add_child(_action_button("NEXT STAR", &"next", "play", GOLD, true))
	btn_row.add_child(_action_button("REPLAY", &"restart", "", trim, false))
	btn_row.add_child(_action_button("MENU", &"menu", "", accent.lightened(0.15), false))

	_animate_in(card)
