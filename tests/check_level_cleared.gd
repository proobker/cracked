extends Node
## Verifies the themed LevelCleared screen and ensures keyboard UI prompts and
## ESC-to-back handlers are removed across UI panels.

const LevelClearedScript = preload("res://scripts/ui/level_cleared.gd")
const RunFailedScript = preload("res://scripts/ui/run_failed.gd")

var failures: Array[String] = []


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		printerr(message)


func _ready() -> void:
	if not Progress.isolated:
		printerr("Requires --isolated")
		get_tree().quit(1)
		return
	AudioServer.set_bus_mute(0, true)
	Progress.restore({})

	var capture_dir := ""
	for a in DeviceTest.user_args():
		if a.begins_with("--capture="):
			capture_dir = a.substr("--capture=".length())

	# 1. Verify Game._on_level_complete() presents LevelCleared instead of plain HUD overlay.
	Game.mode = Game.Mode.RUN
	Game.level = 3
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	add_child(game)
	await get_tree().physics_frame
	game._score.score = 12450
	game._score.best = 18
	game._on_level_complete()
	await get_tree().create_timer(0.5, true).timeout

	var cleared: LevelClearedScript = null
	for c in game._hud.get_parent().get_children():
		if c is LevelClearedScript:
			cleared = c
			break
	check(cleared != null, "LevelCleared screen shown on campaign level complete")
	check(not game._hud.is_overlay_visible(), "Plain HUD overlay stays hidden on level complete")

	if not capture_dir.is_empty():
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(capture_dir + "/level_cleared_preview.png")

		if cleared:
			cleared.queue_free()
			await get_tree().process_frame
		var boss_cleared := LevelClearedScript.new()
		boss_cleared.level = 10
		boss_cleared.score = 98420
		boss_cleared.best_combo = 34
		boss_cleared.first_clear = true
		boss_cleared.is_record = true
		game._hud.get_parent().add_child(boss_cleared)
		await get_tree().create_timer(0.5, true).timeout
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(capture_dir + "/level_cleared_boss_preview.png")
		var actions: Array[StringName] = []
		boss_cleared.action.connect(func(id: StringName) -> void: actions.append(id))
		for b in boss_cleared.find_children("*", "Button", true, false):
			(b as Button).pressed.emit()
		check(actions == [&"next", &"restart", &"menu"], "LevelCleared emits next, restart, menu actions")
	elif cleared:
		var standalone := LevelClearedScript.new()
		standalone.level = 10
		standalone.score = 98420
		standalone.best_combo = 34
		add_child(standalone)
		var actions: Array[StringName] = []
		standalone.action.connect(func(id: StringName) -> void: actions.append(id))
		for b in standalone.find_children("*", "Button", true, false):
			(b as Button).pressed.emit()
		check(actions == [&"next", &"restart", &"menu"], "LevelCleared emits next, restart, menu actions")
		standalone.queue_free()

	get_tree().paused = false
	game.queue_free()
	await get_tree().process_frame

	# 1b. Verify Game._on_player_died() presents RunFailed instead of plain HUD overlay.
	Game.mode = Game.Mode.RUN
	Game.level = 12
	var death_game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	add_child(death_game)
	await get_tree().physics_frame
	death_game._score.score = 6420
	death_game._score.best = 11
	death_game._on_player_died("killed by rusher while reloading")
	await get_tree().create_timer(0.5, true).timeout

	var failed: RunFailedScript = null
	for c in death_game._hud.get_parent().get_children():
		if c is RunFailedScript:
			failed = c
			break
	check(failed != null, "RunFailed screen shown on player death")
	check(not death_game._hud.is_overlay_visible(), "Plain HUD overlay stays hidden on player death")

	if not capture_dir.is_empty():
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(capture_dir + "/run_failed_preview.png")

	var endless_failed := RunFailedScript.new()
	endless_failed.level = Levels.ENDLESS
	endless_failed.score = 45100
	endless_failed.best_combo = 27
	endless_failed.cause = "killed by heavy"
	endless_failed.endless = true
	endless_failed.wave = 14
	endless_failed.best_wave = 14
	endless_failed.new_best_wave = true
	add_child(endless_failed)
	var fail_actions: Array[StringName] = []
	endless_failed.action.connect(func(id: StringName) -> void: fail_actions.append(id))
	for b in endless_failed.find_children("*", "Button", true, false):
		(b as Button).pressed.emit()
	check(fail_actions == [&"restart", &"menu"], "RunFailed emits restart and menu actions")
	endless_failed.queue_free()

	get_tree().paused = false
	death_game.queue_free()
	await get_tree().process_frame

	# 2. Verify HUD grenade text has no [G / LB] prompt.
	var hud := Hud.new()
	add_child(hud)
	hud.set_progress(1, 100, 0, "frag", 2, false)
	check(not hud._progress.text.contains("[G"), "HUD omits [G / LB] keyboard hint")
	hud.queue_free()

	# 3. Verify WeaponsPanel has no [ESC] BACK text and ESC does not close panels.
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true

	var wp := WeaponsPanel.new()
	add_child(wp)
	wp.open(false)
	await get_tree().process_frame
	for lbl in wp.find_children("*", "Label", true, false):
		check(not (lbl as Label).text.contains("ESC"), "WeaponsPanel omits ESC label: " + (lbl as Label).text)
	if not capture_dir.is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(capture_dir + "/weapons_panel_preview.png")
	get_tree().root.push_input(esc)
	await get_tree().process_frame
	check(wp.visible, "ESC does not close WeaponsPanel")
	wp.queue_free()

	var sp := SkillsPanel.new()
	add_child(sp)
	sp.open(false)
	await get_tree().process_frame
	get_tree().root.push_input(esc)
	await get_tree().process_frame
	check(sp.visible, "ESC does not close SkillsPanel")
	sp.queue_free()

	var ls := LevelSelect.new()
	add_child(ls)
	ls.open()
	await get_tree().process_frame
	get_tree().root.push_input(esc)
	await get_tree().process_frame
	check(ls.visible, "ESC does not close LevelSelect")
	ls.queue_free()

	var settings := SettingsPanel.new()
	add_child(settings)
	settings.open()
	await get_tree().process_frame
	get_tree().root.push_input(esc)
	await get_tree().process_frame
	check(settings.visible, "ESC does not close SettingsPanel")
	settings.queue_free()

	Progress.restore({})
	Audio.stop_all()
	await get_tree().process_frame
	print("LEVEL CLEARED & NO-KEYBOARD: %d failures" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
