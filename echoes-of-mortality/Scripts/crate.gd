extends RigidBody2D

var launch_state: String = "neutral"
var launch_source: Node = null


func set_launch_state(
	new_state: String,
	source: Node = null
) -> void:

	launch_state = new_state
	launch_source = source


func reset_launch_state() -> void:

	launch_state = "neutral"
	launch_source = null
