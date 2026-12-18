extends Node
## Settings > CONTROL LAYOUT: dragging moves a control and only that one,
## controls stay on screen, CANCEL undoes, RESET restores defaults, and DONE
## saves a layout that loads back and that the in-game controls use; touches
## in play never move a control. Also: the upscale sharpening switches on.
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		printerr(message)

func _ready() -> void:
	if not Progress.isolated:
		printerr("Run through check_game.py")
		get_tree().quit(1)
		return
	AudioServer.set_bus_mute(0, true)
	Tuning.touch_layout.clear()
	var ui := CanvasLayer.new()
	add_child(ui)
	var settings := SettingsPanel.new()
	ui.add_child(settings)
	await get_tree().process_frame
	await get_tree().process_frame

	var layout_button: Button = null
	for node in settings.find_children("*", "Button", true, false):
		if (node as Button).text == "CONTROL LAYOUT":
			layout_button = node
	check(layout_button != null, "settings offer CONTROL LAYOUT in a debug build")
	layout_button.pressed.emit()
	var editor := settings._layout
	check(editor.visible, "CONTROL LAYOUT opens the editor")
	var controls := editor._controls
	check(controls.visible and controls.editing, "the editor shows the controls in editing mode")
	var fire := _button(controls, &"fire")
	var jump_before := controls._center(_button(controls, &"jump"))
	var stick_before := controls._stick_home()

	# Drag FIRE to the middle of the screen.
	var target := controls.size / 2.0
	controls._edit_press(true, controls._center(fire))
	check(controls._dragging == &"fire", "pressing on FIRE picks it up")
	controls._move_control(&"fire", target)
	controls._edit_press(false, target)
	check(controls._center(fire).is_equal_approx(target), "FIRE moves to where it was dropped")
	check(controls._center(_button(controls, &"jump")).is_equal_approx(jump_before), "other buttons stay put")
	check(controls._stick_home().is_equal_approx(stick_before), "the stick stays put")
	controls._edit_press(true, Vector2(-500, -500))
	check(controls._dragging == &"", "pressing empty space picks up nothing")
	controls._edit_press(false, Vector2.ZERO)

	# Off-screen drops are kept fully on screen.
	controls._edit_press(true, stick_before)
	check(controls._dragging == &"stick", "the stick can be picked up")
	controls._move_control(&"stick", Vector2(-1000, controls.size.y + 1000))
	var r := TouchControls.STICK_RADIUS * controls._scale()
	check(controls._stick_home().is_equal_approx(Vector2(r, controls.size.y - r)), "a control dropped off screen stays on it")

	editor.cancel()
	check(not editor.visible and Tuning.touch_layout.is_empty(), "CANCEL undoes every move")

	layout_button.pressed.emit()
	controls._move_control(&"fire", target)
	editor.reset()
	check(Tuning.touch_layout.is_empty() and controls._center(fire).is_equal_approx(fire_default(controls, fire)), "RESET returns controls to their defaults")
	controls._move_control(&"fire", target)
	editor.done()
	check(not editor.visible, "DONE closes the editor")
	var saved: Vector2 = Tuning.touch_layout[&"fire"]
	Tuning.touch_layout.clear()
	Tuning.load_settings()
	check(Tuning.touch_layout.has(&"fire") and (Tuning.touch_layout[&"fire"] as Vector2).is_equal_approx(saved), "DONE saves the layout")

	# Closed, the editor's controls ignore touches: play must not move them.
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = saved * controls.size
	controls._input(touch)
	check(controls._dragging == &"" and (Tuning.touch_layout[&"fire"] as Vector2).is_equal_approx(saved), "touches in play never move controls")

	# A new set of in-game controls uses the saved spot.
	var game_controls := TouchControls.new()
	ui.add_child(game_controls)
	await get_tree().process_frame
	check(game_controls._center(_button(game_controls, &"fire")).is_equal_approx(saved * game_controls.size), "in-game controls use the saved layout")

	# Several fingers at once: stick, fire (which also aims) and jump stay
	# independent, and lifting one never drops what the others hold.
	Tuning.touch_layout.clear()
	var stick_at := game_controls._stick_home() + Vector2(40, 0)
	var fire_at := game_controls._center(_button(game_controls, &"fire"))
	var jump_at := game_controls._center(_button(game_controls, &"jump"))
	game_controls._on_down(0, stick_at)
	game_controls._on_down(1, fire_at)
	game_controls._on_down(2, jump_at)
	game_controls._on_drag(1, fire_at + Vector2(30, 0), Vector2(30, 0))
	check(PlayerInput.touch_move.x > 0.0 and Input.is_action_pressed(&"fire") and Input.is_action_pressed(&"jump"), "stick, fire and jump hold together")
	check(PlayerInput._look_accum.x > 0.0, "the fire finger aims while the stick moves")
	game_controls._on_up(2)
	check(not Input.is_action_pressed(&"jump") and Input.is_action_pressed(&"fire") and PlayerInput.touch_move.x > 0.0, "lifting jump keeps fire and the stick")
	game_controls._on_up(0)
	check(PlayerInput.touch_move == Vector2.ZERO and Input.is_action_pressed(&"fire"), "lifting the stick keeps fire")
	game_controls._on_up(1)
	check(not Input.is_action_pressed(&"fire"), "lifting the last finger releases fire")
	PlayerInput.clear_touch()

	# Without FSR (here, headless), a scaled-down 3D view gets the sharpening pass.
	Tuning.render_scale = 0.7
	Tuning.apply_graphics()
	check(Tuning._sharpen.visible, "a scaled 3D view is sharpened without FSR")
	Tuning.render_scale = 1.0
	Tuning.apply_graphics()
	check(not Tuning._sharpen.visible, "a full-resolution view is not sharpened")

	Tuning.touch_layout.clear()
	Tuning.save_settings()
	print("OK" if failures.is_empty() else "%d FAILURES" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)

func _button(controls: TouchControls, action: StringName) -> Dictionary:
	for b: Dictionary in controls._buttons:
		if b.action == action:
			return b
	return {}

func fire_default(controls: TouchControls, b: Dictionary) -> Vector2:
	return controls.size + (b["offset"] as Vector2) * controls._scale()
