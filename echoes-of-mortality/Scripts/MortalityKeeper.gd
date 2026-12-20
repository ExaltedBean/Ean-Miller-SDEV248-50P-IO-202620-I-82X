extends CharacterBody2D

# ==========================================
# SIGNALS
# ==========================================

signal health_changed(current_health: int, maximum_health: int)
signal player_defeated

signal impulse_cooldown_started(duration: float)
signal reversal_cooldown_started(duration: float)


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
@export var respawn_invulnerability_duration: float = 1.5

var current_health: int = 10
var is_invulnerable: bool = false
var is_defeated: bool = false
var invulnerability_token: int = 0


# ==========================================
# IMPULSE SETTINGS
# ==========================================

@export var impulse_strength: float = 650.0
@export var impulse_upward_strength: float = -300.0
@export var impulse_cooldown: float = 1.0
@export var impulse_range: float = 75.0

# CORRECT ACTIVATION FRAME
@export var impulse_activation_frame: int = 8


# ==========================================
# REVERSAL SETTINGS
# ==========================================

@export var reversal_cooldown: float = 1.5
@export var reversal_range: float = 110.0
@export var reversal_window: float = 0.25
@export var reversal_minimum_speed: float = 70.0
@export var reversal_upward_velocity: float = -80.0
@export var reversal_activation_frame: int = 1


# ==========================================
# ANIMATION CORRECTIONS
# ==========================================

@export var ability_sprite_position: Vector2 = Vector2(3, 1)
@export var ability_sprite_scale: Vector2 = Vector2(0.89, 0.89)

var normal_sprite_position: Vector2
var normal_sprite_scale: Vector2


# ==========================================
# DEFEAT SETTINGS
# ==========================================

@export var defeat_frame_hold: float = 2.0

const DEFEAT_CUTSCENE: String = (
	"res://Cutscenes/defeat_cutscene.tscn"
)


# ==========================================
# AUDIO SETTINGS
# ==========================================

@export var impulse_sound: AudioStream
@export var reversal_sound: AudioStream

@export var walking_sound: AudioStream
@export var jump_sound: AudioStream
@export var landing_sound: AudioStream
@export var damage_sound: AudioStream
@export var defeat_sound: AudioStream

@export_range(0.5, 2.0, 0.05)
var walking_audio_pitch: float = 1.0

@export_range(0.5, 2.0, 0.05)
var character_audio_pitch: float = 1.0

@export_range(0.5, 3.0, 0.05)
var landing_audio_pitch: float = 1.5

@export var walking_audio_volume: float = -6.0
@export var character_audio_volume: float = -3.0

@export var landing_audio_volume: float = -8.0
@export var landing_audio_duration: float = 0.2


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@onready var impulse_area: Area2D = $ImpulseArea
@onready var reversal_area: Area2D = $ReversalArea

@onready var ability_audio: AudioStreamPlayer2D = $AbilityAudio
@onready var movement_audio: AudioStreamPlayer2D = $MovementAudio
@onready var character_audio: AudioStreamPlayer2D = $CharacterAudio


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var facing_direction: int = 1

var is_using_ability: bool = false
var current_ability: String = ""
var ability_activated: bool = false

# Prevent frame signals during animation setup.
var preparing_ability_animation: bool = false

var impulse_remaining: float = 0.0
var reversal_remaining: float = 0.0

var reversal_active: bool = false
var reversal_window_remaining: float = 0.0

var original_impulse_area_x: float
var original_reversal_area_x: float

var landing_audio_token: int = 0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	add_to_group("player")

	maximum_health = maxi(maximum_health, 1)
	current_health = maximum_health

	process_mode = Node.PROCESS_MODE_ALWAYS

	normal_sprite_position = sprite.position
	normal_sprite_scale = sprite.scale

	original_impulse_area_x = abs(impulse_area.position.x)
	original_reversal_area_x = abs(reversal_area.position.x)

	impulse_area.monitoring = true
	reversal_area.monitoring = true

	sprite.frame_changed.connect(
		_on_sprite_frame_changed
	)

	sprite.animation_finished.connect(
		_on_sprite_animation_finished
	)

	movement_audio.stream = walking_sound
	movement_audio.volume_db = walking_audio_volume
	movement_audio.pitch_scale = walking_audio_pitch

	character_audio.volume_db = character_audio_volume

	health_changed.emit(
		current_health,
		maximum_health
	)

	update_facing_direction()


