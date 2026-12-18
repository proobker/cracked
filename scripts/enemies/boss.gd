class_name Boss
extends Heavy
## The boss of every tenth level, built to §7's floor: a single large enemy
## that advances slowly, soaks damage like a heavy, and adds exactly one new
## thing — a ranged volley. No new AI, no new navigation.
##
## Deeper bosses (tier, from the level) fire wider, faster, more often, and
## from tier 1 enrage below half health: quicker volleys and a faster walk.

const VOLLEY_INTERVAL := 3.2
const VOLLEY_BOLTS := 5
const VOLLEY_SPREAD_DEG := 9.0
const BOLT_DAMAGE := 14.0
const BOLT_SPEED := 15.0

## Set by the level before spawning: level 20's boss is 1.0 (§7's floor).
var health_scale := 1.0
var _volley_left := 2.5
var _volley_interval := VOLLEY_INTERVAL
var _volley_bolts := VOLLEY_BOLTS
var _bolt_speed := BOLT_SPEED
var _enraged := false


func _configure() -> void:
	super()
	kind = &"boss"
	display_name = "the boss"
	color = Color(1.0, 0.1, 0.2)
	max_health = 2600.0 * health_scale
	speed = 2.2
	turn_rate = 0.9
	points = 5000
	model_scale = 1.35
	radius = 1.6
	height = 3.4
	telegraph_scale = 2.5
	melee_range = 3.4
	melee_damage = 45.0
	# A heavy sidestep now and then, so it is not a stationary target.
	juke_speed = 5.0
	juke_time = 0.5
	juke_cooldown = Vector2(4.0, 7.0)
	juke_aimed_rate = 0.3
	juke_idle_rate = 0.15
	_volley_interval = VOLLEY_INTERVAL - 0.3 * tier
	_volley_bolts = VOLLEY_BOLTS + 2 * tier
	_bolt_speed = BOLT_SPEED + 2.0 * tier
	juke_cooldown /= 1.0 + 0.2 * tier


func _act(delta: float, to: Vector3) -> Vector3:
	if not _enraged and tier >= 1 and health < max_health * 0.5:
		_enraged = true
		speed *= 1.3
		_volley_interval *= 0.65
		_volley_left = minf(_volley_left, 0.6)
		rest_glow = 2.6
		Audio.play_at(&"spawn_boss", global_position)
	_volley_left -= delta
	if _volley_left <= 0.0:
		_volley_left = _volley_interval
		var from := global_position + Vector3(0.0, height * 0.8, 0.0)
		var aim := target.global_position + Vector3(0.0, 1.2, 0.0)
		if _has_line_of_sight(from, aim) and not target.dead:
			var forward := (aim - from).normalized()
			# Extra bolts widen the fan rather than packing it tighter.
			var spread := VOLLEY_SPREAD_DEG * float(_volley_bolts) / float(VOLLEY_BOLTS)
			for i in _volley_bolts:
				var t := float(i) / float(_volley_bolts - 1) - 0.5
				var dir := forward.rotated(Vector3.UP, deg_to_rad(spread * 2.0 * t))
				_fire_projectile(from, from + dir, BOLT_DAMAGE, _bolt_speed)
			if _model:
				_model.action(&"AttackAuto")
	return super(delta, to)
