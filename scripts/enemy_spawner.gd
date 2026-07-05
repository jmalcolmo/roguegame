class_name EnemySpawner
extends Node

## Spawns enemies in a ring around the player. No bosses: pressure escalates
## purely through volume and per-enemy stat growth over time. The spawn ring
## also widens with the player's current move speed so enemies keep appearing
## off-screen as the camera zooms out.

signal enemy_spawned(enemy: Enemy)

@export var enemy_scene: PackedScene
@export var player: Node2D
@export var enemy_container: Node2D
@export var base_interval := 2.0
@export var min_interval := 0.2
## Interval is multiplied by this factor for every 30 seconds elapsed.
@export var interval_decay_per_30s := 0.85
## One extra enemy per spawn tick for every `seconds_per_extra_enemy`, capped.
@export var seconds_per_extra_enemy := 25.0
@export var max_spawn_count := 14
@export var spawn_distance := 600.0
## Spawns are clamped inside this half-extent so the widened ring never drops
## enemies outside the arena walls (arena is 4000x4000, walls at ±2000).
@export var arena_half_extent := 1900.0

# Per-minute enemy stat growth, COMPOUNDING: each stat is multiplied by its
# factor raised to elapsed-minutes. Compounding (vs the base's linear ramp)
# keeps enemies pacing the player's multiplicative power scaling instead of
# falling hopelessly behind. e.g. HP at min 6 = base * 1.55^6 ≈ 13.9x.
@export var hp_scale_per_min := 1.55
@export var damage_scale_per_min := 1.22
@export var speed_scale_per_min := 1.07
@export var xp_scale_per_min := 1.10

## Reference speed for spawn-ring scaling (the base's original move speed).
const RING_REFERENCE_SPEED := 220.0
const RING_SCALE_MAX := 2.5

var _elapsed := 0.0
var _spawn_timer := 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var count: int = mini(1 + int(_elapsed / seconds_per_extra_enemy), max_spawn_count)
		for i in count:
			_spawn_one()
		_spawn_timer = current_interval()


func current_interval() -> float:
	return maxf(min_interval, base_interval * pow(interval_decay_per_30s, _elapsed / 30.0))


func _spawn_one() -> void:
	if not is_instance_valid(player):
		return
	var enemy: Enemy = enemy_scene.instantiate()

	# Scale stats before add_child so Enemy._ready sees the boosted max_hp.
	var minutes := _elapsed / 60.0
	enemy.max_hp *= pow(hp_scale_per_min, minutes)
	enemy.contact_damage *= pow(damage_scale_per_min, minutes)
	enemy.move_speed *= pow(speed_scale_per_min, minutes)
	enemy.xp_value = int(ceil(enemy.xp_value * pow(xp_scale_per_min, minutes)))

	enemy_container.add_child(enemy)
	var pos := player.global_position + Vector2.from_angle(randf() * TAU) * _ring_distance()
	pos.x = clampf(pos.x, -arena_half_extent, arena_half_extent)
	pos.y = clampf(pos.y, -arena_half_extent, arena_half_extent)
	enemy.global_position = pos
	enemy.target = player
	enemy_spawned.emit(enemy)


## Spawn ring widens with player speed so spawns stay outside the zoomed-out view.
func _ring_distance() -> float:
	var stats = player.get("stats")
	if stats is PlayerStats:
		return spawn_distance * clampf(stats.move_speed / RING_REFERENCE_SPEED, 1.0, RING_SCALE_MAX)
	return spawn_distance
