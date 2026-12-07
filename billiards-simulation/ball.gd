extends RigidBody3D

var start_position : Vector3
var pocketed := false

func _ready():
	start_position = global_position


func reset_ball():

	pocketed = false

	global_position = start_position

	rotation = Vector3.ZERO

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	sleeping = true
