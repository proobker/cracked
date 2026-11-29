class_name TouchControls
extends Control
## On-screen controls (§4, Controls). Owns no gameplay: it turns fingers into
## intents on PlayerInput. Handles raw multi-touch itself, so a thumb on the
## stick never steals a thumb on the fire button.

const STICK_RADIUS := 90.0
const SPRINT_RING := 1.15 # push this far past the stick's edge to sprint
## The stick never moves: a touch this many radii from its home grabs it.
const STICK_GRAB := 2.0
## Home of the stick, from the bottom-left corner.
const STICK_HOME := Vector2(180, -170)

## Default button centers are offsets from the bottom-right corner, except
## "pause", which is offset from the top center. Tuning.touch_layout
## overrides any of them, and the stick ("stick"), with a spot the player chose.
var _buttons: Array[Dictionary] = [
	{"action": &"grenade", "label": "G", "offset": Vector2(-410, -180), "r": 36.0},
	{"action": &"fire", "label": "FIRE", "offset": Vector2(-170, -200), "r": 72.0},
	{"action": &"jump", "label": "JUMP", "offset": Vector2(-80, -86), "r": 48.0},
	{"action": &"crouch", "label": "SLIDE", "offset": Vector2(-205, -66), "r": 44.0},
	{"action": &"dash", "label": "DASH", "offset": Vector2(-310, -96), "r": 44.0},
	{"action": &"reload", "label": "R", "offset": Vector2(-78, -320), "r": 36.0},
	{"action": &"swap", "label": "SWAP", "offset": Vector2(-178, -345), "r": 38.0},
	{"action": &"scope", "label": "SCOPE", "offset": Vector2(-300, -252), "r": 38.0},
	{"action": &"pause", "label": "II", "offset": Vector2(0, 92), "r": 30.0, "top": true},
]

## Optional: lets buttons show when they are unavailable.
var player: Player
## Layout editing (TouchLayoutEditor): a drag moves a control instead of
## pressing it, the mouse works too, and nothing reaches PlayerInput.
var editing := false

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_knob := Vector2.ZERO
var _look_finger := -1
var _button_fingers := {} # finger index -> Array[StringName]
var _dragging: StringName = &"" # the control being moved while editing


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = editing or DisplayServer.is_touchscreen_available()


func _process(_delta: float) -> void:
	if visible and player:
		queue_redraw()


func _exit_tree() -> void:
	reset()


## Hidden under overlays (pause, death, win) so no button sits on top of
## theirs. Only ever shown on a touchscreen.
func set_shown(shown: bool) -> void:
	visible = shown and DisplayServer.is_touchscreen_available()


## Releases every held finger. Called on pause so nothing stays pressed.
func reset() -> void:
	if is_instance_valid(player):
		player.cancel_grenade()
	for actions: Array in _button_fingers.values():
		for action in actions:
			PlayerInput.release(action)
	_button_fingers.clear()
	_dragging = &""
	_stick_finger = -1
	_look_finger = -1
	PlayerInput.clear_touch()
	queue_redraw()


func _is_action_held(action: StringName) -> bool:
	for actions: Array in _button_fingers.values():
		if actions.has(action):
			return true
	return false


func _buttons_at(pos: Vector2, slop: float = 1.0) -> Array[StringName]:
	var result: Array[StringName] = []
	for b in _buttons:
		if pos.distance_to(_center(b)) <= float(b["r"]) * _scale() * slop:
			result.append(b["action"])
	return result


func _input(event: InputEvent) -> void:
	# In the tree, not just this node: the layout editor's copy stays visible
	# itself while the hidden editor holds it, and must not grab play touches.
	if not is_visible_in_tree():
		return
	if editing:
		_edit_input(event)
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			_on_down(touch.index, touch.position)
		else:
			_on_up(touch.index)
		return
	var drag := event as InputEventScreenDrag
	if drag:
		_on_drag(drag.index, drag.position, drag.relative)


func _on_down(finger: int, pos: Vector2) -> void:
	var hits := _buttons_at(pos, 1.15)
	if not hits.is_empty():
		_button_fingers[finger] = hits
		for action in hits:
			PlayerInput.press(action)
			# The fire button doubles as a look zone: drag while firing (§4).
			if action == &"fire" and _look_finger == -1:
				_look_finger = finger
		queue_redraw()
		return
	var home := _stick_home()
	if _stick_finger == -1 and pos.distance_to(home) <= STICK_RADIUS * _scale() * STICK_GRAB:
		_stick_finger = finger
		_stick_origin = home
		_move_stick(pos)
	elif _look_finger == -1:
		_look_finger = finger


func _on_drag(finger: int, pos: Vector2, relative: Vector2) -> void:
	if _button_fingers.has(finger):
		var actions: Array = _button_fingers[finger]
		if actions.has(&"grenade"):
			for b in _buttons:
				if b.action == &"grenade" and pos.distance_to(_center(b)) > float(b.r) * _scale() * 1.5:
					if is_instance_valid(player):
						player.cancel_grenade()
					PlayerInput.release(&"grenade")
					actions.erase(&"grenade")
	if finger == _stick_finger:
		_move_stick(pos)
	if finger == _look_finger:
		PlayerInput.add_touch_look(relative)


func _move_stick(pos: Vector2) -> void:
	var radius := STICK_RADIUS * _scale()
	var offset := pos - _stick_origin
	PlayerInput.touch_sprint = offset.length() / radius > SPRINT_RING
	PlayerInput.touch_move = offset.limit_length(radius) / radius
	_stick_knob = _stick_origin + offset.limit_length(radius)
	queue_redraw()


