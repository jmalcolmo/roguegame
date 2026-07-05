class_name Projectile
extends Area2D

@export var speed := 500.0
@export var lifetime := 2.0

var direction := Vector2.RIGHT
var damage := 10.0

## Split Shot augment: remaining split chain depth. When > 0, this projectile
## spawns fragments on impact; fragments inherit depth - 1.
var split_depth := 0
## Scene used to spawn fragments (set by the weapon; avoids a self-preload cycle).
var split_scene: PackedScene


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
		if split_depth > 0 and split_scene != null:
			_split()
		queue_free()


func _split() -> void:
	# Runs inside the collision callback (physics flush), so configure each
	# fragment fully and defer only the add_child. The projectile container
	# sits at the origin, so setting local `position` matches world space.
	var parent := get_parent()
	if parent == null:
		return
	for angle in [-AugmentPool.SPLIT_ANGLE_RAD, AugmentPool.SPLIT_ANGLE_RAD]:
		var fragment: Projectile = split_scene.instantiate()
		fragment.position = global_position
		fragment.direction = direction.rotated(angle)
		fragment.speed = speed
		fragment.damage = damage * AugmentPool.SPLIT_DAMAGE_MULT
		fragment.split_depth = split_depth - 1
		fragment.split_scene = split_scene
		fragment.scale = Vector2(0.7, 0.7)
		parent.add_child.call_deferred(fragment)
