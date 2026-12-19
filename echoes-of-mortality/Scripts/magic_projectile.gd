extends Area2D

# ==========================================
# PROJECTILE SETTINGS
# ==========================================

@export var speed: float = 300.0
@export var damage: int = 1
@export var lifetime: float = 10.0


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var direction: Vector2 = Vector2.RIGHT
var has_hit: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	add_to_group("magic_projectiles")

	body_entered.connect(_on_body_entered)

	sprite.play()

	# Automatic cleanup.
	get_tree().create_timer(lifetime).timeout.connect(
		queue_free
	)


# ==========================================
# MOVEMENT
# ==========================================

func _physics_process(delta: float) -> void:
	global_position += (
		direction.rotated(global_rotation)
		* speed
		* delta
	)


# ==========================================
# PLAYER DAMAGE
# ==========================================

func _on_body_entered(body: Node2D) -> void:
	if has_hit:
		return

	if not body.is_in_group("player"):
		return

	has_hit = true

	if body.has_method("take_damage"):
		body.take_damage(damage)

	queue_free()
