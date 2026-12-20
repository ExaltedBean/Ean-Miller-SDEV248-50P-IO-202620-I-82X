extends Area2D

# ==========================================
# PROJECTILE SETTINGS
# ==========================================

@export var speed: float = 300.0
@export var damage: int = 1
@export var lifetime: float = 10.0


# ==========================================
# AUDIO SETTINGS
# ==========================================

@export var projectile_sound: AudioStream
@export var projectile_audio_pitch: float = 1.0
@export var projectile_audio_volume: float = -8.0


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var projectile_audio: AudioStreamPlayer2D = $ProjectileAudio


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var direction: Vector2 = Vector2.RIGHT
var has_hit: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	add_to_group("magic_projectiles")

	body_entered.connect(_on_body_entered)

	sprite.play()

	# Configure and play directional audio.
	if projectile_sound != null:
		projectile_audio.stream = projectile_sound
		projectile_audio.pitch_scale = projectile_audio_pitch
		projectile_audio.volume_db = projectile_audio_volume
		projectile_audio.play()

	# Automatic cleanup.
	get_tree().create_timer(lifetime).timeout.connect(
		_on_lifetime_expired
	)


# ==========================================
# MOVEMENT
# ==========================================

func _physics_process(delta: float) -> void:
	global_position += (
		direction.rotated(global_rotation)
		* speed
		* delta
	)


# ==========================================
# PLAYER DAMAGE
# ==========================================

func _on_body_entered(body: Node2D) -> void:
	if has_hit:
		return

	if not body.is_in_group("player"):
		return

	has_hit = true

	if body.has_method("take_damage"):
		body.take_damage(damage)

	queue_free()


# ==========================================
# LIFETIME CLEANUP
# ==========================================

func _on_lifetime_expired() -> void:
	if is_inside_tree():
		queue_free()
