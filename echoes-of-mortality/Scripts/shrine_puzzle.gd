extends Node

# ==========================================
# PUZZLE SETTINGS
# ==========================================

@export var required_plates: Array[NodePath] = []
@export var target_shrine: NodePath

@export var permanent_activation: bool = true

# ==========================================
# INTERNAL VARIABLES
# ==========================================

var plates: Array[Node] = []
var shrine: Node = null
var puzzle_completed: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	shrine = get_node_or_null(target_shrine)

	if shrine == null:
		push_error("ShrinePuzzle: No Shrine assigned.")
		return

	for path in required_plates:

		var plate = get_node_or_null(path)

		if plate == null:
			push_warning("ShrinePuzzle: Missing pressure plate.")
			continue

		plates.append(plate)

		plate.plate_activated.connect(check_puzzle)
		plate.plate_deactivated.connect(check_puzzle)

	check_puzzle()


# ==========================================
# PUZZLE CHECK
# ==========================================

func check_puzzle() -> void:

	if puzzle_completed and permanent_activation:
		return

	if plates.is_empty():
		return

	for plate in plates:

		if not plate.is_activated:
			if not permanent_activation:
				puzzle_completed = false
			return

	# All plates are active.
	complete_puzzle()


# ==========================================
# PUZZLE COMPLETION
# ==========================================

func complete_puzzle() -> void:

	if puzzle_completed:
		return

	puzzle_completed = true

	if shrine.has_method("unlock_shrine"):
		shrine.unlock_shrine()

	print("Shrine puzzle completed!")
