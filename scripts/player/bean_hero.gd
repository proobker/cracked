class_name BeanHero
extends Node3D
## Procedural 3D Bean Hero character.
## Fully customizable with skin colors, glasses, headwear/accessories, and expressions.
## Features idle breathing, bobbing, blinking, and manual rotation preview.

signal customization_changed(data: Dictionary)

const SAVE_PATH := "user://bean_customization.json"

const COLORS := {
	"cyan": {"name": "Cyber Cyan", "color": Color(0.15, 0.85, 1.0), "metallic": 0.15, "roughness": 0.3},
	"pink": {"name": "Neon Pink", "color": Color(1.0, 0.2, 0.65), "metallic": 0.2, "roughness": 0.25},
	"gold": {"name": "Golden Champion", "color": Color(1.0, 0.82, 0.2), "metallic": 0.8, "roughness": 0.2},
	"lime": {"name": "Acid Lime", "color": Color(0.25, 0.95, 0.35), "metallic": 0.1, "roughness": 0.35},
	"purple": {"name": "Void Purple", "color": Color(0.65, 0.25, 1.0), "metallic": 0.3, "roughness": 0.3},
	"orange": {"name": "Solar Flare", "color": Color(1.0, 0.52, 0.1), "metallic": 0.15, "roughness": 0.3},
	"black": {"name": "Stealth Shadow", "color": Color(0.12, 0.12, 0.16), "metallic": 0.4, "roughness": 0.4},
	"white": {"name": "Arctic Frost", "color": Color(0.95, 0.96, 0.98), "metallic": 0.1, "roughness": 0.2},
	"crimson": {"name": "Blood Ruby", "color": Color(0.92, 0.12, 0.25), "metallic": 0.5, "roughness": 0.25},
	"emerald": {"name": "Jade Matrix", "color": Color(0.1, 0.85, 0.55), "metallic": 0.2, "roughness": 0.28}
}

const GLASSES_LIST := ["none", "shades", "visor", "3d", "nerd", "aviator", "monocle"]
const STUFF_LIST := ["none", "halo", "headphones", "crown", "beanie", "top_hat", "horns", "antenna"]
const EXPRESSIONS := ["normal", "happy", "cool", "wink"]

var color_id := "cyan"
var glasses_id := "shades"
var stuff_id := "headphones"
var expression_id := "normal"

var _root_node: Node3D
var _body_mesh: MeshInstance3D
var _body_mat: StandardMaterial3D
var _left_eye: MeshInstance3D
var _right_eye: MeshInstance3D
var _left_highlight: MeshInstance3D
var _right_highlight: MeshInstance3D
var _glasses_pivot: Node3D
var _stuff_pivot: Node3D
var _left_foot: MeshInstance3D
var _right_foot: MeshInstance3D
var _left_hand: MeshInstance3D
var _right_hand: MeshInstance3D

var _anim_time := 0.0
var _blink_timer := 3.0
var _blink_duration := 0.0
var _base_scale := Vector3.ONE
var _target_yaw := 0.0
var _current_yaw := 0.0
var interactive := true

func _ready() -> void:
	_build_skeleton()
	load_saved()
	_apply_all()

func _process(delta: float) -> void:
	_anim_time += delta
	# Smooth rotation to target yaw
	_current_yaw = lerp_angle(_current_yaw, _target_yaw, delta * 8.0)
	rotation.y = _current_yaw
	
	# Idle breathing and bobbing
	var breathe: float = sin(_anim_time * 2.8) * 0.02
	var bob: float = sin(_anim_time * 2.0) * 0.035
	_root_node.position.y = 0.55 + bob
	_root_node.scale = Vector3(1.0 - breathe * 0.5, 1.0 + breathe, 1.0 - breathe * 0.5)
	
	# Feet slight counter-sway
	_left_foot.position.y = -0.45 - bob * 0.5
	_right_foot.position.y = -0.45 - bob * 0.5
	
	# Hands gentle float
	var hand_bob: float = cos(_anim_time * 2.5) * 0.02
	_left_hand.position.y = 0.05 + hand_bob
	_right_hand.position.y = 0.05 - hand_bob
	
	# Blinking
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_duration = 0.14
		_blink_timer = randf_range(2.5, 5.0)
	if _blink_duration > 0.0:
		_blink_duration -= delta
		var eye_scale_y: float = 0.1 if _blink_duration > 0.0 else 1.0
		_left_eye.scale.y = eye_scale_y
		if expression_id != "wink":
			_right_eye.scale.y = eye_scale_y
	else:
		_left_eye.scale.y = 1.0
		if expression_id != "wink":
			_right_eye.scale.y = 1.0

