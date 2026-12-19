extends Area2D

signal shrine_activated

@export var starts_unlocked: bool = false
@export var shrine_id: String = "shrine_1"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var save_prompt: Label = $SavePrompt

var is_unlocked: bool = false
var is_activated: bool = false
var player_in_range: bool = false
var nearby_player: Node2D = null


func _ready() -> void:

	is_unlocked = (
		starts_unlocked
		or SaveManager.is_shrine_unlocked(shrine_id)
	)

	save_prompt.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	update_appearance()


func _unhandled_input(event: InputEvent) -> void:

	if not event.is_action_pressed("interact"):
		return

	if event.is_echo():
		return

	if not player_in_range or not is_unlocked:
		return

	activate_shrine()

	get_viewport().set_input_as_handled()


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


func unlock_shrine() -> void:

	if is_unlocked:
		return

	is_unlocked = true

	update_appearance()
	update_prompt()


func update_appearance() -> void:

	if is_unlocked:
		sprite.play("active")
	else:
		sprite.play("inactive")


func update_prompt() -> void:

	if player_in_range and is_unlocked:
		save_prompt.text = "[E] Save"
		save_prompt.show()
	else:
		save_prompt.hide()


func activate_shrine() -> void:

	if not is_unlocked or nearby_player == null:
		return

	is_activated = true

	SaveManager.save_game(
		get_tree().current_scene.scene_file_path,
		shrine_id,
		nearby_player.global_position,
		nearby_player.current_health
	)

	shrine_activated.emit()

	save_prompt.text = "Progress Saved!"
	
	await get_tree().create_timer(1.5).timeout

	if not is_inside_tree():
		return

	update_prompt()
