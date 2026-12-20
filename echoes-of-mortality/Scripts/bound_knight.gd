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
@export var death_sound: AudioStream

@export_range(0.5, 2.0, 0.05)
var death_audio_pitch: float = 1.0


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_timer: Timer = $AttackTimer
@onready var boulder_spawn: Marker2D = $BoulderSpawn

@onready var damage_area: Area2D = $DamageArea2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D

@onready var charge_audio: AudioStreamPlayer2D = $ChargeAudio
@onready var launch_audio: AudioStreamPlayer2D = $LaunchAudio


# ==========================================
# STATE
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

	attack_timer.one_shot = true
	attack_timer.wait_time = attack_interval

	attack_timer.timeout.connect(_start_attack)

	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animation_finished)

	damage_area.body_entered.connect(
		_on_damage_area_body_entered
	)

	charge_audio.stream = charge_sound
	launch_audio.stream = launch_sound

	sprite.play("idle")
	attack_timer.start()


# ==========================================
# DIRECTION
# ==========================================

func update_facing_direction() -> void:

	sprite.flip_h = attack_direction == -1

	boulder_spawn.position.x = (
		original_spawn_x * attack_direction
	)


# ==========================================
# ATTACK
# ==========================================

func _start_attack() -> void:

	if is_dead or is_attacking:
		return

	is_attacking = true
	has_launched = false

	# Synchronize frame 21 with charge duration.
	var frame_count: int = (
		sprite.sprite_frames.get_frame_count("attack")
	)

	if frame_count > launch_frame and charge_duration > 0.0:

		var fps: float = (
			float(launch_frame + 1) / charge_duration
		)

		sprite.sprite_frames.set_animation_speed(
			"attack",
			fps
		)

	sprite.stop()
	sprite.play("attack")

	if charge_sound != null:
		charge_audio.play()

	if launch_frame == 0:
		spawn_and_launch_boulder()


# ==========================================
# ANIMATION FRAME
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
# SPAWN AND LAUNCH
# ==========================================

func spawn_and_launch_boulder() -> void:

	if has_launched or is_dead:
		return

	has_launched = true

	if boulder_scene == null:
		return

	var boulder = boulder_scene.instantiate()

	if not boulder is RigidBody2D:
		boulder.free()
		return

	get_tree().current_scene.add_child(boulder)

	boulder.global_position = boulder_spawn.global_position

	boulder.linear_velocity = Vector2.ZERO
	boulder.angular_velocity = 0.0

	if boulder.has_method("set_launch_state"):
		boulder.set_launch_state(
			"knight_launched",
			self
		)

	boulder.add_collision_exception_with(self)

	boulder.apply_central_impulse(
		Vector2(
			horizontal_impulse * attack_direction,
			vertical_impulse
		)
	)

	if launch_sound != null:
		launch_audio.play()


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
		attack_timer.start()


# ==========================================
# DAMAGE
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

	# Trigger the boulder's impact audio.
	if body.has_method("play_impact_sound"):
		body.play_impact_sound(true)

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
	charge_audio.stop()

	body_collision.set_deferred("disabled", true)
	damage_area.set_deferred("monitoring", false)

	# Reuse LaunchAudio for the death sound.
	if death_sound != null:

		launch_audio.stop()
		launch_audio.stream = death_sound
		launch_audio.pitch_scale = death_audio_pitch
		launch_audio.play()

	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
	else:
		queue_free()