func rotate_bean(delta_rad: float) -> void:
	_target_yaw += delta_rad

func set_color(id: String) -> void:
	if COLORS.has(id):
		color_id = id
		_update_body_material()
		save_current()

func set_glasses(id: String) -> void:
	if GLASSES_LIST.has(id):
		glasses_id = id
		_rebuild_glasses()
		save_current()

func set_stuff(id: String) -> void:
	if STUFF_LIST.has(id):
		stuff_id = id
		_rebuild_stuff()
		save_current()

func set_expression(id: String) -> void:
	if EXPRESSIONS.has(id):
		expression_id = id
		_update_expression()
		save_current()

func get_data() -> Dictionary:
	return {
		"color": color_id,
		"glasses": glasses_id,
		"stuff": stuff_id,
		"expression": expression_id
	}

func apply_data(data: Dictionary) -> void:
	if data.has("color") and COLORS.has(str(data.color)):
		color_id = str(data.color)
	if data.has("glasses") and GLASSES_LIST.has(str(data.glasses)):
		glasses_id = str(data.glasses)
	if data.has("stuff") and STUFF_LIST.has(str(data.stuff)):
		stuff_id = str(data.stuff)
	if data.has("expression") and EXPRESSIONS.has(str(data.expression)):
		expression_id = str(data.expression)
	_apply_all()

func save_current() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(get_data(), "\t"))
	customization_changed.emit(get_data())

func load_saved() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				apply_data(parsed)

func _apply_all() -> void:
	_update_body_material()
	_update_expression()
	_rebuild_glasses()
	_rebuild_stuff()

