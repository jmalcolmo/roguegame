class_name Player
extends CharacterBody2D

signal health_changed(current: float, max_hp: float)
signal xp_changed(xp: int, xp_required: int)
signal leveled_up(new_level: int)
signal died

@export var stats: PlayerStats

var hp: float
var level: int = 1
var xp: int = 0

## Augment id -> stack count. Written by AugmentPool.apply; read live by the
## weapon (burst/heavy/split), projectiles, and the shield logic below.
var augments: Dictionary = {}

var _dead := false

# Reactive Shield augment state.
var _shield_timer := 0.0 # >0 while the shield is up
var _shield_cooldown := 0.0 # >0 while the shield is recharging
var _shield_visual: Line2D

@onready var weapon: Weapon = $Weapon
@onready var pickup_area: Area2D = $PickupArea
@onready var _pickup_shape: CollisionShape2D = $PickupArea/CollisionShape2D
@onready var _visual: Polygon2D = $Visual
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	if stats == null:
		stats = PlayerStats.new()
	hp = stats.max_hp
	weapon.stats = stats
	weapon.augments = augments
	if _camera.has_method("track_stats"):
		_camera.track_stats(stats)
	_visual.color = Meta.character_color()
	_build_shield_visual()
	pickup_area.area_entered.connect(_on_pickup_area_entered)
	update_pickup_radius()
	health_changed.emit(hp, stats.max_hp)
	xp_changed.emit(xp, xp_required())


func augment_stacks(id: String) -> int:
	return int(augments.get(id, 0))


## Resizes the pickup-radius area to match `stats.pickup_radius`. Call after
## an upgrade changes the radius so the new value takes effect immediately.
func update_pickup_radius() -> void:
	var circle := _pickup_shape.shape as CircleShape2D
	if circle != null:
		circle.radius = stats.pickup_radius


## Called by Main after meta-shop bonuses are applied to `stats` at run start:
## re-syncs everything derived from stats (full heal included).
func refresh_after_meta() -> void:
	hp = stats.max_hp
	update_pickup_radius()
	health_changed.emit(hp, stats.max_hp)


## Used by Glass Cannon when max HP drops below current HP.
func clamp_hp_to_max() -> void:
	hp = minf(hp, stats.max_hp)
	health_changed.emit(hp, stats.max_hp)


func _on_pickup_area_entered(area: Area2D) -> void:
	if area is XpPickup:
		area.attract_to(self)


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * stats.move_speed
	move_and_slide()

	if stats.hp_regen > 0.0 and hp < stats.max_hp and not _dead:
		hp = minf(hp + stats.hp_regen * delta, stats.max_hp)
		health_changed.emit(hp, stats.max_hp)

	_shield_timer = maxf(_shield_timer - delta, 0.0)
	_shield_cooldown = maxf(_shield_cooldown - delta, 0.0)
	if _shield_visual != null:
		_shield_visual.visible = _shield_timer > 0.0


func take_damage(amount: float) -> void:
	if _dead:
		return
	if _shield_timer > 0.0:
		return # shield is up: fully blocked
	var shield_stacks := augment_stacks("reactive_shield")
	if shield_stacks > 0 and _shield_cooldown <= 0.0:
		# Reactive Shield triggers on this hit, blocking it and the next 2s.
		_shield_timer = AugmentPool.SHIELD_DURATION
		_shield_cooldown = AugmentPool.shield_cooldown(shield_stacks) + AugmentPool.SHIELD_DURATION
		return
	var final_damage := maxf(amount - stats.armor, 1.0)
	hp -= final_damage
	health_changed.emit(hp, stats.max_hp)
	if hp <= 0.0:
		_dead = true
		died.emit()


func heal(amount: float) -> void:
	hp = minf(hp + amount, stats.max_hp)
	health_changed.emit(hp, stats.max_hp)


func gain_xp(amount: int) -> void:
	xp += int(ceil(amount * stats.xp_gain))
	while xp >= xp_required():
		xp -= xp_required()
		level += 1
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_required())


## XP needed to clear the current level. Progressive (quadratic) so leveling
## slows as you climb instead of the base engine's flat linear curve — a run
## should reach the tens of levels, not 140+. Tune the three constants below.
const XP_BASE := 8
const XP_PER_LEVEL := 6
const XP_PER_LEVEL_SQUARED := 2


func xp_required() -> int:
	return XP_BASE + level * XP_PER_LEVEL + level * level * XP_PER_LEVEL_SQUARED


## Simple pixel-style shield ring, built in code so the scene stays lean.
func _build_shield_visual() -> void:
	_shield_visual = Line2D.new()
	_shield_visual.width = 3.0
	_shield_visual.closed = true
	_shield_visual.default_color = Color(0.45, 0.85, 1.0, 0.8)
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2.from_angle(TAU * i / 20.0) * 22.0)
	_shield_visual.points = points
	_shield_visual.visible = false
	add_child(_shield_visual)
