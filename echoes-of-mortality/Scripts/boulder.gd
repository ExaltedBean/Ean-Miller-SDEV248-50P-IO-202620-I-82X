extends RigidBody2D

# ==========================================
# BOULDER SETTINGS
# ==========================================

@export var lifetime: float = 12.0
@export var player_damage: int = 2

@export var debug_collisions: bool = true


# ==========================================
# LAUNCH OWNERSHIP
# ==========================================

var launch_state: String = "neutral"
var launch_source: Node = null


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var has_hit_player: bool = false
var lifetime_timer: Timer


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	# Enable physics collision detection.
	contact_monitor = true
	max_contacts_reported = 8

	# Enable continuous collision detection.
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE

	# Connect collision signal.
	body_entered.connect(_on_body_entered)

	# Create lifetime timer.
	lifetime_timer = Timer.new()
	lifetime_timer.name = "LifetimeTimer"
	lifetime_timer.one_shot = true
	lifetime_timer.wait_time = maxf(lifetime, 0.01)

	add_child(lifetime_timer)

	lifetime_timer.timeout.connect(_on_lifetime_expired)
	lifetime_timer.start()

	if debug_collisions:
		print("Boulder created.")
		print("Launch state: ", launch_state)


# ==========================================
# LAUNCH OWNERSHIP
# ==========================================

func set_launch_state(
	new_state: String,
	source: Node = null
) -> void:

	launch_state = new_state
	launch_source = source

	if debug_collisions:
		print("Boulder launch state changed to: ", launch_state)


func reset_launch_state() -> void:

	launch_state = "neutral"
	launch_source = null


# ==========================================
# COLLISION DETECTION
# ==========================================

func _on_body_entered(body: Node) -> void:

	if debug_collisions:
		print("Boulder collided with: ", body.name)

	if has_hit_player:
		return

	# Check whether the object is the player.
	if not body.is_in_group("player"):
		return

	if debug_collisions:
		print("Player collision detected!")

	# Only Knight-launched boulders damage the player.
	if launch_state != "knight_launched":

		if debug_collisions:
			print(
				"Boulder ignored. Launch state: ",
				launch_state
			)

		return

	# Prevent duplicate hits.
	has_hit_player = true

	if debug_collisions:
		print("Valid Knight boulder hit!")

	# Apply damage if the player has a health system.
	if body.has_method("take_damage"):
		body.take_damage(player_damage)

		if debug_collisions:
			print("Damage applied: ", player_damage)

	else:
		if debug_collisions:
			print(
                "Player has no take_damage() method yet."
			)

	# Remove boulder after hitting player.
	print("DESPAWNING BOULDER: ", name)

	hide()
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	queue_free()


# ==========================================
# LIFETIME EXPIRATION
# ==========================================

func _on_lifetime_expired() -> void:

	if debug_collisions:
		print("Boulder lifetime expired. Despawning.")

	queue_free()
