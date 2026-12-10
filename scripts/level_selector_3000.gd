extends Control


func _ready() -> void:
	# Anush: buttons go top to bottom, 1st = level_1.tscn, 2nd = level_2.tscn and so on.
	# Save a new level with that name in scenes/ and its button lights up by itself.
	var level := 1
	for button in $VBoxContainer.get_children():
		var path := "res://scenes/level_%d.tscn" % level
		if ResourceLoader.exists(path):
			button.pressed.connect(get_tree().change_scene_to_file.bind(path))
		else:
			button.disabled = true
		level += 1