# ==========================================
# PHYSICS
# ==========================================

func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	update_cooldowns(delta)

	var previously_grounded: bool = is_on_floor()

	handle_gravity(delta)
	handle_jump()
	handle_movement(delta)

	move_and_slide()

	if not previously_grounded and is_on_floor():
		play_landing_sound()

	handle_ability_input()
	update_reversal_window(delta)

	update_animation()
	update_walking_audio()


# ==========================================
# GRAVITY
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

	velocity.y = min(
		velocity.y,
		maximum_fall_speed
	)


# ==========================================
# JUMPING
# ==========================================

func handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		play_character_sound(jump_sound)


# ==========================================
# MOVEMENT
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
		facing_direction = int(sign(direction))
		update_facing_direction()


func update_facing_direction() -> void:
	sprite.flip_h = facing_direction == -1

	impulse_area.position.x = (
		original_impulse_area_x * facing_direction
	)

	reversal_area.position.x = (
		original_reversal_area_x * facing_direction
	)


# ==========================================
# WALKING AUDIO
# ==========================================

func update_walking_audio() -> void:
	var should_play: bool = (
		is_on_floor()
		and abs(velocity.x) > 5.0
		and not is_defeated
	)

	if should_play and walking_sound != null:
		if not movement_audio.playing:
			movement_audio.play()

	else:
		if movement_audio.playing:
			movement_audio.stop()


# ==========================================
# CHARACTER AUDIO
# ==========================================

func play_character_sound(sound: AudioStream) -> void:
	if sound == null:
		return

	landing_audio_token += 1

	character_audio.stop()
	character_audio.stream = sound
	character_audio.pitch_scale = character_audio_pitch
	character_audio.volume_db = character_audio_volume
	character_audio.play()


# ==========================================
# LANDING AUDIO
# ==========================================

func play_landing_sound() -> void:
	if landing_sound == null:
		return

	landing_audio_token += 1
	var token: int = landing_audio_token

	character_audio.stop()

	character_audio.stream = landing_sound
	character_audio.pitch_scale = landing_audio_pitch
	character_audio.volume_db = landing_audio_volume

	character_audio.play()

	await get_tree().create_timer(
		maxf(landing_audio_duration, 0.01)
	).timeout

	if not is_inside_tree():
		return

	if token != landing_audio_token:
		return

	character_audio.stop()


# ==========================================
# ABILITY INPUT
# ==========================================

func handle_ability_input() -> void:
	if is_using_ability:
		return

	if Input.is_action_just_pressed("attack"):
		start_impulse()

	elif Input.is_action_just_pressed("spell"):
		start_reversal()


# ==========================================
# RELIABLE ABILITY ANIMATION START
# ==========================================

func begin_ability_animation(
	animation_name: String
) -> void:

	if not sprite.sprite_frames.has_animation(animation_name):
		push_warning(
			"Missing ability animation: " + animation_name
		)
		return

	# Ignore frame changes caused by resetting
	# the animation.
	preparing_ability_animation = true

	# Apply the corrected sprite transform.
	sprite.position = ability_sprite_position
	sprite.scale = ability_sprite_scale

	# Stop previous animation.
	sprite.stop()

	# Select the correct animation.
	sprite.animation = animation_name

	# Reset frame and animation progress.
	sprite.set_frame_and_progress(0, 0.0)

	# Start playback from frame zero.
	sprite.play(animation_name)

	# Frame signals are now allowed again.
	preparing_ability_animation = false


# ==========================================
# IMPULSE
# ==========================================

func start_impulse() -> void:
	if impulse_remaining > 0.0 or is_using_ability:
		return

	is_using_ability = true
	current_ability = "impulse"
	ability_activated = false

	impulse_remaining = impulse_cooldown

	impulse_cooldown_started.emit(
		impulse_cooldown
	)

	begin_ability_animation("attack")

	# Frame 0 activation is supported,
	# but the default is frame 8.
	if impulse_activation_frame == 0:
		activate_impulse()


