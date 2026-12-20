extends Area2D

# ==========================================
# LEVEL TRANSITION SETTINGS
# ==========================================

@export_file("*.tscn") var next_level: String

@export var transition_delay: float = 0.3


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var is_transitioning: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	body_entered.connect(_on_body_entered)


# ==========================================
# PLAYER DETECTION
# ==========================================

func _on_body_entered(body: Node2D) -> void:

	if is_transitioning:
		return

	if not body.is_in_group("player"):
		return

	if body.get("is_defeated") == true:
		return

	if next_level.is_empty():
		push_warning("LevelExit has no next level assigned.")
		return

	is_transitioning = true

	# Stop the player during transition.
	if body is CharacterBody2D:
		body.velocity = Vector2.ZERO

	# Brief delay before changing scenes.
	await get_tree().create_timer(
		transition_delay
	).timeout

	get_tree().paused = false

	var error: Error = get_tree().change_scene_to_file(
		next_level
	)

	if error != OK:
		push_error(
			"Failed to load next level: " + next_level
		)
