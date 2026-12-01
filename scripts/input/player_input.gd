extends Node
## The single input layer (plans.md §4, Controls). Touch, gamepad, and
## keyboard/mouse all become the same intents. Gameplay reads intents from
## here and from Input actions, never raw touch events. Autoloaded as
## `PlayerInput`.

## Landscape height of a typical phone. Touch controls are drawn for it, so a
## bigger screen (a tablet) shrinks them back to this physical size.
const PHONE_HEIGHT_INCHES := 3.0

## Set by the touch stick. Wins over keyboard/gamepad while non-zero.
var touch_move := Vector2.ZERO
var touch_sprint := false

var _look_accum := Vector2.ZERO # degrees: x = yaw, y = pitch


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_key("move_forward", KEY_W)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_key("move_back", KEY_S)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_key("move_left", KEY_A)
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_key("move_right", KEY_D)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_key("sprint", KEY_SHIFT)
	_button("sprint", JOY_BUTTON_LEFT_STICK)
	_key("jump", KEY_SPACE)
	_button("jump", JOY_BUTTON_A)
	_key("crouch", KEY_C)
	_key("crouch", KEY_CTRL)
	_button("crouch", JOY_BUTTON_B)
	_key("dash", KEY_Q)
	_button("dash", JOY_BUTTON_RIGHT_SHOULDER)
	_key("grenade", KEY_G)
	_button("grenade", JOY_BUTTON_LEFT_SHOULDER)
	_key("reload", KEY_R)
	_button("reload", JOY_BUTTON_X)
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_key("swap", KEY_TAB)
	_mouse("swap", MOUSE_BUTTON_WHEEL_DOWN)
	_mouse("swap", MOUSE_BUTTON_WHEEL_UP)
	_button("swap", JOY_BUTTON_Y)
	_key("weapon_1", KEY_1)
	_key("weapon_2", KEY_2)
	_key("weapon_3", KEY_3)
	_mouse("scope", MOUSE_BUTTON_RIGHT)
	_axis("scope", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_key("pause", KEY_ESCAPE)
	_button("pause", JOY_BUTTON_START)


func move_vector() -> Vector2:
	if touch_move != Vector2.ZERO:
		return touch_move
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func wants_sprint() -> bool:
	return touch_sprint or Input.is_action_pressed("sprint")


## Returns this frame's look in degrees and clears the accumulator.
func consume_look(delta: float) -> Vector2:
	var pad := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	var out: Vector2 = (_look_accum + pad * Tuning.pad_look_deg_per_sec * delta) * Tuning.sensitivity
	_look_accum = Vector2.ZERO
	return out


## A swipe across the screen height, or across a phone's height on a taller
## screen, turns touch_look_deg_per_screen: the same thumb travel turns as far
## on a tablet as on a phone.
func add_touch_look(relative: Vector2) -> void:
	var height: float = get_viewport().get_visible_rect().size.y
	height = minf(height, _units_per_inch() * PHONE_HEIGHT_INCHES)
	_look_accum += relative / height * Tuning.touch_look_deg_per_screen


## Multiplies touch control sizes: 1.0 on a phone, less on a bigger screen so
## a tablet gets thumb-sized controls rather than phone ones blown up.
func touch_fit() -> float:
	return clampf(_units_per_inch() * PHONE_HEIGHT_INCHES / 720.0, 0.5, 1.0)


## UI units per physical inch. Infinite off mobile, where DPI is unreliable
## and screens are not held, so nothing is fitted there.
func _units_per_inch() -> float:
	if not OS.has_feature("mobile"):
		return INF
	var units: float = get_viewport().get_visible_rect().size.y
	var inches := DisplayServer.window_get_size().y / float(DisplayServer.screen_get_dpi())
	return units / inches if inches > 0.0 else INF


func press(action: StringName) -> void:
	Input.action_press(action)


func release(action: StringName) -> void:
	Input.action_release(action)


func clear_touch() -> void:
	touch_move = Vector2.ZERO
	touch_sprint = false
	_look_accum = Vector2.ZERO


## Desktop touch capability does not imply the absence of a mouse.
## Captured is relative FPS aiming; confined is a visible menu cursor.
func set_mouse_capture(capture: bool) -> void:
	if OS.has_feature("mobile"):
		return
	var target := Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_CONFINED
	if Input.mouse_mode != target:
		_look_accum = Vector2.ZERO
		Input.mouse_mode = target


func release_pointer() -> void:
	_look_accum = Vector2.ZERO
	for action in ["fire", "scope", "grenade", "swap"]:
		Input.action_release(action)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and not get_tree().paused and motion.device != InputEvent.DEVICE_ID_EMULATION and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look_accum += motion.screen_relative * Tuning.mouse_sens_deg_per_px


func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)


func _key(action: StringName, keycode: Key) -> void:
	_ensure(action)
	if OS.has_feature("mobile"):
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


## Desktop bindings remain available on touch-capable laptops. Mobile uses
## touch actions; its menu-emulated mouse clicks must not fire the gun.
func _mouse(action: StringName, button: MouseButton) -> void:
	_ensure(action)
	if OS.has_feature("mobile"):
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _button(action: StringName, button: JoyButton) -> void:
	_ensure(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _axis(action: StringName, axis: JoyAxis, value: float) -> void:
	_ensure(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)
