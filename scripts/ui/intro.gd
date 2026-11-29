extends Node
## Boot intro: fades in the logo, holds, fades out, then loads the main menu.
## Skip by tapping / clicking anywhere.

const NEXT_SCENE := "res://scenes/menu.tscn"
const FADE_IN  := 0.6
const HOLD     := 1.5
const FADE_OUT := 0.6

@onready var logo:     TextureRect = $Logo
@onready var tween_node: Node = self   # we create tweens on self
var _skipped := false


func _ready() -> void:
	logo.modulate.a = 0.0
	_play()


func _play() -> void:
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, FADE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(HOLD)
	tw.tween_property(logo, "modulate:a", 0.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_go_to_menu)


func _go_to_menu() -> void:
	if _skipped:
		return
	_skipped = true
	get_tree().change_scene_to_file(NEXT_SCENE)


func _input(event: InputEvent) -> void:
	if _skipped:
		return
	var is_tap   := event is InputEventScreenTouch and event.pressed
	var is_click := event is InputEventMouseButton and event.pressed
	var is_key   := event is InputEventKey and event.pressed
	if is_tap or is_click or is_key:
		_skipped = true
		# Kill tween cleanly then go
		for tw in get_tree().get_processed_tweens():
			tw.kill()
		logo.modulate.a = 0.0
		get_tree().change_scene_to_file(NEXT_SCENE)
