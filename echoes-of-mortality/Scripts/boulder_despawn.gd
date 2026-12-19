extends Area2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:

	if body is RigidBody2D:
		if body.has_method("set_launch_state"):
			body.queue_free()
