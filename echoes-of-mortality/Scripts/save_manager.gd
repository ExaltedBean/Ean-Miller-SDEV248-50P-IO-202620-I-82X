extends Node

# ==========================================
# SAVE SETTINGS
# ==========================================

const SAVE_PATH: String = "user://savegame.json"

var save_data: Dictionary = {}


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	load_save_data()


# ==========================================
# CHECK FOR SAVE
# ==========================================

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


# ==========================================
# SAVE GAME
# ==========================================

func save_game(
	level_path: String,
	shrine_id: String,
	player_position: Vector2,
	player_health: int
) -> void:

	var unlocked: Array = save_data.get(
		"unlocked_shrines", []
	).duplicate()

	if not unlocked.has(shrine_id):
		unlocked.append(shrine_id)

	save_data = {
		"level": level_path,
		"shrine_id": shrine_id,
		"player_position": {
			"x": player_position.x,
			"y": player_position.y
		},
		"health": player_health,
		"unlocked_shrines": unlocked
	}

	var file := FileAccess.open(
		SAVE_PATH,
		FileAccess.WRITE
	)

	if file == null:
		push_error(
			"SaveManager: Could not create save file."
		)
		return

	file.store_string(
		JSON.stringify(save_data)
	)

	file.close()

	print(
		"Game saved | Health: ",
		player_health,
		" | Position: ",
		player_position
	)


# ==========================================
# READ SAVE FILE
# ==========================================

func load_save_data() -> void:

	if not has_save():
		save_data = {}
		return

	var file := FileAccess.open(
		SAVE_PATH,
		FileAccess.READ
	)

	if file == null:
		push_error(
			"SaveManager: Could not open save file."
		)
		return

	var json := JSON.new()

	var error: Error = json.parse(
		file.get_as_text()
	)

	file.close()

	if error != OK:
		push_error(
			"SaveManager: Invalid save file."
		)
		save_data = {}
		return

	if json.data is Dictionary:
		save_data = json.data
	else:
		save_data = {}


# ==========================================
# CONTINUE GAME
# ==========================================

func load_game() -> void:

	load_save_data()

	if save_data.is_empty():
		push_warning(
			"SaveManager: No saved game found."
		)
		return

	var level_path: String = str(
		save_data.get("level", "")
	)

	if level_path.is_empty():
		push_error(
			"SaveManager: Save has no level path."
		)
		return

	get_tree().paused = false

	var error: Error = get_tree().change_scene_to_file(
		level_path
	)

	if error != OK:
		push_error(
			"SaveManager: Could not load level: " +
			level_path
		)
		return

	# Wait for the new scene and its nodes
	# to finish initializing.
	await get_tree().process_frame
	await get_tree().process_frame

	restore_player()


# ==========================================
# RESTORE PLAYER
# ==========================================

func restore_player() -> void:

	var player := get_tree().get_first_node_in_group(
		"player"
	)

	if player == null:
		push_error(
			"SaveManager: MortalityKeeper not found."
		)
		return

	# --------------------------------------
	# RESTORE POSITION
	# --------------------------------------

	var position_data: Dictionary = save_data.get(
		"player_position", {}
	)

	if position_data.is_empty():
		push_error(
			"SaveManager: No saved player position."
		)
		return

	var saved_position := Vector2(
		float(position_data.get("x", 0.0)),
		float(position_data.get("y", 0.0))
	)

	player.global_position = saved_position

	if player is CharacterBody2D:
		player.velocity = Vector2.ZERO

	# --------------------------------------
	# RESTORE HEALTH
	# --------------------------------------

	var saved_health: int = int(
		save_data.get(
			"health",
			player.maximum_health
		)
	)

	player.current_health = clampi(
		saved_health,
		1,
		player.maximum_health
	)

	# Notify the HUD after restoring health.
	player.health_changed.emit(
		player.current_health,
		player.maximum_health
	)

	# --------------------------------------
	# RESET CAMERA
	# --------------------------------------

	var camera := player.get_node_or_null(
		"Camera2D"
	)

	if camera is Camera2D:
		camera.reset_smoothing()

	print(
		"Game loaded | Health: ",
		player.current_health,
		"/",
		player.maximum_health,
		" | Position: ",
		saved_position
	)


# ==========================================
# SHRINE UNLOCK STATUS
# ==========================================

func is_shrine_unlocked(shrine_id: String) -> bool:

	var unlocked: Array = save_data.get(
		"unlocked_shrines", []
	)

	return unlocked.has(shrine_id)


# ==========================================
# DELETE SAVE DATA
# ==========================================

func delete_save() -> void:

	if FileAccess.file_exists(SAVE_PATH):

		var error: Error = DirAccess.remove_absolute(
			SAVE_PATH
		)

		if error != OK:
			push_error(
				"SaveManager: Failed to delete save."
			)
			return

	save_data.clear()

	print("Save data successfully deleted.")
