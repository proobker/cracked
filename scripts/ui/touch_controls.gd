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
	{"action": &"grenade", "label": "GRENADE", "icon": "gun_frag", "offset": Vector2(-410, -180), "r": 36.0},
	{"action": &"fire", "label": "FIRE", "icon": "touch_fire", "offset": Vector2(-170, -200), "r": 72.0},
	{"action": &"jump", "label": "JUMP", "icon": "touch_jump", "offset": Vector2(-80, -86), "r": 48.0},
	{"action": &"crouch", "label": "SLIDE", "icon": "touch_slide", "offset": Vector2(-205, -66), "r": 44.0},
	{"action": &"dash", "label": "DASH", "icon": "touch_dash", "offset": Vector2(-310, -96), "r": 44.0},
	{"action": &"reload", "label": "RELOAD", "icon": "touch_reload", "offset": Vector2(-78, -320), "r": 36.0},
	{"action": &"swap", "label": "SWAP", "icon": "touch_swap", "offset": Vector2(-178, -345), "r": 38.0},
	{"action": &"scope", "label": "SCOPE", "icon": "touch_scope", "offset": Vector2(-300, -252), "r": 38.0},
	{"action": &"pause", "label": "PAUSE", "icon": "", "offset": Vector2(0, 92), "r": 30.0, "top": true},
]
## Ring colour per button: the trigger stands out, throwables match their blast.
const ACCENTS := {&"fire": Color(1.0, 0.3, 0.38), &"grenade": Color(1.0, 0.55, 0.15)}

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
		_draw_button(b, alpha, font)
	_draw_stick(alpha, font)


## A glassy disc: dark fill so it reads on any wall, a bezel ring in the
## button's accent, a cooldown sweep, and a white icon. Pressed sinks and fills.
func _draw_button(b: Dictionary, alpha: float, font: Font) -> void:
	var action: StringName = b["action"]
	var c := _center(b)
	var r: float = float(b["r"]) * _scale()
	var held: bool = _is_action_held(action) or _dragging == action
	var ready := _ready_fraction(action)
	var accent: Color = ACCENTS.get(action, UiTheme.CYAN)
	var live := ready >= 1.0
	if held:
		r *= 0.94
	draw_circle(c, r, Color(0.02, 0.04, 0.09, minf(alpha * 1.3, 0.85)))
	draw_circle(c, r, Color(accent, alpha * (0.45 if held else 0.1)))
	draw_arc(c, r * 0.8, 0.0, TAU, 40, Color(1, 1, 1, alpha * 0.12), 1.5, true)
	draw_arc(c, r, 0.0, TAU, 48, Color(Color.WHITE if held else accent, alpha * (1.6 if live else 0.5)), 3.0, true)
	if ready > 0.0 and ready < 1.0:
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * ready, 48, Color(accent, minf(alpha * 2.0, 1.0)), 4.0, true)
	var ink := Color(1, 1, 1, minf(alpha * (2.2 if live else 0.9), 1.0))
	var icon: String = b["icon"]
	if icon.is_empty():
		# Pause: two bars, no texture needed.
		var bar := Vector2(r * 0.18, r * 0.75)
		draw_rect(Rect2(c + Vector2(-r * 0.32, -bar.y / 2.0), bar), ink)
		draw_rect(Rect2(c + Vector2(r * 0.14, -bar.y / 2.0), bar), ink)
	else:
		var side: float = r * {&"fire": 1.0, &"grenade": 1.35}.get(action, 1.1)
		draw_texture_rect(UiIcons.texture(icon), Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false, ink)
	if action == &"grenade" and player:
		# Charges left, as a badge on the rim.
		var at := c + Vector2(r * 0.72, -r * 0.72)
		var badge := maxf(11.0, r * 0.34)
		draw_circle(at, badge, Color(accent, minf(alpha * 2.0, 1.0)))
		_text(font, at, str(player.grenades), roundi(badge * 1.2), Color(0.02, 0.04, 0.09))
	if editing:
		_text(font, c + Vector2(0, r + 16), String(b["label"]), 13, Color(1, 1, 1, 0.85))


func _draw_stick(alpha: float, font: Font) -> void:
	# The stick always sits at home; only the knob moves.
	var radius := STICK_RADIUS * _scale()
	var home := _stick_home()
	var held := _stick_finger != -1
	if editing:
		alpha = maxf(alpha, 0.6)
		held = _dragging == &"stick"
	draw_circle(home, radius, Color(0.02, 0.04, 0.09, minf(alpha * 1.1, 0.75)))
	draw_arc(home, radius, 0.0, TAU, 56, Color(UiTheme.CYAN, alpha * (1.6 if held else 0.9)), 3.0, true)
	draw_arc(home, radius * 0.62, 0.0, TAU, 40, Color(1, 1, 1, alpha * 0.12), 1.5, true)
	# Direction ticks at the rim.
	for i in 4:
		var dir := Vector2.from_angle(TAU * i / 4.0)
		var tip := home + dir * radius * 0.88
		var side := dir.orthogonal() * radius * 0.07
		draw_colored_polygon(PackedVector2Array([tip, tip - dir * radius * 0.1 + side, tip - dir * radius * 0.1 - side]),
			Color(1, 1, 1, alpha * (1.2 if held else 0.7)))
	if editing:
		_text(font, home + Vector2(0, radius + 16), "MOVE", 13, Color(1, 1, 1, 0.85))
	var knob := _stick_knob if held and not editing else home
	if held and not editing:
		var sprinting := PlayerInput.touch_sprint
		draw_arc(home, radius * SPRINT_RING, 0.0, TAU, 56, Color(UiTheme.GOLD, alpha * (1.8 if sprinting else 0.6)), 3.0 if sprinting else 2.0, true)
	var kr := radius * 0.4
	draw_circle(knob, kr, Color(UiTheme.CYAN, minf(alpha * (1.0 if held else 0.45), 0.9)))
	draw_circle(knob, kr * 0.72, Color(1, 1, 1, minf(alpha * (0.5 if held else 0.25), 0.6)))
	draw_arc(knob, kr, 0.0, TAU, 40, Color(1, 1, 1, minf(alpha * 2.0, 1.0)), 2.0, true)


func _text(font: Font, center: Vector2, text: String, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	draw_string(font, center + Vector2(-w / 2.0, font_size / 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
