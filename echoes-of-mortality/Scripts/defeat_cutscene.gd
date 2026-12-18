extends Control

func _on_quit_button_pressed():
	get_tree().quit()

func _on_retry_button_pressed():
	load("res://Cutscenes/intro_cutscene.tscn")