func _build_skeleton() -> void:
	_root_node = Node3D.new()
	add_child(_root_node)
	
	# Body: smooth bean capsule
	_body_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 0.95
	capsule.radial_segments = 32
	capsule.rings = 16
	_body_mesh.mesh = capsule
	_body_mat = StandardMaterial3D.new()
	_body_mesh.material_override = _body_mat
	_root_node.add_child(_body_mesh)
	
	# Eyes container
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.05, 0.05, 0.08)
	eye_mat.roughness = 0.1
	eye_mat.metallic = 0.1
	
	var highlight_mat := StandardMaterial3D.new()
	highlight_mat.albedo_color = Color.WHITE
	highlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	# Left Eye
	_left_eye = MeshInstance3D.new()
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.055
	eye_mesh.height = 0.11
	eye_mesh.radial_segments = 16
	eye_mesh.rings = 8
	_left_eye.mesh = eye_mesh
	_left_eye.material_override = eye_mat
	_left_eye.scale = Vector3(0.8, 1.25, 0.4)
	_left_eye.position = Vector3(-0.11, 0.18, 0.30)
	_root_node.add_child(_left_eye)
	
	_left_highlight = MeshInstance3D.new()
	var hl_mesh := SphereMesh.new()
	hl_mesh.radius = 0.016
	hl_mesh.height = 0.032
	_left_highlight.mesh = hl_mesh
	_left_highlight.material_override = highlight_mat
	_left_highlight.position = Vector3(-0.02, 0.025, 0.05)
	_left_eye.add_child(_left_highlight)
	
	# Right Eye
	_right_eye = MeshInstance3D.new()
	_right_eye.mesh = eye_mesh
	_right_eye.material_override = eye_mat
	_right_eye.scale = Vector3(0.8, 1.25, 0.4)
	_right_eye.position = Vector3(0.11, 0.18, 0.30)
	_root_node.add_child(_right_eye)
	
	_right_highlight = MeshInstance3D.new()
	_right_highlight.mesh = hl_mesh
	_right_highlight.material_override = highlight_mat
	_right_highlight.position = Vector3(-0.02, 0.025, 0.05)
	_right_eye.add_child(_right_highlight)
	
	# Glasses pivot
	_glasses_pivot = Node3D.new()
	_glasses_pivot.position = Vector3(0, 0.18, 0.31)
	_root_node.add_child(_glasses_pivot)
	
	# Stuff pivot
	_stuff_pivot = Node3D.new()
	_stuff_pivot.position = Vector3(0, 0.48, 0.0)
	_root_node.add_child(_stuff_pivot)
	
	# Feet
	var shoe_mat := StandardMaterial3D.new()
	shoe_mat.albedo_color = Color(0.15, 0.16, 0.22)
	shoe_mat.roughness = 0.4
	
	var foot_mesh := SphereMesh.new()
	foot_mesh.radius = 0.11
	foot_mesh.height = 0.18
	
	_left_foot = MeshInstance3D.new()
	_left_foot.mesh = foot_mesh
	_left_foot.material_override = shoe_mat
	_left_foot.scale = Vector3(1.0, 0.7, 1.4)
	_left_foot.position = Vector3(-0.16, -0.45, 0.05)
	_root_node.add_child(_left_foot)
	
	_right_foot = MeshInstance3D.new()
	_right_foot.mesh = foot_mesh
	_right_foot.material_override = shoe_mat
	_right_foot.scale = Vector3(1.0, 0.7, 1.4)
	_right_foot.position = Vector3(0.16, -0.45, 0.05)
	_root_node.add_child(_right_foot)
	
	# Hands
	var hand_mat := StandardMaterial3D.new()
	hand_mat.albedo_color = Color(0.95, 0.95, 0.98)
	hand_mat.roughness = 0.3
	
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.08
	hand_mesh.height = 0.15
	
	_left_hand = MeshInstance3D.new()
	_left_hand.mesh = hand_mesh
	_left_hand.material_override = hand_mat
	_left_hand.scale = Vector3(0.9, 1.0, 1.1)
	_left_hand.position = Vector3(-0.38, 0.05, 0.05)
	_root_node.add_child(_left_hand)
	
	_right_hand = MeshInstance3D.new()
	_right_hand.mesh = hand_mesh
	_right_hand.material_override = hand_mat
	_right_hand.scale = Vector3(0.9, 1.0, 1.1)
	_right_hand.position = Vector3(0.38, 0.05, 0.05)
	_root_node.add_child(_right_hand)

func _update_body_material() -> void:
	if not _body_mat:
		return
	var cinfo: Dictionary = COLORS.get(color_id, COLORS["cyan"])
	_body_mat.albedo_color = cinfo.color
	_body_mat.metallic = cinfo.metallic
	_body_mat.roughness = cinfo.roughness

func _update_expression() -> void:
	if not _left_eye or not _right_eye:
		return
	match expression_id:
		"normal":
			_left_eye.scale = Vector3(0.8, 1.25, 0.4)
			_right_eye.scale = Vector3(0.8, 1.25, 0.4)
			_right_highlight.visible = true
		"happy":
			_left_eye.scale = Vector3(0.9, 0.7, 0.4)
			_right_eye.scale = Vector3(0.9, 0.7, 0.4)
			_right_highlight.visible = true
		"cool":
			_left_eye.scale = Vector3(0.85, 0.65, 0.4)
			_right_eye.scale = Vector3(0.85, 0.65, 0.4)
			_right_highlight.visible = true
		"wink":
			_left_eye.scale = Vector3(0.8, 1.25, 0.4)
			_right_eye.scale = Vector3(0.9, 0.15, 0.4)
			_right_highlight.visible = false

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()

