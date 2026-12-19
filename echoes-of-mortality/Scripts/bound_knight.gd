extends StaticBody2D

# ==========================================
# BOULDER SETTINGS
# ==========================================

@export var boulder_scene: PackedScene = preload(
	"res://Functionality Scenes/boulder.tscn"
)

# 1 = Right, -1 = Left
@export_enum("Right:1", "Left:-1")
var attack_direction: int = 1

@export var horizontal_impulse: float = 900.0
@export var vertical_impulse: float = -150.0


# ==========================================
# ATTACK SETTINGS
# ==========================================

@export var attack_interval: float = 3.0
@export var launch_frame: int = 21


# ==========================================
# DAMAGE SETTINGS
# ==========================================

@export var minimum_damage_speed: float = 150.0


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_timer: Timer = $AttackTimer
@onready var boulder_spawn: Marker2D = $BoulderSpawn
@onready var damage_area: Area2D = $DamageArea2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var is_attacking: bool = false
var has_launched: bool = false
var is_dead: bool = false

var original_spawn_x: float


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	original_spawn_x = abs(boulder_spawn.position.x)

	update_facing_direction()

	attack_timer.wait_time = attack_interval
	attack_timer.one_shot = false

	attack_timer.timeout.connect(_start_attack)

	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animation_finished)

	damage_area.body_entered.connect(
		_on_damage_area_body_entered
	)

	sprite.play("idle")
	attack_timer.start()


# ==========================================
# DIRECTION CONTROL
# ==========================================

func update_facing_direction() -> void:

	# Original artwork faces right.
	sprite.flip_h = attack_direction == -1

	# Mirror the spawn marker horizontally.
	boulder_spawn.position.x = (
		original_spawn_x * attack_direction
	)


# ==========================================
# ATTACK CYCLE
# ==========================================

func _start_attack() -> void:

	if is_dead or is_attacking:
		return

	is_attacking = true
	has_launched = false

	# Restart attack animation from frame 0.
	sprite.stop()
	sprite.play("attack")

	# Handles the special case of launch_frame = 0.
	if launch_frame == 0:
		spawn_and_launch_boulder()


# ==========================================
# ANIMATION FRAME DETECTION
# ==========================================

func _on_frame_changed() -> void:

	if is_dead or not is_attacking:
		return

	if sprite.animation != "attack":
		return

	if has_launched:
		return

	if sprite.frame >= launch_frame:
		spawn_and_launch_boulder()


# ==========================================
# SPAWN AND LAUNCH BOULDER
# ==========================================

func spawn_and_launch_boulder() -> void:

	if has_launched or is_dead:
		return

	has_launched = true

	if boulder_scene == null:
		push_warning("Bound Knight has no boulder scene assigned.")
		return

	var new_boulder = boulder_scene.instantiate()

	if not new_boulder is RigidBody2D:
		push_error("Boulder scene must have a RigidBody2D root.")
		new_boulder.free()
		return

	# Add the boulder to the current level.
	get_tree().current_scene.add_child(new_boulder)

	# Spawn at the marker's world position.
	new_boulder.global_position = boulder_spawn.global_position

	# Reset movement.
	new_boulder.linear_velocity = Vector2.ZERO
	new_boulder.angular_velocity = 0.0

	# Identify the Bound Knight as the launcher.
	if new_boulder.has_method("set_launch_state"):
		new_boulder.set_launch_state(
			"knight_launched",
			self
		)

	# Prevent the boulder from physically colliding
	# with the Knight that launched it.
	new_boulder.add_collision_exception_with(self)

	# Apply the launching impulse.
	var impulse = Vector2(
		horizontal_impulse * attack_direction,
		vertical_impulse
	)

	new_boulder.apply_central_impulse(impulse)


# ==========================================
# ANIMATION COMPLETION
# ==========================================

func _on_animation_finished() -> void:

	if is_dead:

		if sprite.animation == "death":
			queue_free()

		return

	if sprite.animation == "attack":

		# Safety fallback if the animation ends
		# before reaching the configured frame.
		if not has_launched:
			spawn_and_launch_boulder()

		is_attacking = false

		sprite.play("idle")


# ==========================================
# DAMAGE DETECTION
# ==========================================

func _on_damage_area_body_entered(
	body: Node2D
) -> void:

	if is_dead:
		return

	if not body is RigidBody2D:
		return

	# Only player-launched or reversed objects
	# can damage the Bound Knight.
	var state = body.get("launch_state")

	if state != "player_launched" and state != "player_reversed":
		return

	# Ignore objects moving too slowly.
	if body.linear_velocity.length() < minimum_damage_speed:
		return

	die()


# ==========================================
# DEATH
# ==========================================

func die() -> void:

	if is_dead:
		return

	is_dead = true

	attack_timer.stop()

	# Disable physical collision.
	body_collision.set_deferred("disabled", true)

	# Stop detecting damage.
	damage_area.set_deferred("monitoring", false)

	# Play death animation if available.
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
	else:
		queue_free()
