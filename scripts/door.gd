extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.name == "player" and body.has_key:
		$AnimatedSprite2D.play("open")
		await $AnimatedSprite2D.animation_finished
		get_tree().change_scene_to_file("res://scenes/level_selector_3000.tscn")