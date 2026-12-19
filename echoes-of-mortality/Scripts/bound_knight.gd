extends StaticBody2D

# ==========================================
# BOULDER SETTINGS
# ==========================================

@export var boulder_scene: PackedScene = preload(
	"res://Functionality Scenes/boulder.tscn"
)

@export_enum("Right:1", "Left:-1")
var attack_direction: int = 1

@export var horizontal_impulse: float = 900.0
@export var vertical_impulse: float = -150.0


# ==========================================
# ATTACK SETTINGS
# ==========================================

@export var attack_interval: float = 3.0
@export var launch_frame: int = 21

# Charge sound duration in seconds.
@export var charge_duration: float = 3.0


# ==========================================
# DAMAGE SETTINGS
# ==========================================

@export var minimum_damage_speed: float = 150.0


# ==========================================
# AUDIO SETTINGS
# ==========================================

@export var charge_sound: AudioStream
@export var launch_sound: AudioStream

@onready var charge_audio: AudioStreamPlayer2D = $ChargeAudio
@onready var launch_audio: AudioStreamPlayer2D = $LaunchAudio
@export var launch_audio_offset: float = 0.15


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

	# Configure attack timer.
	attack_timer.one_shot = true
	attack_timer.wait_time = attack_interval

	attack_timer.timeout.connect(_start_attack)

	# Connect animation signals.
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animation_finished)

	# Connect damage detection.
	damage_area.body_entered.connect(
		_on_damage_area_body_entered
	)

	# Assign directional audio streams.
	charge_audio.stream = charge_sound
	launch_audio.stream = launch_sound

	sprite.play("idle")

	attack_timer.start()


# ==========================================
# DIRECTION CONTROL
# ==========================================

func update_facing_direction() -> void:

	# Original artwork faces right.
	sprite.flip_h = attack_direction == -1

	# Mirror boulder spawn.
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

	# Start the attack animation.
	sprite.stop()
	sprite.play("attack")

	# Begin directional charge audio.
	if charge_sound != null:
		charge_audio.play()

	# Synchronize animation frame 21
	# with the end of the charge duration.
	var frame_count: int = (
		sprite.sprite_frames.get_frame_count("attack")
	)

	if frame_count > launch_frame and charge_duration > 0.0:

		var frames_per_second: float = (
			float(launch_frame + 1) / charge_duration
		)

		sprite.sprite_frames.set_animation_speed(
			"attack",
			frames_per_second
		)

	# Handle immediate launch if frame 0 is selected.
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
		push_warning(
			"Bound Knight has no boulder scene assigned."
		)
		return

	var new_boulder = boulder_scene.instantiate()

	if not new_boulder is RigidBody2D:
		push_error(
			"Boulder scene must have a RigidBody2D root."
		)
		new_boulder.free()
		return

	# Add boulder to the current level.
	get_tree().current_scene.add_child(new_boulder)

	# Position at mirrored spawn marker.
	new_boulder.global_position = (
		boulder_spawn.global_position
	)

	# Reset movement.
	new_boulder.linear_velocity = Vector2.ZERO
	new_boulder.angular_velocity = 0.0

	# Identify launch ownership.
	if new_boulder.has_method("set_launch_state"):
		new_boulder.set_launch_state(
			"knight_launched",
			self
		)

	# Ignore physical collision with launching Knight.
	new_boulder.add_collision_exception_with(self)

	# Apply impulse.
	var impulse: Vector2 = Vector2(
		horizontal_impulse * attack_direction,
		vertical_impulse
	)

	new_boulder.apply_central_impulse(impulse)

	# Play directional launch sound.
	if launch_sound != null:
		launch_audio.play(launch_audio_offset)


# ==========================================
# ANIMATION COMPLETION
# ==========================================

func _on_animation_finished() -> void:

	if is_dead:

		if sprite.animation == "death":
			queue_free()

		return

	if sprite.animation == "attack":

		if not has_launched:
			spawn_and_launch_boulder()

		is_attacking = false

		sprite.play("idle")

		# Begin cooldown after attack finishes.
		attack_timer.start()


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

	var state = body.get("launch_state")

	if state != "player_launched" and state != "player_reversed":
		return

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
	is_attacking = false

	attack_timer.stop()

	# Stop charging sound.
	charge_audio.stop()

	# Disable physical collision.
	body_collision.set_deferred("disabled", true)
	damage_area.set_deferred("monitoring", false)

	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
	else:
		queue_free()
