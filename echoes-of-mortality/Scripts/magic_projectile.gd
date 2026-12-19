extends Area2D

@export var speed: float = 300.0
@export var damage: int = 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direction: Vector2 = Vector2.RIGHT


func _ready() -> void:

	body_entered.connect(_on_body_entered)

	sprite.play()


func _physics_process(delta: float) -> void:

	global_position += direction.rotated(
		global_rotation
	) * speed * delta


func _on_body_entered(body: Node2D) -> void:

	if body.is_in_group("player"):

		if body.has_method("take_damage"):
			body.take_damage(damage)

		queue_free()
