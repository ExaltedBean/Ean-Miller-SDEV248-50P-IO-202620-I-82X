extends StaticBody2D

# ==========================================
# SIGNALS
# ==========================================

signal plate_activated
signal plate_deactivated


# ==========================================
# PLATE SETTINGS
# ==========================================

@export var stays_activated: bool = false


# ==========================================
# AUDIO SETTINGS
# ==========================================

@export var activation_sound: AudioStream
@export var deactivation_sound: AudioStream


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $CrateDetectionArea
@onready var plate_audio: AudioStreamPlayer2D = $PlateAudio


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var is_activated: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	detection_area.body_entered.connect(
		_on_body_entered
	)

	detection_area.body_exited.connect(
		_on_body_exited
	)

	sprite.play("unpressed")

	# Check for crates already overlapping.
	call_deferred("check_for_crates")


# ==========================================
# CRATE DETECTION
# ==========================================

func is_crate(body: Node2D) -> bool:
	return body.is_in_group("crates")


func _on_body_entered(body: Node2D) -> void:

	if is_crate(body):
		activate_plate()


func _on_body_exited(body: Node2D) -> void:

	if is_crate(body):
		check_for_crates.call_deferred()


# ==========================================
# ACTIVATION
# ==========================================

func activate_plate() -> void:

	if is_activated:
		return

	is_activated = true

	sprite.play("pressed")

	# Play directional activation sound.
	play_plate_sound(activation_sound)

	plate_activated.emit()


# ==========================================
# DEACTIVATION
# ==========================================

func deactivate_plate() -> void:

	if not is_activated or stays_activated:
		return

	is_activated = false

	sprite.play("unpressed")

	# Optional release sound.
	play_plate_sound(deactivation_sound)

	plate_deactivated.emit()


# ==========================================
# CHECK FOR REMAINING CRATES
# ==========================================

func check_for_crates() -> void:

	if stays_activated and is_activated:
		return

	for body in detection_area.get_overlapping_bodies():

		if is_crate(body):
			activate_plate()
			return

	deactivate_plate()


# ==========================================
# AUDIO PLAYBACK
# ==========================================

func play_plate_sound(sound: AudioStream) -> void:

	if sound == null:
		return

	plate_audio.stream = sound
	plate_audio.play()
