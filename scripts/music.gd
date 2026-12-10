extends AudioStreamPlayer

const MENU = preload("res://Assets/menu.mp3")
const LEVELS = preload("res://Assets/background.mp3")


func _ready() -> void:
	volume_db = -6.0 


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	
	# stopping for cutscene
	if scene.name == "cutscene":
		stop()
		stream = null
		return

	# levels have a player
	var song = MENU
	if scene.has_node("player"):
		song = LEVELS

	if stream != song:
		stream = song
		play()
