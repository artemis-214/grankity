extends Node2D
@export var infograph : Array[Texture2D]

func _ready() -> void:
	if not infograph:
		return
	var layer := CanvasLayer.new() #UI Layer
	add_child(layer)
	
	var pic := TextureRect.new() #Display image control
	var box := HBoxContainer.new()
	
	pic.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pic.grow_horizontal = Control.GROW_DIRECTION_BOTH #keep horzontally centred
	
	pic.offset_top = 8
	pic.offset_right = 150
	
	layer.add_child(pic)
	
	for count in infograph: ### show more than 1 infor pic
		if not count:
			continue
		pic.texture = count
		await get_tree().create_timer(7).timeout
	
	
	
	layer.queue_free() #delete canvas layer after 5 seconds are up
