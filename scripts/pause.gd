extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide()
	$box/resume.pressed.connect(toggle)
	$box/restart.pressed.connect(func(): leave(""))
	$box/levels.pressed.connect(func(): leave("res://scenes/level_selector_3000.tscn"))
	$box/menu.pressed.connect(func(): leave("res://scenes/main_menu.tscn"))

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if get_tree().current_scene.has_node("player"): # levels only
		toggle()

func toggle() -> void:
	visible = not visible
	get_tree().paused = visible

# unpause first
func leave(path: String) -> void:
	toggle()
	if path == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(path)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
