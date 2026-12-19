extends Control

func _ready() -> void:
	$ContinueButton.disabled = not SaveManager.has_save()

func _on_continue_button_pressed():
	SaveManager.load_game()

func _on_start_button_pressed():
	get_tree().change_scene_to_file("res://Levels/level_1.tscn")
