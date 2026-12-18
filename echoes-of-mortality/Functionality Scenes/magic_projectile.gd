extends Area2D

@export var speed: float = 300.0

func _physics_process(delta: float) -> void:
	global_position += transform.x * speed * delta
