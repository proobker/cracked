# Enemy actors

enemy.gd is the shared CharacterBody3D with died(enemy), telegraph/activation,
damage/weak-point state and steering helpers. Subclasses configure stats/models
and implement _act. It exposes kind, points, target and last_hit_by.

- rusher.gd: close-pressure behavior.
- shooter.gd: ranged behavior.
- heavy.gd: durable pressure and weak-point combat.
- boss.gd: boss behavior.
- projectile.gd: enemy projectiles.
- shield_robot.gd: frontal mitigation, rear weak point and EMP shield interruption.
- support_robot.gd: visible repair beam to an eligible injured ally.
- enemy_model.gd: robot presentation; its overlay is shaders/enemy_neon.gdshader
  (type tint, rim light in the level theme's trim, tier scan bands).

## Tiers

Levels.enemy_tier(n) is 0 on levels 1–19 and +1 every 20 levels (4 from 80 and
in the finale; endless climbs one per 6 waves). Each tier adds 15% health, 8%
damage, 3% speed; tier 2+ adds counter-spinning trim rings. Bosses also fire
2 more bolts, 0.3 s sooner and faster per tier, and from tier 1 enrage below
half health (faster walk, 35% quicker volleys, brighter glow).

Game owns rewards and saves; actors report deaths. Preserve far-wall spawns,
telegraphs, room bounds and active caps. Steering is not general cover-seeking
navigation. A death produces one reward event. Practice dummies grant none.

## Expansion contracts

Shield/support entries replace existing wave bodies from levels 15/25, preserving
composition budgets. Damage retains grenade/burn/chain sources. Keep shield exposure, repair visibility
and control resistance legible. Support never repairs itself, other supports
or bosses. See [design](../../plans.md#16-arsenal--skills--expansion).

## Checks

Gate placement, activation, exactly-once death, wall-blocked attacks, delayed
sources, boss control caps, EMP shields, interrupted repair and starter-gun
viability without upgrades.
