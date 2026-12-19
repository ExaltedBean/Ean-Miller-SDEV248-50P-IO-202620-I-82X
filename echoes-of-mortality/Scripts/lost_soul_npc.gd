extends Node2D

# ==========================================
# DIALOGUE SETTINGS
# ==========================================

@export var dialogue_lines: PackedStringArray = [
	"The village used to be louder.",
	"People came and went. Mostly went.",
	"Nobody really goes anywhere anymore."
]

@export var npc_name: String = "Lost Soul"


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var interact_area: Area2D = $InteractArea
@onready var talk_prompt: Label = $TalkPrompt

@onready var dialogue_panel: PanelContainer = (
	$DialogueLayer/DialoguePanel
)

@onready var dialogue_text: Label = (
	$DialogueLayer/DialoguePanel/DialogueText
)


# ==========================================
# INTERNAL VARIABLES
# ==========================================

var player_in_range: bool = false
var dialogue_active: bool = false
var current_line: int = 0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	talk_prompt.hide()
	dialogue_panel.hide()

	interact_area.body_entered.connect(
		_on_body_entered
	)

	interact_area.body_exited.connect(
		_on_body_exited
	)


# ==========================================
# INTERACTION INPUT
# ==========================================

func _unhandled_input(event: InputEvent) -> void:

	if not player_in_range:
		return

	if event.is_action_pressed("interact") and not event.is_echo():

		if dialogue_active:
			next_dialogue_line()
		else:
			start_dialogue()

		get_viewport().set_input_as_handled()


# ==========================================
# PLAYER DETECTION
# ==========================================

func _on_body_entered(body: Node2D) -> void:

	if not body.is_in_group("player"):
		return

	player_in_range = true

	if not dialogue_active:
		talk_prompt.show()


func _on_body_exited(body: Node2D) -> void:

	if not body.is_in_group("player"):
		return

	player_in_range = false

	talk_prompt.hide()

	if dialogue_active:
		end_dialogue()


# ==========================================
# DIALOGUE CONTROL
# ==========================================

func start_dialogue() -> void:

	if dialogue_lines.is_empty():
		return

	dialogue_active = true
	current_line = 0

	talk_prompt.hide()
	dialogue_panel.show()

	display_current_line()


func next_dialogue_line() -> void:

	current_line += 1

	if current_line >= dialogue_lines.size():
		end_dialogue()
	else:
		display_current_line()


func display_current_line() -> void:

	dialogue_text.text = (
		npc_name +
		": " +
		dialogue_lines[current_line]
	)


func end_dialogue() -> void:

	dialogue_active = false
	dialogue_panel.hide()

	if player_in_range:
		talk_prompt.show()
