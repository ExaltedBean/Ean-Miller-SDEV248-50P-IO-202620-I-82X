extends RigidBody3D

@export var move_speed := 0.45
@export var rotation_speed := 0.75

@export var max_charge := 3.0
@export var max_force := 4.0

@export var aim_camera : Camera3D
@export var table_camera : Camera3D

var charging := false
var charge_time := 0.0
var shot_in_progress := false


func _ready():
	gravity_scale = 0.0
	freeze = true

	if aim_camera:
		aim_camera.current = true

	if table_camera:
		table_camera.current = false

	_disable_collisions()


func _physics_process(delta):

	# AIMING STATE
	if freeze and !shot_in_progress:

		var move = Vector3.ZERO

		if Input.is_action_pressed("move_forward"):
			move += global_basis.z

		if Input.is_action_pressed("move_backward"):
			move -= global_basis.z

		if Input.is_action_pressed("move_left"):
			move += global_basis.x

		if Input.is_action_pressed("move_right"):
			move -= global_basis.x

		move.y = 0

		if move.length() > 0:
			global_position += move.normalized() * move_speed * delta

		if Input.is_action_pressed("rotate_left"):
			rotate_y(rotation_speed * delta)

		if Input.is_action_pressed("rotate_right"):
			rotate_y(-rotation_speed * delta)


	# START CHARGE
	if Input.is_action_just_pressed("shoot") and !shot_in_progress:
		charging = true
		charge_time = 0.0


	# BUILD CHARGE
	if charging:
		charge_time += delta
		charge_time = min(charge_time, max_charge)


	# FIRE
	if Input.is_action_just_released("shoot") and charging:

		charging = false
		shot_in_progress = true

		var strength = charge_time / max_charge

		freeze = false

		_enable_collisions()

		linear_velocity = global_basis.z * (strength * max_force)

		_shot_sequence()


func _shot_sequence():

	await get_tree().create_timer(0.25).timeout

	# Stop cue after striking
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	freeze = true

	_disable_collisions()

	visible = false

	if aim_camera:
		aim_camera.current = false

	if table_camera:
		table_camera.current = true

	GameMaster.waiting_for_balls = true


func end_shot():

	visible = true

	if aim_camera:
		aim_camera.current = true

	if table_camera:
		table_camera.current = false

	freeze = true

	shot_in_progress = false


func _enable_collisions():

	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = false


func _disable_collisions():

	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = true
