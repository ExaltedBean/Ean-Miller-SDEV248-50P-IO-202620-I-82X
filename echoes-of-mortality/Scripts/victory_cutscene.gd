extends Control


func _on_exit_button_pressed():
	SaveManager.delete_save()
	get_tree().change_scene_to_file("res://Cutscenes/intro_cutscene.tscn")
