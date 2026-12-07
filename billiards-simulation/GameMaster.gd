extends Node

const STOP_THRESHOLD := 0.05

var cue
var aim_camera
var table_camera

var waiting_for_balls := false


func _ready():

	await get_tree().process_frame

	cue = get_tree().get_first_node_in_group("cue")
	aim_camera = get_tree().get_first_node_in_group("aim_camera")
	table_camera = get_tree().get_first_node_in_group("table_camera")


func _physics_process(_delta):

	# Wait for all balls to stop after a shot
	if waiting_for_balls:

		if all_balls_stopped():

			end_turn()

			waiting_for_balls = false


	# Regular balls out-of-bounds protection
	for ball in get_tree().get_nodes_in_group("balls"):

		if ball.pocketed:
			continue

		if ball.global_position.y < -1.0:

			print(ball.name + " fell off the table!")

			ball.reset_ball()


	# Cue ball out-of-bounds protection
	for ball in get_tree().get_nodes_in_group("cue_ball"):

		if ball.pocketed:
			continue

		if ball.global_position.y < -1.0:

			print("Cue ball fell off the table!")

			ball.reset_ball()


func ball_pocketed(ball):

	if ball == null:
		return

	if not ball.has_method("reset_ball"):
		return


	# Important:
	# Cue ball is not removed.
	# Object balls are removed.
	ball.pocketed = true


	# Cue Ball
	if ball.is_in_group("cue_ball"):

		print("Cue ball pocketed")

		ball.reset_ball()

		return


	# Numbered Balls
	if ball.is_in_group("balls"):

		print(ball.name + " pocketed")

		ball.queue_free()


func all_balls_stopped() -> bool:

	for ball in get_tree().get_nodes_in_group("balls"):

		if ball.linear_velocity.length() > STOP_THRESHOLD:
			return false


	for cue_ball in get_tree().get_nodes_in_group("cue_ball"):

		if cue_ball.linear_velocity.length() > STOP_THRESHOLD:
			return false


	return true


func end_turn():

	print("Balls stopped")

	if cue:
		cue.end_shot()
