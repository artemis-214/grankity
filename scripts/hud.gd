extends CanvasLayer


var timer_sprites: Array[Texture2D] = []

@onready var player = $"../player"
@onready var cog = $cog
@onready var timer = $timer


func _ready() -> void:
	for i in 12:
		timer_sprites.append(load("res://Assets/UI/timer/%d.png" % i))


func _process(_delta: float) -> void:
	# ceil so it shows 11 right at the start and only hits 0 on the flip.
	if player.is_side:
		queue_free()
		return

	timer.texture = timer_sprites[clampi(ceili(player.time_left), 0, 11)]
