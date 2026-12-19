extends Node2D

signal boss_defeated
signal boss_damaged(remaining_health: int)
signal vulnerability_ended

@export var maximum_health: int = 3
@export var minimum_damage_speed: float = 100.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var damage_area: Area2D = $DamageArea

var current_health: int = 3
var is_vulnerable: bool = false
var is_defeated: bool = false
var is_taking_damage: bool = false

var animation_token: int = 0


func _ready() -> void:
	current_health = maxi(maximum_health, 1)

	damage_area.monitoring = true
	damage_area.body_entered.connect(_on_damage_area_body_entered)
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	play_idle()


# ==========================================
# ANIMATION CONTROL
# ==========================================

func play_idle() -> void:
	if is_defeated or is_taking_damage:
		return

	if sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")


func start_attack_animation() -> void:
	if is_defeated or is_taking_damage:
		return

	if sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")
		sprite.set_frame_and_progress(0, 0.0)

func _on_sprite_animation_finished() -> void:
	if sprite.animation == "attack":
		play_idle()


func play_animation_and_wait(animation_name: String) -> void:
	if is_defeated and animation_name != "death":
		return

	if is_taking_damage \
	and animation_name != "take_damage" \
	and animation_name != "death":
		return

	if not sprite.sprite_frames.has_animation(animation_name):
		push_warning("Missing boss animation: " + animation_name)
		return

	animation_token += 1
	var token: int = animation_token

	sprite.play(animation_name)
	sprite.set_frame_and_progress(0, 0.0)

	# Wait for this animation to finish or be superseded.
	while is_inside_tree() and token == animation_token:
		if sprite.animation != animation_name:
			return

		if not sprite.is_playing():
			return

		await get_tree().process_frame


# ==========================================
# VULNERABILITY
# ==========================================

func set_vulnerable(value: bool) -> void:
	if is_defeated or is_taking_damage:
		return

	is_vulnerable = value

func hide_after_teleport() -> void:
	sprite.hide()


func show_before_teleport() -> void:
	sprite.show()
# ==========================================
# DAMAGE DETECTION
# ==========================================

func _on_damage_area_body_entered(body: Node2D) -> void:
	if is_defeated or not is_vulnerable or is_taking_damage:
		return

	if not body is RigidBody2D:
		return

	var state = body.get("launch_state")

	if state != "player_launched" and state != "player_reversed":
		return

	if body.linear_velocity.length() < minimum_damage_speed:
		return

	is_vulnerable = false
	is_taking_damage = true

	body.queue_free()

	process_damage()


# ==========================================
# DAMAGE SEQUENCE
# ==========================================

func process_damage() -> void:
	current_health -= 1

	boss_damaged.emit(current_health)

	print(
		"Eternal Warden Health: ",
		current_health,
		"/",
		maximum_health
	)

	await play_animation_and_wait("take_damage")

	if not is_inside_tree():
		return

	is_taking_damage = false

	if current_health <= 0:
		await defeat()
		return

	play_idle()

	# The arena can only leave after damage finishes.
	vulnerability_ended.emit()


# ==========================================
# DEATH
# ==========================================

func defeat() -> void:
	if is_defeated:
		return

	is_defeated = true
	is_vulnerable = false

	await play_animation_and_wait("death")

	if not is_inside_tree():
		return

	if sprite.sprite_frames.has_animation("death"):
		sprite.pause()
		sprite.frame = (
			sprite.sprite_frames.get_frame_count("death") - 1
		)

	boss_defeated.emit()
