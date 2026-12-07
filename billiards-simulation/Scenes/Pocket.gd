extends Area3D

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):
	GameMaster.ball_pocketed(body)
