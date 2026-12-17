class_name Ordnance
extends Node3D
## Swept world projectile. A single integration routine also draws the preview.
var kind: StringName = &"frag"
var motion := Vector3.ZERO
var fuse := 1.8
var player: Player
var effects := {}
var _field := false
var _tick := 0.0
var _model: Node3D
var _band: MeshInstance3D
var _fire: MeshInstance3D

const COLORS := {&"emp": Color(0.2, 0.8, 1.0), &"incendiary": Color(1.0, 0.32, 0.05)}

static func color_of(k: StringName) -> Color:
	return COLORS.get(k, Color(1.0, 0.45, 0.1))

func _ready() -> void:
	add_to_group("ordnance")
	# Low-poly, untextured and shadowless, with meshes and materials shared by
	# every grenade: a throw adds a few draw calls and allocates nothing.
	_model = Node3D.new()
	add_child(_model)
	var glow := Blockout.shared([&"nade_glow", kind], func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color_of(kind)
		return m)
	if kind == &"plasma":
		fuse = 3.0
		_part(_mesh_of(&"nade_orb", func() -> Mesh: return _sphere(0.13, 0.26)), glow)
		return
	var body := Blockout.shared([&"nade_body"], func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.32, 0.38)
		m.metallic = 0.4
		m.roughness = 0.45
		return m)
	if kind == &"incendiary":
		# A canister rather than an egg, so the three read apart in flight.
		_part(_mesh_of(&"nade_can", func() -> Mesh: return _cylinder(0.075, 0.075, 0.2, 8)), body)
	else:
		_part(_mesh_of(&"nade_egg", func() -> Mesh: return _sphere(0.095, 0.24)), body)
	_band = _part(_mesh_of(&"nade_band", func() -> Mesh: return _cylinder(0.1, 0.1, 0.045, 8)), glow)
	_part(_mesh_of(&"nade_cap", func() -> Mesh: return _cylinder(0.035, 0.045, 0.05, 6)), body).position.y = 0.13
	var lever := _part(_mesh_of(&"nade_lever", func() -> Mesh:
		var b := BoxMesh.new()
		b.size = Vector3(0.02, 0.13, 0.035)
		return b), body)
	lever.position = Vector3(0.07, 0.06, 0)
	lever.rotation.z = -0.25
	# Tumble from the throw: random axis so no two look identical.
	_model.rotation = Vector3(randf(), randf(), randf()) * TAU

func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = material
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(inst)
	return inst

static func _mesh_of(key: StringName, make: Callable) -> Mesh:
	return Blockout.shared([key], make)

static func _sphere(radius: float, height: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 10
	m.rings = 5
	return m

static func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	return m

func _burn_radius() -> float:
	return 3.0 * (1.0 + 0.08 * float(effects.get("blast_radius", 0)))

static func step(world: Node3D, at: Vector3, velocity: Vector3, delta: float, plasma := false) -> Dictionary:
	var next_velocity := velocity + (Vector3.ZERO if plasma else Vector3.DOWN * 14.0 * delta)
	var end := at + next_velocity * delta
	var query := PhysicsRayQueryParameters3D.create(at, end, 1 | (4 if plasma else 0))
	var collision := world.get_world_3d().direct_space_state.intersect_ray(query)
	if not collision.is_empty():
		end = collision.position + collision.normal * 0.04
		next_velocity = next_velocity.bounce(collision.normal) * 0.55
	return {"position": end, "velocity": next_velocity, "hit": not collision.is_empty()}

func _physics_process(delta: float) -> void:
	fuse -= delta
	if _field:
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.25
			_burn()
		# Flicker, then fade over the last half second.
		_fire.transparency = clampf(0.45 + 0.12 * sin(fuse * 17.0) + maxf(0.0, 0.5 - fuse), 0.0, 1.0)
		if fuse <= 0.0:
			queue_free()
		return
	var state := step(self, global_position, motion, delta, kind == &"plasma")
	global_position = state.position
	motion = state.velocity
	if kind != &"plasma":
		_model.rotate(Vector3(1, 0.3, 0.2).normalized(), delta * minf(motion.length(), 14.0) * 1.2)
		# The band blinks faster as the fuse runs down.
		_band.visible = fuse > 1.0 or fmod(fuse, 0.08 + fuse * 0.15) > 0.04
	if fuse <= 0.0 or (kind == &"plasma" and state.hit):
		if kind == &"incendiary":
			_field = true
			fuse = 4.0 * (1.0 + 0.2 * float(effects.get("burn_duration", 0)))
			_light_fire()
			var fields := get_tree().get_nodes_in_group("burn_field")
			if fields.size() >= 8:
				fields[0].queue_free()
			add_to_group("burn_field")
		else:
			Combat.explode(get_parent(), global_position, kind, player, effects, 4.0 if kind == &"plasma" else 5.0, 95.0 if kind == &"plasma" else 110.0)
			queue_free()

func _light_fire() -> void:
	_model.visible = false
	var radius := _burn_radius()
	var color := color_of(&"incendiary")
	# The burning patch: a flat additive disc the size of the burn radius.
	_fire = MeshInstance3D.new()
	_fire.mesh = _mesh_of(&"fire_disc", func() -> Mesh: return _cylinder(1.0, 1.0, 0.02, 20))
	# Alpha, not additive: added to a blue floor, orange turns pink.
	_fire.material_override = Blockout.shared([&"fire_mat"], func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(color, 0.5)
		return m)
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire.scale = Vector3(radius, 1.0, radius)
	add_child(_fire)
	_fire.global_rotation = Vector3.ZERO
	_fire.position.y = 0.03
	ShotFx.blast(get_parent(), global_position, color, radius * 0.5)
	var flames := CPUParticles3D.new()
	flames.amount = 18
	flames.lifetime = 0.8
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	flames.emission_ring_axis = Vector3.UP
	flames.emission_ring_radius = radius * 0.85
	flames.emission_ring_inner_radius = 0.0
	flames.emission_ring_height = 0.0
	flames.direction = Vector3.UP
	flames.spread = 15.0
	flames.gravity = Vector3(0, 2.5, 0)
	flames.initial_velocity_min = 0.6
	flames.initial_velocity_max = 1.6
	flames.scale_amount_min = 0.8
	flames.scale_amount_max = 2.0
	flames.color = Color.WHITE
	flames.mesh = ShotFx.box(0.09)
	flames.material_override = ShotFx.glow(color.lerp(Color.YELLOW, 0.35))
	add_child(flames)
	flames.global_rotation = Vector3.ZERO

func _burn() -> void:
	var radius := _burn_radius()
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		var center := enemy.global_position + Vector3.UP
		if center.distance_to(global_position) <= radius and Combat.visible(self, global_position + Vector3.UP * 0.1, center):
			enemy.affected_left = 1.0
			enemy.slow_left = 0.4
			enemy.slow_factor = 1.0 - 0.08 * float(effects.get("burn_slow", 0))
			# Per-target interval shared across all fields prevents overlap stacking.
			if enemy.burn_lock <= 0.0:
				enemy.burn_lock = 0.24
				Combat.hit(enemy, 9.0, -1, &"incendiary", global_position, player, effects)
	if is_instance_valid(player) and player.global_position.distance_to(global_position) < radius and player.burn_lock <= 0.0 and Combat.visible(self, global_position + Vector3.UP * 0.1, player.global_position + Vector3.UP):
		player.burn_lock = 0.24
		player.take_damage(4.0, "your incendiary")
