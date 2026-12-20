extends Area2D

# ==========================================
# SIGNALS
# ==========================================

signal shrine_activated


# ==========================================
# SHRINE SETTINGS
# ==========================================

@export var starts_unlocked: bool = false
@export var shrine_id: String = "shrine_1"


# ==========================================
# AUDIO SETTINGS
# ==========================================

@export var activation_sound: AudioStream
@export var save_sound: AudioStream


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var save_prompt: Label = $SavePrompt
@onready var shrine_audio: AudioStreamPlayer2D = $ShrineAudio


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var is_unlocked: bool = false
var is_activated: bool = false
var player_in_range: bool = false
var nearby_player: Node2D = null

var save_message_active: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	# Restore previously unlocked Shrine state.
	is_unlocked = (
		starts_unlocked
		or SaveManager.is_shrine_unlocked(shrine_id)
	)

	save_prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	update_appearance()


# ==========================================
# INTERACTION
# ==========================================

func _unhandled_input(event: InputEvent) -> void:

	if not event.is_action_pressed("interact"):
		return

	if event.is_echo():
		return

	if not player_in_range or not is_unlocked:
		return

	if save_message_active:
		return

	activate_shrine()

	get_viewport().set_input_as_handled()


# ==========================================
# PLAYER DETECTION
# ==========================================

func _on_body_entered(body: Node2D) -> void:

	if not body.is_in_group("player"):
		return

	player_in_range = true
	nearby_player = body

	update_prompt()


func _on_body_exited(body: Node2D) -> void:

	if body != nearby_player:
		return

	player_in_range = false
	nearby_player = null

	save_prompt.hide()


# ==========================================
# SHRINE UNLOCKING
# ==========================================

func unlock_shrine() -> void:

	if is_unlocked:
		return

	is_unlocked = true

	update_appearance()
	update_prompt()

	# Play positional activation sound.
	play_shrine_sound(activation_sound)


# ==========================================
# APPEARANCE
# ==========================================

func update_appearance() -> void:

	if is_unlocked:
		sprite.play("active")
	else:
		sprite.play("inactive")


# ==========================================
# INTERACTION PROMPT
# ==========================================

func update_prompt() -> void:

	if save_message_active:
		return

	if player_in_range and is_unlocked:

		save_prompt.text = "[E] Save"
		save_prompt.show()

	else:
		save_prompt.hide()


# ==========================================
# SAVE ACTIVATION
# ==========================================

func activate_shrine() -> void:

	if not is_unlocked or nearby_player == null:
		return

	is_activated = true
	save_message_active = true

	# Save through the existing SaveManager.
	SaveManager.save_game(
		get_tree().current_scene.scene_file_path,
		shrine_id,
		nearby_player.global_position,
		nearby_player.current_health
	)

	shrine_activated.emit()

	# Optional directional save confirmation sound.
	play_shrine_sound(save_sound)

	save_prompt.text = "Progress Saved!"
	save_prompt.show()

	await get_tree().create_timer(1.5).timeout

	if not is_inside_tree():
		return

	save_message_active = false
	update_prompt()


# ==========================================
# AUDIO PLAYBACK
# ==========================================

func play_shrine_sound(sound: AudioStream) -> void:

	if sound == null:
		return

	shrine_audio.stream = sound
	shrine_audio.play()