func activate_impulse() -> void:
	if ability_activated:
		return

	ability_activated = true

	# Both sound and physics activate here.
	play_ability_sound(impulse_sound)

	print(
		"IMPULSE ACTIVATED | Frame: ",
		sprite.frame,
		" | Expected: ",
		impulse_activation_frame
	)

	var target: RigidBody2D = find_physics_target(
		impulse_area,
		impulse_range,
		false
	)

	if target == null:
		return

	var impulse: Vector2 = Vector2(
		impulse_strength * facing_direction,
		impulse_upward_strength
	)

	target.apply_central_impulse(impulse)

	if target.has_method("set_launch_state"):
		target.set_launch_state(
			"player_launched",
			self
		)


# ==========================================
# REVERSAL
# ==========================================

func start_reversal() -> void:
	if reversal_remaining > 0.0 or is_using_ability:
		return

	is_using_ability = true
	current_ability = "reversal"
	ability_activated = false

	reversal_remaining = reversal_cooldown

	reversal_cooldown_started.emit(
		reversal_cooldown
	)

	begin_ability_animation("spell")

	if reversal_activation_frame == 0:
		activate_reversal()


func activate_reversal() -> void:
	if ability_activated:
		return

	ability_activated = true

	reversal_active = true
	reversal_window_remaining = reversal_window

	play_ability_sound(reversal_sound)

	check_reversal_targets()


func update_reversal_window(delta: float) -> void:
	if not reversal_active:
		return

	check_reversal_targets()

	reversal_window_remaining -= delta

	if reversal_window_remaining <= 0:
		reversal_active = false


func check_reversal_targets() -> void:
	if not reversal_active:
		return

	var target: RigidBody2D = find_physics_target(
		reversal_area,
		reversal_range,
		true
	)

	if target == null:
		return

	reverse_object(target)

	reversal_active = false


func reverse_object(target: RigidBody2D) -> void:
	var incoming_speed: float = abs(
		target.linear_velocity.x
	)

	var new_horizontal_speed: float = maxf(
		incoming_speed,
		reversal_minimum_speed
	)

	var target_velocity: Vector2 = Vector2(
		new_horizontal_speed * facing_direction,
		reversal_upward_velocity
	)

	var required_impulse: Vector2 = (
		target_velocity - target.linear_velocity
	) * target.mass

	target.apply_central_impulse(required_impulse)

	if target.has_method("set_launch_state"):
		target.set_launch_state(
			"player_reversed",
			self
		)


# ==========================================
# TARGET DETECTION
# ==========================================

func find_physics_target(
	detection_area: Area2D,
	maximum_range: float,
	require_incoming: bool
) -> RigidBody2D:

	var closest_target: RigidBody2D = null
	var closest_distance: float = INF

	for body in detection_area.get_overlapping_bodies():

		if not body is RigidBody2D:
			continue

		if not body.has_method("set_launch_state"):
			continue

		var distance: float = (
			global_position.distance_to(
				body.global_position
			)
		)

		if distance > maximum_range:
			continue

		var horizontal_difference: float = (
			body.global_position.x - global_position.x
		)

		if horizontal_difference * facing_direction < 0:
			continue

		if require_incoming:

			if body.linear_velocity.x * facing_direction >= 0:
				continue

			if abs(body.linear_velocity.x) < reversal_minimum_speed:
				continue

		if distance < closest_distance:
			closest_distance = distance
			closest_target = body

	return closest_target


# ==========================================
# FRAME-BASED ABILITY ACTIVATION
# ==========================================

func _on_sprite_frame_changed() -> void:

	# Ignore animation setup/reset signals.
	if preparing_ability_animation:
		return

	if not is_using_ability:
		return

	if ability_activated:
		return

	match current_ability:

		"impulse":

			if sprite.animation != "attack":
				return

			# Activate only on the specified frame.
			if sprite.frame == impulse_activation_frame:
				activate_impulse()

		"reversal":

			if sprite.animation != "spell":
				return

			if sprite.frame == reversal_activation_frame:
				activate_reversal()


# ==========================================
# ABILITY ANIMATION COMPLETION
# ==========================================

