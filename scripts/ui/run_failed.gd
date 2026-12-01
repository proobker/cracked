class_name RunFailed
extends "res://scripts/ui/run_end_screen.gd"
## Death screen shown when the player falls in a campaign or endless run.
## Matches LevelCleared's cosmic/cyber card shell with a crimson defeat palette,
## cause of death, progress pips / wave badges, stat cards, and RETRY / MENU.

var level := 1
var score := 0
var best_combo := 1
var cause := ""
var reached := ""
var room_index := 0
var room_count := 1
var endless := false
var wave := 1
var best_wave := 1
var new_best_wave := false


func _ready() -> void:
	var theme_data: Dictionary = Levels.theme_for(level)
	var trim := CRIMSON
	var accent := MAGENTA
	var sky := Color(0.08, 0.015, 0.035).lerp(theme_data["sky"], 0.35)

	var shell := _build_shell(trim, accent, sky, level + 500, 0.55)
	var card: PanelContainer = shell["card"]
	var vbox: VBoxContainer = shell["vbox"]

	var subtitle := "%s  ·  WAVE %d" % [Levels.name_for(level).to_upper(), wave] if endless else "%s  ·  %s" % [Levels.name_for(level).to_upper(), reached.to_upper()]
	var title := "CONSUMED" if endless else "DEAD"
	_build_header(vbox, "boss", subtitle, title, trim, accent, 54)

	# Cause of death + progress pips / endless record pills.
	var meta_box := VBoxContainer.new()
	meta_box.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_box.add_theme_constant_override("separation", 10)
	vbox.add_child(meta_box)

	if not cause.is_empty():
		var cause_lbl := Label.new()
		cause_lbl.text = cause
		cause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cause_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cause_lbl.add_theme_font_size_override("font_size", 16)
		cause_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.82, 0.9))
		meta_box.add_child(cause_lbl)

	var meta_row := HBoxContainer.new()
	meta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_row.add_theme_constant_override("separation", 10)
	meta_box.add_child(meta_row)

	if endless:
		if new_best_wave:
			meta_row.add_child(_pill("★ NEW BEST WAVE", GOLD))
		else:
			meta_row.add_child(_pill("BEST WAVE %d" % best_wave, CYAN))
	else:
		for i in room_count:
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(12, 12)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var pip_style := StyleBoxFlat.new()
			pip_style.bg_color = CYAN if i < room_index else (CRIMSON if i == room_index else Color(1, 1, 1, 0.16))
			pip_style.set_corner_radius_all(3)
			pip.add_theme_stylebox_override("panel", pip_style)
			meta_row.add_child(pip)
		meta_row.add_child(_pill(reached.to_upper(), CRIMSON))

	# Stats Cards Row.
	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 14)
	vbox.add_child(stats_row)

	stats_row.add_child(_stat_card("SCORE", _format_number(score), "xp", CYAN))
	stats_row.add_child(_stat_card("BEST COMBO", "x%d" % best_combo, "power", accent.lightened(0.2)))
	if endless:
		stats_row.add_child(_stat_card("WAVE", str(wave), "boss", GOLD if new_best_wave else CRIMSON))
	else:
		stats_row.add_child(_stat_card("BANK", _format_number(Progress.ledger.coins), "coin", GOLD))

	var sep := HSeparator.new()
	sep.modulate = Color(trim, 0.3)
	vbox.add_child(sep)

	# Action Buttons Row.
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	btn_row.add_child(_action_button("AGAIN" if endless else "RETRY", &"restart", "play", CRIMSON, true))
	btn_row.add_child(_action_button("MENU", &"menu", "", CYAN, false))

	_animate_in(card)
