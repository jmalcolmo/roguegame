class_name Weapon
extends Node2D

## Base auto-firing weapon: fires a projectile at an interval driven by the
## owner's PlayerStats. Two aim modes, toggled with the "toggle_fire_mode"
## action (space bar): CURSOR aims at the mouse; NEAREST auto-aims at the
## closest enemy (falling back to the cursor when no enemies exist). Augment
## stacks (set on the shared `augments` dictionary by AugmentPool) modify the
## shot: Burst Fire fires several shots per trigger, Heavy Rounds trades
## projectile speed for damage, and Split Shot arms projectiles to split on
## impact.

enum AimMode { CURSOR, NEAREST }

signal aim_mode_changed(mode: AimMode)

@export var projectile_scene: PackedScene

var stats: PlayerStats
## Shared reference to the player's augment dictionary (id -> stacks).
var augments: Dictionary = {}
var aim_mode: AimMode = AimMode.CURSOR

var _cooldown := 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fire_mode"):
		aim_mode = AimMode.NEAREST if aim_mode == AimMode.CURSOR else AimMode.CURSOR
		aim_mode_changed.emit(aim_mode)


func _process(delta: float) -> void:
	if stats == null:
		return
	_cooldown -= delta
	if _cooldown <= 0.0:
		_fire()
		var burst_stacks := _stacks("burst_fire")
		_cooldown = stats.attack_interval() * pow(AugmentPool.BURST_INTERVAL_MULT, burst_stacks)


func aim_mode_name() -> String:
	return "NEAREST" if aim_mode == AimMode.NEAREST else "CURSOR"


func _stacks(id: String) -> int:
	return int(augments.get(id, 0))


func _fire() -> void:
	var shots := 1 + AugmentPool.BURST_EXTRA_SHOTS_PER_STACK * _stacks("burst_fire")
	_fire_burst(shots)


func _fire_burst(shots: int) -> void:
	for i in shots:
		_spawn_projectile()
		if i < shots - 1:
			# process_always=false so bursts freeze while the tree is paused.
			await get_tree().create_timer(AugmentPool.BURST_SHOT_GAP, false).timeout
			if not is_inside_tree():
				return


func _aim_direction() -> Vector2:
	if aim_mode == AimMode.NEAREST:
		var target := _nearest_enemy()
		if target != null:
			var to_target := global_position.direction_to(target.global_position)
			if to_target != Vector2.ZERO:
				return to_target
	# CURSOR mode, or NEAREST with no valid enemy: aim at the mouse.
	var direction := global_position.direction_to(get_global_mouse_position())
	return direction if direction != Vector2.ZERO else Vector2.RIGHT


func _nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var best_dist := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var dist: float = global_position.distance_squared_to(enemy.global_position)
		if dist < best_dist:
			best_dist = dist
			nearest = enemy
	return nearest


func _spawn_projectile() -> void:
	var direction := _aim_direction()

	var projectile: Projectile = projectile_scene.instantiate()
	var container := get_tree().get_first_node_in_group("projectile_container")
	if container == null:
		container = get_tree().current_scene
	container.add_child(projectile)
	projectile.global_position = global_position
	projectile.direction = direction

	var heavy_stacks := _stacks("heavy_rounds")
	projectile.damage = stats.attack_damage * pow(AugmentPool.HEAVY_DAMAGE_MULT, heavy_stacks)
	projectile.speed *= pow(AugmentPool.HEAVY_SPEED_MULT, heavy_stacks)
	projectile.split_depth = _stacks("split_shot")
	projectile.split_scene = projectile_scene
