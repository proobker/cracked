class_name ShotFx
## The world side of a shot: tracers and impacts. Each is a short-lived node
## that fades and frees itself. Meshes and materials are shared (Blockout.shared)
## and a fade is the instance's transparency, so a shot allocates no resources.


## A thin bright line from the muzzle to where the shot ended.
static func tracer(parent: Node3D, from: Vector3, to: Vector3, color: Color, width: float, life: float) -> void:
	var length := from.distance_to(to)
	if length < 0.3:
		return
	var inst := MeshInstance3D.new()
	inst.mesh = box(1.0)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.material_override = glow(color.lerp(Color.WHITE, 0.4))
	parent.add_child(inst)
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
	inst.look_at_from_position((from + to) / 2.0, to, up)
	inst.scale = Vector3(width, width, length)
	var tween := inst.create_tween()
	tween.tween_property(inst, "transparency", 1.0, life)
	tween.tween_callback(inst.queue_free)


## Sparks where a shot lands. On the world they are the gun's colour and
## leave a glowing mark that fades; on an enemy they are the enemy's
## colour, and a kill throws a bigger burst.
static func impact(parent: Node3D, at: Vector3, normal: Vector3, color: Color, big := false, mark := false) -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 22 if big else 8
	sparks.lifetime = 0.45 if big else 0.28
	sparks.direction = Vector3.FORWARD
	sparks.spread = 55.0
	sparks.initial_velocity_min = 3.0 if big else 2.0
	sparks.initial_velocity_max = 8.0 if big else 5.0
	sparks.gravity = Vector3(0.0, -12.0, 0.0)
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.4
	sparks.mesh = box(0.06 if big else 0.04)
	sparks.material_override = glow(color.lerp(Color.WHITE, 0.3))
	parent.add_child(sparks)
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT
	sparks.look_at_from_position(at + n * 0.05, at + n, up)
	sparks.emitting = true
	sparks.create_tween().tween_callback(sparks.queue_free).set_delay(sparks.lifetime + 0.3)
	if not mark:
		return
	var dot := MeshInstance3D.new()
	dot.mesh = Blockout.shared([&"fx_mark"], func() -> QuadMesh:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.14, 0.14)
		return quad)
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dot.material_override = glow(color)
	parent.add_child(dot)
	# A quad faces +z; turn it to face out of the surface.
	dot.look_at_from_position(at + n * 0.02, at + n * 0.02 - n, up)
	var tween := dot.create_tween()
	tween.tween_property(dot, "transparency", 1.0, 1.6).set_delay(0.3)
	tween.tween_callback(dot.queue_free)


## An explosion: a white-hot ball that swells and fades, a shockwave ring
## racing out to the blast radius, and sparks. No lights, no textures, and
## shared meshes: what moves is each instance's scale and transparency.
static func blast(parent: Node3D, at: Vector3, color: Color, radius: float) -> void:
	var flash := _fx_mesh(parent, at, Blockout.shared([&"fx_ball"], func() -> SphereMesh:
		var ball := SphereMesh.new()
		ball.radial_segments = 12
		ball.rings = 6
		return ball), glow(Color(color.lerp(Color.WHITE, 0.3), 0.8)))
	flash.scale = Vector3.ONE * 0.3
	# Swell, then collapse: shrinking (not just fading) works on every renderer.
	var t := flash.create_tween()
	t.tween_property(flash, "scale", Vector3.ONE * radius * 0.45, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(flash, "transparency", 0.5, 0.1)
	t.tween_property(flash, "scale", Vector3.ONE * 0.05, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(flash, "transparency", 1.0, 0.2)
	t.tween_callback(flash.queue_free)
	# Torus outer radius 1, so its scale is the ring's radius in metres.
	var ring := _fx_mesh(parent, at, Blockout.shared([&"fx_ring"], func() -> TorusMesh:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.88
		torus.outer_radius = 1.0
		torus.rings = 28
		torus.ring_segments = 3
		return torus), glow(Color(color, 0.85)))
	ring.scale = Vector3(0.3, 0.3, 0.3)
	var r := ring.create_tween().set_parallel()
	r.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	r.tween_property(ring, "transparency", 1.0, 0.38).set_ease(Tween.EASE_IN)
	r.chain().tween_callback(ring.queue_free)
	impact(parent, at, Vector3.UP, color, true)


static func _fx_mesh(parent: Node3D, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = material
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	inst.global_position = at
	return inst


static func glow(color: Color) -> StandardMaterial3D:
	return Blockout.shared([&"fx_glow", color], func() -> StandardMaterial3D:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = color
		return mat)


static func box(size: float) -> BoxMesh:
	return Blockout.shared([&"fx_box", size], func() -> BoxMesh:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * size
		return mesh)