func _rebuild_glasses() -> void:
	_clear_children(_glasses_pivot)
	if glasses_id == "none":
		return
	
	match glasses_id:
		"shades":
			# Cool Sunglasses / Matrix shades
			var frame_mat := StandardMaterial3D.new()
			frame_mat.albedo_color = Color(0.08, 0.08, 0.1)
			frame_mat.metallic = 0.5
			frame_mat.roughness = 0.2
			
			var lens_mat := StandardMaterial3D.new()
			lens_mat.albedo_color = Color(0.02, 0.02, 0.05)
			lens_mat.metallic = 0.8
			lens_mat.roughness = 0.1
			
			var bridge := MeshInstance3D.new()
			var b_mesh := BoxMesh.new()
			b_mesh.size = Vector3(0.38, 0.025, 0.02)
			bridge.mesh = b_mesh
			bridge.material_override = frame_mat
			_glasses_pivot.add_child(bridge)
			
			for side in [-1.0, 1.0]:
				var lens := MeshInstance3D.new()
				var l_mesh := BoxMesh.new()
				l_mesh.size = Vector3(0.14, 0.075, 0.02)
				lens.mesh = l_mesh
				lens.material_override = lens_mat
				lens.position = Vector3(side * 0.11, -0.01, 0.01)
				_glasses_pivot.add_child(lens)
		
		"visor":
			# Cyber Visor (glowing neon)
			var visor_mat := StandardMaterial3D.new()
			visor_mat.albedo_color = Color(0.1, 0.9, 1.0)
			visor_mat.emission_enabled = true
			visor_mat.emission = Color(0.1, 0.9, 1.0)
			visor_mat.emission_energy_multiplier = 2.5
			
			var visor := MeshInstance3D.new()
			var v_mesh := BoxMesh.new()
			v_mesh.size = Vector3(0.42, 0.085, 0.04)
			visor.mesh = v_mesh
			visor.material_override = visor_mat
			_glasses_pivot.add_child(visor)
		
		"3d":
			# Retro 3D glasses (White frame, red/cyan lenses)
			var white_mat := StandardMaterial3D.new()
			white_mat.albedo_color = Color.WHITE
			
			var red_mat := StandardMaterial3D.new()
			red_mat.albedo_color = Color(0.9, 0.1, 0.2)
			red_mat.roughness = 0.2
			
			var blue_mat := StandardMaterial3D.new()
			blue_mat.albedo_color = Color(0.1, 0.6, 0.9)
			blue_mat.roughness = 0.2
			
			var frame := MeshInstance3D.new()
			var f_mesh := BoxMesh.new()
			f_mesh.size = Vector3(0.38, 0.08, 0.02)
			frame.mesh = f_mesh
			frame.material_override = white_mat
			_glasses_pivot.add_child(frame)
			
			var red_lens := MeshInstance3D.new()
			var l_mesh := BoxMesh.new()
			l_mesh.size = Vector3(0.12, 0.055, 0.025)
			red_lens.mesh = l_mesh
			red_lens.material_override = red_mat
			red_lens.position = Vector3(-0.1, 0, 0.005)
			_glasses_pivot.add_child(red_lens)
			
			var blue_lens := MeshInstance3D.new()
			blue_lens.mesh = l_mesh
			blue_lens.material_override = blue_mat
			blue_lens.position = Vector3(0.1, 0, 0.005)
			_glasses_pivot.add_child(blue_lens)
		
		"nerd":
			# Round nerd glasses
			var wire_mat := StandardMaterial3D.new()
			wire_mat.albedo_color = Color(0.1, 0.1, 0.1)
			wire_mat.roughness = 0.3
			
			var bridge := MeshInstance3D.new()
			var b_mesh := BoxMesh.new()
			b_mesh.size = Vector3(0.12, 0.02, 0.02)
			bridge.mesh = b_mesh
			bridge.material_override = wire_mat
			_glasses_pivot.add_child(bridge)
			
			for side in [-1.0, 1.0]:
				var rim := MeshInstance3D.new()
				var t_mesh := TorusMesh.new()
				t_mesh.inner_radius = 0.05
				t_mesh.outer_radius = 0.065
				rim.mesh = t_mesh
				rim.rotation.x = deg_to_rad(90)
				rim.material_override = wire_mat
				rim.position = Vector3(side * 0.11, 0, 0.01)
				_glasses_pivot.add_child(rim)
		
		"aviator":
			# Gold Aviators
			var gold_wire := StandardMaterial3D.new()
			gold_wire.albedo_color = Color(1.0, 0.85, 0.3)
			gold_wire.metallic = 0.9
			gold_wire.roughness = 0.15
			
			var tint_mat := StandardMaterial3D.new()
			tint_mat.albedo_color = Color(0.2, 0.15, 0.05, 0.8)
			tint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tint_mat.metallic = 0.6
			tint_mat.roughness = 0.1
			
			var bar := MeshInstance3D.new()
			var b_mesh := BoxMesh.new()
			b_mesh.size = Vector3(0.38, 0.018, 0.015)
			bar.mesh = b_mesh
			bar.material_override = gold_wire
			bar.position.y = 0.03
			_glasses_pivot.add_child(bar)
			
			for side in [-1.0, 1.0]:
				var lens := MeshInstance3D.new()
				var l_mesh := BoxMesh.new()
				l_mesh.size = Vector3(0.14, 0.09, 0.015)
				lens.mesh = l_mesh
				lens.material_override = tint_mat
				lens.position = Vector3(side * 0.11, -0.015, 0.01)
				_glasses_pivot.add_child(lens)
		
		"monocle":
			# Gold Monocle on right eye
			var gold_mat := StandardMaterial3D.new()
			gold_mat.albedo_color = Color(1.0, 0.82, 0.2)
			gold_mat.metallic = 0.9
			gold_mat.roughness = 0.1
			
			var rim := MeshInstance3D.new()
			var t_mesh := TorusMesh.new()
			t_mesh.inner_radius = 0.05
			t_mesh.outer_radius = 0.068
			rim.mesh = t_mesh
			rim.rotation.x = deg_to_rad(90)
			rim.material_override = gold_mat
			rim.position = Vector3(0.11, 0, 0.015)
			_glasses_pivot.add_child(rim)
			
			var chain := MeshInstance3D.new()
			var c_mesh := BoxMesh.new()
			c_mesh.size = Vector3(0.012, 0.14, 0.01)
			chain.mesh = c_mesh
			chain.material_override = gold_mat
			chain.position = Vector3(0.17, -0.08, 0.01)
			chain.rotation.z = deg_to_rad(-15)
			_glasses_pivot.add_child(chain)

