extends CharacterBody2D

# ==========================================
# SIGNALS
# ==========================================

signal health_changed(current_health: int, maximum_health: int)
signal player_defeated


# ==========================================
# MOVEMENT SETTINGS
# ==========================================

@export var movement_speed: float = 250.0
@export var ground_acceleration: float = 1800.0
@export var air_acceleration: float = 1100.0


# ==========================================
# FLOATING JUMP SETTINGS
# ==========================================

@export var jump_velocity: float = -380.0

@export var rising_gravity: float = 650.0
@export var falling_gravity: float = 350.0

@export var apex_gravity: float = 180.0
@export var apex_threshold: float = 65.0

@export var maximum_fall_speed: float = 180.0


# ==========================================
# HEALTH SETTINGS
# ==========================================

@export var maximum_health: int = 10
@export var invulnerability_duration: float = 0.8

var current_health: int = 10
var is_invulnerable: bool = false
var is_defeated: bool = false


# ==========================================
# DEFEAT SETTINGS
# ==========================================

@export var defeat_frame_hold: float = 2.0

const DEFEAT_CUTSCENE: String = (
	"res://Cutscenes/defeat_cutscene.tscn"
)


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	add_to_group("player")

	maximum_health = maxi(maximum_health, 1)
	current_health = maximum_health

	# Allows the defeat animation to continue
	# while the rest of the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

	health_changed.emit(current_health, maximum_health)


# ==========================================
# PHYSICS
# ==========================================

func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	handle_gravity(delta)
	handle_jump()
	handle_movement(delta)

	move_and_slide()
	update_animation()


# ==========================================
# FLOATING GRAVITY
# ==========================================

func handle_gravity(delta: float) -> void:
	if is_on_floor():
		return

	var current_gravity: float

	if abs(velocity.y) < apex_threshold:
		current_gravity = apex_gravity
	elif velocity.y < 0:
		current_gravity = rising_gravity
	else:
		current_gravity = falling_gravity

	velocity.y += current_gravity * delta
	velocity.y = min(velocity.y, maximum_fall_speed)


# ==========================================
# JUMPING
# ==========================================

func handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity


# ==========================================
# HORIZONTAL MOVEMENT
# ==========================================

func handle_movement(delta: float) -> void:
	var direction: float = Input.get_axis(
		"move_left",
		"move_right"
	)

	var acceleration: float

	if is_on_floor():
		acceleration = ground_acceleration
	else:
		acceleration = air_acceleration

	velocity.x = move_toward(
		velocity.x,
		direction * movement_speed,
		acceleration * delta
	)

	if direction != 0:
		sprite.flip_h = direction < 0


# ==========================================
# HEALTH AND DAMAGE
# ==========================================

func take_damage(amount: int) -> void:
	if is_defeated or is_invulnerable:
		return

	if amount <= 0:
		return

	current_health = maxi(current_health - amount, 0)

	health_changed.emit(current_health, maximum_health)

	print(
		"Mortality Keeper Health: ",
		current_health,
		"/",
		maximum_health
	)

	if current_health <= 0:
		defeat()
	else:
		start_invulnerability()


# ==========================================
# TEMPORARY INVULNERABILITY
# ==========================================

func start_invulnerability() -> void:
	is_invulnerable = true

	sprite.modulate = Color(1.0, 0.5, 0.5)

	await get_tree().create_timer(
		maxf(invulnerability_duration, 0.01)
	).timeout

	if not is_inside_tree() or is_defeated:
		return

	sprite.modulate = Color.WHITE
	is_invulnerable = false


# ==========================================
# DEFEAT SEQUENCE
# ==========================================

func defeat() -> void:
	if is_defeated:
		return

	is_defeated = true
	is_invulnerable = true

	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE

	# Notify the HUD.
	player_defeated.emit()

	# Freeze enemies, physics objects, and timers.
	get_tree().paused = true

	# Play the complete defeat animation.
	if sprite.sprite_frames.has_animation("defeat"):

		sprite.play("defeat")

		await sprite.animation_finished

		# Hold the final animation frame.
		sprite.pause()

		sprite.frame = (
			sprite.sprite_frames.get_frame_count("defeat") - 1
		)

	else:
		push_warning(
			"Mortality Keeper has no defeat animation."
		)

	# Dramatic pause on the final frame.
	await get_tree().create_timer(
		defeat_frame_hold,
		true
	).timeout

	# Unpause before changing scenes.
	get_tree().paused = false

	# Transition to defeat cutscene.
	var error: Error = get_tree().change_scene_to_file(
		DEFEAT_CUTSCENE
	)

	if error != OK:
		push_error(
			"Could not load defeat cutscene: " +
			DEFEAT_CUTSCENE
		)


# ==========================================
# ANIMATIONS
# ==========================================

func update_animation() -> void:
	if is_defeated:
		return

	if not is_on_floor():

		if velocity.y < 0:
			play_animation("hover_jump")
		else:
			play_animation("hover_descend")

	elif abs(velocity.x) > 5.0:
		play_animation("walk")

	else:
		play_animation("idle")


func play_animation(animation_name: String) -> void:
	if not sprite.sprite_frames.has_animation(animation_name):
		return

	if sprite.animation != animation_name:
		sprite.play(animation_name)
