class_name PlayerStats
extends Resource

## Mutable run-time stats for the player. Upgrades modify these directly;
## systems (player, weapon, camera) read them live so changes apply immediately.
## Movement speed intentionally starts slow: this game's identity is scaling it
## hard through in-run upgrades and the meta shop.

@export var move_speed: float = 120.0
@export var max_hp: float = 100.0
@export var hp_regen: float = 0.0 # HP per second
@export var armor: float = 0.0 # flat damage reduction per hit (min 1 damage taken)
@export var attack_damage: float = 10.0
@export var attack_speed: float = 1.25 # shots per second
@export var pickup_radius: float = 80.0 # radius (px) within which XP is drawn to the player
@export var xp_gain: float = 1.0 # multiplier applied to all XP collected
@export var luck: float = 0.0 # shifts level-up upgrade tier odds upward (see UpgradePool)


func attack_interval() -> float:
	return 1.0 / attack_speed