func _rebuild_stuff() -> void:
	_clear_children(_stuff_pivot)
	if stuff_id == "none":
		return
	
	match stuff_id:
		"halo":
			var halo_mat := StandardMaterial3D.new()
			halo_mat.albedo_color = Color(1.0, 0.9, 0.3)
			halo_mat.emission_enabled = true
			halo_mat.emission = Color(1.0, 0.85, 0.2)
			halo_mat.emission_energy_multiplier = 3.0
			
			var halo := MeshInstance3D.new()
			var t_mesh := TorusMesh.new()
			t_mesh.inner_radius = 0.16
			t_mesh.outer_radius = 0.22
			halo.mesh = t_mesh
			halo.material_override = halo_mat
			halo.position.y = 0.16
			halo.rotation.x = deg_to_rad(12)
			_stuff_pivot.add_child(halo)
		
		"headphones":
			var hp_mat := StandardMaterial3D.new()
			hp_mat.albedo_color = Color(0.1, 0.12, 0.16)
			hp_mat.roughness = 0.3
			
			var glow_mat := StandardMaterial3D.new()
			glow_mat.albedo_color = Color(0.2, 0.9, 1.0)
			glow_mat.emission_enabled = true
			glow_mat.emission = Color(0.2, 0.9, 1.0)
			glow_mat.emission_energy_multiplier = 2.0
			
			# Arch band over head
			var band := MeshInstance3D.new()
			var t_mesh := TorusMesh.new()
			t_mesh.inner_radius = 0.33
			t_mesh.outer_radius = 0.37
			band.mesh = t_mesh
			band.material_override = hp_mat
			band.rotation.z = deg_to_rad(90)
			band.position.y = -0.1
			_stuff_pivot.add_child(band)
			
			# Left and Right earcups
			for side in [-1.0, 1.0]:
				var cup := MeshInstance3D.new()
				var c_mesh := CylinderMesh.new()
				c_mesh.top_radius = 0.11
				c_mesh.bottom_radius = 0.11
				c_mesh.height = 0.08
				cup.mesh = c_mesh
				cup.rotation.z = deg_to_rad(90)
				cup.material_override = hp_mat
				cup.position = Vector3(side * 0.36, -0.22, 0.0)
				_stuff_pivot.add_child(cup)
				
				var ring := MeshInstance3D.new()
				var r_mesh := CylinderMesh.new()
				r_mesh.top_radius = 0.06
				r_mesh.bottom_radius = 0.06
				r_mesh.height = 0.09
				ring.mesh = r_mesh
				ring.rotation.z = deg_to_rad(90)
				ring.material_override = glow_mat
				ring.position = Vector3(side * 0.365, -0.22, 0.0)
				_stuff_pivot.add_child(ring)
		
		"crown":
			var gold_mat := StandardMaterial3D.new()
			gold_mat.albedo_color = Color(1.0, 0.82, 0.15)
			gold_mat.metallic = 0.95
			gold_mat.roughness = 0.1
			
			var ruby_mat := StandardMaterial3D.new()
			ruby_mat.albedo_color = Color(1.0, 0.1, 0.3)
			ruby_mat.emission_enabled = true
			ruby_mat.emission = Color(1.0, 0.1, 0.3)
			ruby_mat.emission_energy_multiplier = 1.5
			
			var base_ring := MeshInstance3D.new()
			var c_mesh := CylinderMesh.new()
			c_mesh.top_radius = 0.22
			c_mesh.bottom_radius = 0.20
			c_mesh.height = 0.06
			base_ring.mesh = c_mesh
			base_ring.material_override = gold_mat
			base_ring.position.y = 0.02
			_stuff_pivot.add_child(base_ring)
			
			for i in 5:
				var angle := i * TAU / 5.0
				var point := MeshInstance3D.new()
				var p_mesh := CylinderMesh.new()
				p_mesh.top_radius = 0.01
				p_mesh.bottom_radius = 0.04
				p_mesh.height = 0.12
				point.mesh = p_mesh
				point.material_override = gold_mat
				point.position = Vector3(cos(angle) * 0.20, 0.09, sin(angle) * 0.20)
				_stuff_pivot.add_child(point)
			
			var gem := MeshInstance3D.new()
			var g_mesh := SphereMesh.new()
			g_mesh.radius = 0.035
			g_mesh.height = 0.07
			gem.mesh = g_mesh
			gem.material_override = ruby_mat
			gem.position = Vector3(0, 0.03, 0.22)
			_stuff_pivot.add_child(gem)
		
		"beanie":
			var beanie_mat := StandardMaterial3D.new()
			beanie_mat.albedo_color = Color(0.9, 0.25, 0.2)
			beanie_mat.roughness = 0.8
			
			var cap := MeshInstance3D.new()
			var cap_mesh := SphereMesh.new()
			cap_mesh.radius = 0.28
			cap_mesh.height = 0.28
			cap.mesh = cap_mesh
			cap.material_override = beanie_mat
			cap.scale = Vector3(1.15, 0.8, 1.15)
			cap.position = Vector3(0, -0.05, -0.04)
			cap.rotation.x = deg_to_rad(-12)
			_stuff_pivot.add_child(cap)
			
			var pom := MeshInstance3D.new()
			var pom_mesh := SphereMesh.new()
			pom_mesh.radius = 0.06
			pom_mesh.height = 0.12
			pom.mesh = pom_mesh
			var white_mat := StandardMaterial3D.new()
			white_mat.albedo_color = Color(0.95, 0.95, 0.95)
			pom.material_override = white_mat
			pom.position = Vector3(0, 0.12, -0.1)
			_stuff_pivot.add_child(pom)
		
		"top_hat":
			var hat_mat := StandardMaterial3D.new()
			hat_mat.albedo_color = Color(0.08, 0.08, 0.1)
			hat_mat.roughness = 0.3
			
			var band_mat := StandardMaterial3D.new()
			band_mat.albedo_color = Color(0.9, 0.1, 0.2)
			band_mat.roughness = 0.4
			
			var brim := MeshInstance3D.new()
			var b_mesh := CylinderMesh.new()
			b_mesh.top_radius = 0.32
			b_mesh.bottom_radius = 0.32
			b_mesh.height = 0.02
			brim.mesh = b_mesh
			brim.material_override = hat_mat
			brim.position.y = 0.01
			_stuff_pivot.add_child(brim)
			
			var cylinder := MeshInstance3D.new()
			var c_mesh := CylinderMesh.new()
			c_mesh.top_radius = 0.21
			c_mesh.bottom_radius = 0.21
			c_mesh.height = 0.26
			cylinder.mesh = c_mesh
			cylinder.material_override = hat_mat
			cylinder.position.y = 0.14
			_stuff_pivot.add_child(cylinder)
			
			var ribbon := MeshInstance3D.new()
			var r_mesh := CylinderMesh.new()
			r_mesh.top_radius = 0.215
			r_mesh.bottom_radius = 0.215
			r_mesh.height = 0.05
			ribbon.mesh = r_mesh
			ribbon.material_override = band_mat
			ribbon.position.y = 0.05
			_stuff_pivot.add_child(ribbon)
		
		"horns":
			var horn_mat := StandardMaterial3D.new()
			horn_mat.albedo_color = Color(1.0, 0.15, 0.35)
			horn_mat.emission_enabled = true
			horn_mat.emission = Color(1.0, 0.15, 0.35)
			horn_mat.emission_energy_multiplier = 2.0
			
			for side in [-1.0, 1.0]:
				var horn := MeshInstance3D.new()
				var h_mesh := CylinderMesh.new()
				h_mesh.top_radius = 0.01
				h_mesh.bottom_radius = 0.05
				h_mesh.height = 0.22
				horn.mesh = h_mesh
				horn.material_override = horn_mat
				horn.position = Vector3(side * 0.18, 0.08, 0.0)
				horn.rotation.z = deg_to_rad(side * -25)
				horn.rotation.x = deg_to_rad(-15)
				_stuff_pivot.add_child(horn)
		
		"antenna":
			var stalk_mat := StandardMaterial3D.new()
			stalk_mat.albedo_color = Color(0.7, 0.72, 0.75)
			stalk_mat.metallic = 0.9
			stalk_mat.roughness = 0.1
			
			var bulb_mat := StandardMaterial3D.new()
			bulb_mat.albedo_color = Color(0.1, 0.95, 0.4)
			bulb_mat.emission_enabled = true
			bulb_mat.emission = Color(0.1, 0.95, 0.4)
			bulb_mat.emission_energy_multiplier = 3.0
			
			var stalk := MeshInstance3D.new()
			var s_mesh := CylinderMesh.new()
			s_mesh.top_radius = 0.015
			s_mesh.bottom_radius = 0.02
			s_mesh.height = 0.25
			stalk.mesh = s_mesh
			stalk.material_override = stalk_mat
			stalk.position.y = 0.12
			_stuff_pivot.add_child(stalk)
			
			var bulb := MeshInstance3D.new()
			var b_mesh := SphereMesh.new()
			b_mesh.radius = 0.05
			b_mesh.height = 0.1
			bulb.mesh = b_mesh
			bulb.material_override = bulb_mat
			bulb.position.y = 0.26
			_stuff_pivot.add_child(bulb)
