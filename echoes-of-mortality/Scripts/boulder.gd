extends RigidBody2D

# ==========================================
# BOULDER SETTINGS
# ==========================================

@export var lifetime: float = 12.0
@export var player_damage: int = 2
@export var debug_collisions: bool = false


# ==========================================
# IMPACT AUDIO SETTINGS
# ==========================================

@export var impact_sound: AudioStream

@export var minimum_impact_speed: float = 100.0
@export var impact_audio_cooldown: float = 0.3

@export var impact_audio_volume: float = -4.0

@export_range(0.5, 2.0, 0.05)
var impact_audio_pitch: float = 1.0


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

var impact_cooldown_remaining: float = 0.0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	contact_monitor = true
	max_contacts_reported = 8

	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE

	body_entered.connect(_on_body_entered)

	# Lifetime timer.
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
# PHYSICS PROCESS
# ==========================================

func _physics_process(delta: float) -> void:

	impact_cooldown_remaining = maxf(
		impact_cooldown_remaining - delta,
		0.0
	)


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
		print(
			"Boulder launch state changed to: ",
			launch_state
		)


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

	var impact_speed: float = linear_velocity.length()

	# Play impact sound on physical collisions.
	if impact_speed >= minimum_impact_speed:
		play_impact_sound()

	# Check whether the object is the player.
	if not body.is_in_group("player"):
		return

	if debug_collisions:
		print("Player collision detected!")

	# Only Knight-launched boulders damage the player.
	if launch_state != "knight_launched":
		return

	has_hit_player = true

	if body.has_method("take_damage"):
		body.take_damage(player_damage)

	# Despawn immediately.
	queue_free()


# ==========================================
# IMPACT AUDIO
# ==========================================

func play_impact_sound(force_play: bool = false) -> void:

	if impact_sound == null:
		return

	if not force_play:
		if impact_cooldown_remaining > 0.0:
			return

	impact_cooldown_remaining = impact_audio_cooldown

	# Create a temporary positional audio player.
	var sound_player := AudioStreamPlayer2D.new()

	sound_player.stream = impact_sound
	sound_player.volume_db = impact_audio_volume
	sound_player.pitch_scale = impact_audio_pitch

	sound_player.max_distance = 700.0

	# Parent it to the current level rather than
	# the boulder, so it survives boulder deletion.
	get_tree().current_scene.add_child(sound_player)

	sound_player.global_position = global_position

	# Automatically remove after playback.
	sound_player.finished.connect(
		sound_player.queue_free
	)

	sound_player.play()


# ==========================================
# LIFETIME EXPIRATION
# ==========================================

func _on_lifetime_expired() -> void:

	if debug_collisions:
		print("Boulder lifetime expired. Despawning.")

	queue_free()
