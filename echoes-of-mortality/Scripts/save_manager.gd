extends Node

const SAVE_PATH: String = "user://savegame.json"

var save_data: Dictionary = {}


func _ready() -> void:
	load_save_data()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(
	level_path: String,
	shrine_id: String,
	player_position: Vector2,
	player_health: int
) -> void:

	save_data = {
		"level": level_path,
		"shrine_id": shrine_id,
		"player_position": {
			"x": player_position.x,
			"y": player_position.y
		},
		"health": player_health,
		"unlocked_shrines": save_data.get(
			"unlocked_shrines", []
		)
	}

	var unlocked: Array = save_data["unlocked_shrines"]

	if not unlocked.has(shrine_id):
		unlocked.append(shrine_id)

	var file := FileAccess.open(
		SAVE_PATH,
		FileAccess.WRITE
	)

	if file == null:
		push_error("Could not save game.")
		return

	file.store_string(JSON.stringify(save_data))
	file.close()

	print("Game saved successfully.")


func load_save_data() -> void:

	if not has_save():
		save_data = {}
		return

	var file := FileAccess.open(
		SAVE_PATH,
		FileAccess.READ
	)

	if file == null:
		push_error("Could not open save file.")
		return

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()

	if error != OK:
		push_error("Save file contains invalid JSON.")
		return

	if json.data is Dictionary:
		save_data = json.data


func load_game() -> void:
	load_save_data()

	if save_data.is_empty():
		push_warning("No saved game found.")
		return

	var level_path: String = str(save_data.get("level", ""))

	if level_path.is_empty():
		push_error("Save file has no level path.")
		return

	get_tree().paused = false

	var error: Error = get_tree().change_scene_to_file(level_path)

	if error != OK:
		push_error("Could not load saved level: " + level_path)
		return

	# Wait until the new scene has initialized.
	await get_tree().process_frame
	await get_tree().process_frame

	restore_player()


func restore_player() -> void:
	var player := get_tree().get_first_node_in_group("player")

	if player == null:
		push_error("SaveManager could not find MortalityKeeper.")
		return

	var position_data: Dictionary = save_data.get(
		"player_position", {}
	)

	if position_data.is_empty():
		push_error("Save file contains no player position.")
		return

	var saved_position := Vector2(
		float(position_data.get("x", 0.0)),
		float(position_data.get("y", 0.0))
	)

	# Restore saved position.
	player.global_position = saved_position

	if player is CharacterBody2D:
		player.velocity = Vector2.ZERO

	# Restore health.
	player.current_health = clampi(
		int(save_data.get("health", player.maximum_health)),
		1,
		player.maximum_health
	)

	player.health_changed.emit(
		player.current_health,
		player.maximum_health
	)

	# Update the camera immediately.
	var camera := player.get_node_or_null("Camera2D")

	if camera is Camera2D:
		camera.reset_smoothing()

	print("Player restored to: ", saved_position)


func is_shrine_unlocked(shrine_id: String) -> bool:

	var unlocked: Array = save_data.get(
		"unlocked_shrines", []
	)

	return unlocked.has(shrine_id)
	
# ==========================================
# DELETE SAVE DATA
# ==========================================

func delete_save() -> void:
	# Clear saved progress from memory.
	save_data.clear()

	# Delete the physical save file.
	if FileAccess.file_exists(SAVE_PATH):
		var error: Error = DirAccess.remove_absolute(SAVE_PATH)

		if error != OK:
			push_error("Failed to delete save file.")
			return

	print("Save data successfully deleted.")
