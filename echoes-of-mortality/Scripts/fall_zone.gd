extends Area2D

# ==========================================
# SETTINGS
# ==========================================

@export var player_spawn: Marker2D
@export var reset_player_velocity: bool = true


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


# ==========================================
# BODY DETECTION
# ==========================================

func _on_body_entered(body: Node2D) -> void:

	# PLAYER
	if body.is_in_group("player"):
		respawn_player(body)
		return

	# BOULDERS AND CRATES
	if body is RigidBody2D:
		if body.has_method("set_launch_state"):
			body.queue_free()


# ==========================================
# MAGIC PROJECTILE CLEANUP
# ==========================================

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("magic_projectiles"):
		area.queue_free()


# ==========================================
# PLAYER RESPAWN
# ==========================================

func respawn_player(player: Node2D) -> void:
	if player_spawn == null:
		push_warning("FallZone has no PlayerSpawn.")
		return

	if player.get("is_defeated") == true:
		return

	player.global_position = player_spawn.global_position

	if reset_player_velocity and player is CharacterBody2D:
		player.velocity = Vector2.ZERO

	var camera: Camera2D = player.get_node_or_null(
		"Camera2D"
	)

	if camera != null:
		camera.reset_smoothing()

	if player.has_method("start_respawn_invulnerability"):
		player.start_respawn_invulnerability()