func _stick_home() -> Vector2:
	if Tuning.touch_layout.has(&"stick"):
		return Tuning.touch_layout[&"stick"] * size
	return Vector2(0.0, size.y) + STICK_HOME * _scale()


## Picks up the control under a finger (or the mouse, off a touchscreen),
## follows it, and drops it where it is let go.
func _edit_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if not DisplayServer.is_touchscreen_available():
		var click := event as InputEventMouseButton
		if click and click.button_index == MOUSE_BUTTON_LEFT:
			_edit_press(click.pressed, click.position)
		var motion := event as InputEventMouseMotion
		if motion and _dragging != &"":
			_move_control(_dragging, motion.position)
	if touch and touch.index == 0:
		_edit_press(touch.pressed, touch.position)
	elif drag and drag.index == 0 and _dragging != &"":
		_move_control(_dragging, drag.position)


func _edit_press(pressed: bool, pos: Vector2) -> void:
	if not pressed:
		_dragging = &""
		queue_redraw()
		return
	_dragging = _control_at(pos)
	if _dragging != &"":
		get_viewport().set_input_as_handled()
		_move_control(_dragging, pos)


func _control_at(pos: Vector2) -> StringName:
	for b in _buttons:
		if pos.distance_to(_center(b)) <= float(b["r"]) * _scale():
			return b["action"]
	if pos.distance_to(_stick_home()) <= STICK_RADIUS * _scale():
		return &"stick"
	return &""


## Moves a control's center to pos, kept fully on screen.
func _move_control(key: StringName, pos: Vector2) -> void:
	var r := STICK_RADIUS * _scale()
	for b in _buttons:
		if b["action"] == key:
			r = float(b["r"]) * _scale()
	var at := pos.clamp(Vector2(r, r), (size - Vector2(r, r)).max(Vector2(r, r)))
	Tuning.touch_layout[key] = at / size
	queue_redraw()


func _on_up(finger: int) -> void:
	if _button_fingers.has(finger):
		var actions: Array = _button_fingers[finger]
		_button_fingers.erase(finger)
		for action in actions:
			if not _is_action_held(action):
				PlayerInput.release(action)
	if finger == _stick_finger:
		_stick_finger = -1
		PlayerInput.clear_touch()
	if finger == _look_finger:
		_look_finger = -1
	queue_redraw()


## 1.0 when the action can be used now; a fraction while it recharges.
func _ready_fraction(action: StringName) -> float:
	if player == null:
		return 1.0
	match action:
		&"dash":
			return player.dash_ready_fraction()
		&"grenade":
			return 1.0 if player.grenades > 0 else 0.0
		&"scope":
			return 1.0 if player.weapon.can_scope else 0.0
	return 1.0


## The player's CONTROL SIZE, fitted to the screen's physical size.
func _scale() -> float:
	return Tuning.touch_scale * PlayerInput.touch_fit()


func _center(b: Dictionary) -> Vector2:
	if Tuning.touch_layout.has(b["action"]):
		return Tuning.touch_layout[b["action"]] * size
	# The top button stays clear of the HUD title, whatever its size.
	if b.get("top", false):
		return Vector2(size.x / 2.0, 0.0) + b["offset"]
	return size + b["offset"] * _scale()


func _draw() -> void:
	var alpha: float = maxf(Tuning.touch_opacity, 0.6) if editing else Tuning.touch_opacity
	var font := ThemeDB.fallback_font
	for b in _buttons:
		var c := _center(b)
		var r: float = float(b["r"]) * _scale()
		var held: bool = _is_action_held(b["action"]) or _dragging == b["action"]
		var ready := _ready_fraction(b["action"])
		var ring := Color(0.3, 0.95, 1.0, alpha * (1.0 if ready >= 1.0 else 0.35))
		draw_circle(c, r, Color(1, 1, 1, alpha * (0.5 if held else 0.18)))
		draw_arc(c, r, 0.0, TAU, 48, ring, 3.0)
		if ready < 1.0 and ready > 0.0:
			draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * ready, 48, Color(0.3, 0.95, 1.0, alpha), 3.0)
		var label: String = b["label"]
		var font_size := roundi(18 * minf(_scale(), 1.0))
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string(font, c + Vector2(-text_size.x / 2.0, font_size / 3.0), label,
			HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(1, 1, 1, alpha * 1.6))

	# The stick always sits at home; only the knob moves.
	var radius := STICK_RADIUS * _scale()
	var home := _stick_home()
	var held := _stick_finger != -1
	if editing:
		# Brighter than in play, so every control is easy to find and grab.
		alpha = maxf(alpha, 0.6)
		var moving := _dragging == &"stick"
		draw_circle(home, radius, Color(1, 1, 1, alpha * (0.3 if moving else 0.14)))
		draw_arc(home, radius, 0.0, TAU, 48, Color(1, 1, 1, alpha), 3.0)
		var font_size := roundi(18 * minf(_scale(), 1.0))
		var text_size := font.get_string_size("MOVE", HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string(font, home + Vector2(-text_size.x / 2.0, font_size / 3.0), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(1, 1, 1, alpha * 1.6))
		return
	draw_circle(home, radius, Color(1, 1, 1, alpha * (0.14 if held else 0.08)))
	draw_arc(home, radius, 0.0, TAU, 48, Color(1, 1, 1, alpha * (1.0 if held else 0.5)), 3.0 if held else 2.0)
	if held:
		draw_arc(home, radius * SPRINT_RING, 0.0, TAU, 48, Color(1, 0.8, 0.2, alpha * 0.6), 2.0)
	draw_circle(_stick_knob if held else home, radius * 0.4, Color(1, 1, 1, alpha * (1.0 if held else 0.45)))