func _on_sprite_animation_finished() -> void:
	if is_defeated:
		return

	if sprite.animation == "attack":

		# Safety fallback only if the configured
		# frame was never reached.
		if is_using_ability \
		and current_ability == "impulse" \
		and not ability_activated:

			push_warning(
				"Impulse activation frame was not reached."
			)

			activate_impulse()

		finish_ability()

	elif sprite.animation == "spell":

		if is_using_ability \
		and current_ability == "reversal" \
		and not ability_activated:

			activate_reversal()

		finish_ability()


func finish_ability() -> void:
	is_using_ability = false
	current_ability = ""
	ability_activated = false

	# Switch to normal animation before
	# restoring the normal sprite transform.
	if not is_on_floor():

		if velocity.y < 0:
			play_animation("hover_jump")
		else:
			play_animation("hover_descend")

	elif abs(velocity.x) > 5.0:
		play_animation("walk")

	else:
		play_animation("idle")


# ==========================================
# COOLDOWNS
# ==========================================

func update_cooldowns(delta: float) -> void:

	impulse_remaining = maxf(
		impulse_remaining - delta,
		0.0
	)

	reversal_remaining = maxf(
		reversal_remaining - delta,
		0.0
	)


# ==========================================
# ABILITY AUDIO
# ==========================================

func play_ability_sound(sound: AudioStream) -> void:
	if sound == null:
		return

	ability_audio.stop()
	ability_audio.stream = sound
	ability_audio.play()


# ==========================================
# HEALTH
# ==========================================

func take_damage(amount: int) -> void:
	if is_defeated or is_invulnerable:
		return

	if amount <= 0:
		return

	current_health = maxi(
		current_health - amount,
		0
	)

	health_changed.emit(
		current_health,
		maximum_health
	)

	if current_health <= 0:
		defeat()

	else:
		play_character_sound(damage_sound)
		start_invulnerability()


# ==========================================
# INVULNERABILITY
# ==========================================

func start_invulnerability() -> void:
	begin_invulnerability(
		invulnerability_duration,
		Color(1.0, 0.5, 0.5)
	)


func start_respawn_invulnerability() -> void:
	begin_invulnerability(
		respawn_invulnerability_duration,
		Color(0.5, 0.8, 1.0, 0.7)
	)


func begin_invulnerability(
	duration: float,
	visual_color: Color
) -> void:

	if is_defeated:
		return

	invulnerability_token += 1
	var token: int = invulnerability_token

	is_invulnerable = true
	sprite.modulate = visual_color

	await get_tree().create_timer(
		maxf(duration, 0.01)
	).timeout

	if not is_inside_tree() or is_defeated:
		return

	if token != invulnerability_token:
		return

	sprite.modulate = Color.WHITE
	is_invulnerable = false


# ==========================================
# DEFEAT
# ==========================================

func defeat() -> void:
	if is_defeated:
		return

	is_defeated = true
	is_invulnerable = true

	invulnerability_token += 1
	landing_audio_token += 1

	is_using_ability = false
	reversal_active = false

	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE

	movement_audio.stop()
	ability_audio.stop()

	restore_sprite_transform()

	play_character_sound(defeat_sound)

	player_defeated.emit()

	get_tree().paused = true

	if sprite.sprite_frames.has_animation("defeat"):

		sprite.play("defeat")

		await sprite.animation_finished

		sprite.pause()

		sprite.frame = (
			sprite.sprite_frames.get_frame_count("defeat") - 1
		)

	await get_tree().create_timer(
		defeat_frame_hold,
		true
	).timeout

	get_tree().paused = false

	get_tree().change_scene_to_file(
		DEFEAT_CUTSCENE
	)


# ==========================================
# ANIMATION CONTROL
# ==========================================

func update_animation() -> void:
	if is_defeated or is_using_ability:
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

	if animation_name == "attack" or animation_name == "spell":

		sprite.position = ability_sprite_position
		sprite.scale = ability_sprite_scale

	else:
		restore_sprite_transform()


func restore_sprite_transform() -> void:
	sprite.position = normal_sprite_position
	sprite.scale = normal_sprite_scale
