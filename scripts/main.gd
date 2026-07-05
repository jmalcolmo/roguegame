extends Node2D

## Run orchestrator: wires the player, spawner, HUD, and upgrade menu together
## via signals. Owns pause state for level-up choices and game over, applies
## meta-shop bonuses at run start, routes augment levels to the augment pool,
## and pays out gold when the run ends.

const XP_PICKUP_SCENE := preload("res://scenes/xp_pickup.tscn")
const LOAD_SCREEN_PATH := "res://scenes/load_screen.tscn"
const SHOP_PATH := "res://scenes/shop.tscn"

# Gold payout tuning (first pass, retune freely).
const GOLD_PER_KILL := 1
const GOLD_PER_LEVEL := 5

## Augments are offered at this level, then every AUGMENT_LEVEL_STRIDE after
## (2, 12, 22, 32...), replacing that level's normal upgrade menu.
const FIRST_AUGMENT_LEVEL := 2
const AUGMENT_LEVEL_STRIDE := 10

## Level-ups that still need an upgrade choice (handles multi-level XP gains).
var _pending_level_ups: Array[int] = []
var _choosing := false
var _kills := 0

@onready var player: Player = $Player
@onready var spawner: EnemySpawner = $EnemySpawner
@onready var pickups: Node2D = $Pickups
@onready var hud: CanvasLayer = $HUD
@onready var upgrade_menu: UpgradeMenu = $UpgradeMenu
@onready var game_over_layer: CanvasLayer = $GameOverLayer


func _ready() -> void:
	# Permanent meta-shop bonuses land on the fresh stats before the HUD reads them.
	MetaUpgrades.apply_to_stats(Meta.upgrade_tiers, player.stats)
	player.refresh_after_meta()
	hud.setup(player)
	player.leveled_up.connect(_on_player_leveled_up)
	player.died.connect(_on_player_died)
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	upgrade_menu.upgrade_chosen.connect(_on_upgrade_chosen)
	get_node("%RetryButton").pressed.connect(_on_retry_pressed)
	get_node("%ShopButton").pressed.connect(_on_shop_pressed)
	get_node("%MenuButton").pressed.connect(_on_menu_pressed)


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.died.connect(_on_enemy_died)


func _on_enemy_died(xp_value: int, death_position: Vector2) -> void:
	_kills += 1
	if hud.has_method("set_run_gold"):
		hud.set_run_gold(_pending_gold())
	# The death signal fires mid physics-flush (projectile -> enemy hit), so
	# adding the pickup Area2D now throws "Can't change this state while
	# flushing queries". Defer it to run after the physics step completes.
	_spawn_pickup.call_deferred(xp_value, death_position)


func _spawn_pickup(xp_value: int, death_position: Vector2) -> void:
	var pickup: XpPickup = XP_PICKUP_SCENE.instantiate()
	pickups.add_child(pickup)
	pickup.global_position = death_position
	pickup.xp_value = xp_value


func _pending_gold() -> int:
	return _kills * GOLD_PER_KILL + (player.level - 1) * GOLD_PER_LEVEL


func _on_player_leveled_up(new_level: int) -> void:
	_pending_level_ups.append(new_level)
	_show_next_upgrade_choice()


func _is_augment_level(level: int) -> bool:
	return level >= FIRST_AUGMENT_LEVEL and (level - FIRST_AUGMENT_LEVEL) % AUGMENT_LEVEL_STRIDE == 0


func _show_next_upgrade_choice() -> void:
	if _choosing or _pending_level_ups.is_empty():
		return
	_choosing = true
	get_tree().paused = true
	var level: int = _pending_level_ups.pop_front()
	var options: Array[Dictionary] = []
	if _is_augment_level(level):
		options = AugmentPool.roll(3, player)
	if options.is_empty(): # normal level, or every augment already maxed
		options = UpgradePool.roll(3, player.stats.luck)
	upgrade_menu.open(level, options)


func _on_upgrade_chosen(option: Dictionary) -> void:
	if option.get("kind", "upgrade") == "augment":
		AugmentPool.apply(option, player)
	else:
		UpgradePool.apply(option, player)
	_choosing = false
	if _pending_level_ups.is_empty():
		get_tree().paused = false
	else:
		_show_next_upgrade_choice()


func _on_player_died() -> void:
	get_tree().paused = true
	var earned := _pending_gold()
	Meta.add_gold(earned)
	get_node("%RunStatsLabel").text = "Survived %s  •  Level %d  •  %d kills" % [
		_format_time(), player.level, _kills]
	get_node("%GoldEarnedLabel").text = "+%d gold  (total: %d)" % [earned, Meta.gold]
	game_over_layer.visible = true


func _format_time() -> String:
	var total := int(hud._run_time) if "_run_time" in hud else 0
	return "%02d:%02d" % [total / 60, total % 60]


func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_shop_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SHOP_PATH)


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(LOAD_SCREEN_PATH)
