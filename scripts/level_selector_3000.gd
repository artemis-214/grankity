extends Control


func _ready() -> void:
	# Anush: button N = level_N
	var level := 1
	for button in $VBoxContainer.get_children():
		var path := "res://scenes/level_%d.tscn" % level
		if ResourceLoader.exists(path):
			button.pressed.connect(get_tree().change_scene_to_file.bind(path))
		else:
			button.disabled = true
		level += 1
