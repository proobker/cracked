extends CanvasLayer
## Boot intro: fades in the logo, holds, fades out, then loads the main menu.
## Skip by tapping / clicking / pressing any key.

const NEXT_SCENE := "res://scenes/menu.tscn"
const FADE_IN  := 0.6
const HOLD     := 1.5
const FADE_OUT := 0.6

@onready var logo: TextureRect = $Control/Logo
var _tween: Tween
var _done := false


func _ready() -> void:
	logo.modulate.a = 0.0
	_play()


func _play() -> void:
	_tween = create_tween()
	_tween.tween_property(logo, "modulate:a", 1.0, FADE_IN).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(HOLD)
	_tween.tween_property(logo, "modulate:a", 0.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_advance)


func _advance() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file(NEXT_SCENE)


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventKey and event.pressed)
	if skip:
		if _tween:
			_tween.kill()
		_advance()
