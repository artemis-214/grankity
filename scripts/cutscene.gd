extends Control




func _ready() -> void:
	$VideoStreamPlayer.finished.connect(done)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		done() # any key skips


func done() -> void:
	get_tree().change_scene_to_file("res://scenes/level_selector_3000.tscn")