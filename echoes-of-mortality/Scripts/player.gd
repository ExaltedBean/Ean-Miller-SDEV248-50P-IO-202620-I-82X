func update_sprite_transform():
	match animated_sprite.animation:
		"attack", "spell":
			animated_sprite.position = Vector2(3, 1)
			animated_sprite.scale = Vector2(0.89, 0.89)

		_:
			animated_sprite.position = Vector2.ZERO
			animated_sprite.scale = Vector2.ONE
