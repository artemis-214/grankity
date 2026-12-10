extends Area2D


const HOVER_HEIGHT = -26.0

var carried := false


func _process(_delta: float) -> void:
	if carried:
		position.y = HOVER_HEIGHT + sin(Time.get_ticks_msec() / 200.0) * 2.0


func _on_body_entered(body: Node2D) -> void:
	if body.name == "player" and not carried:
		body.has_key = true
		carried = true
		# Savya: Godot won't let you move nodes around mid physics callback, so this waits till the frame's done.
		set_deferred("monitoring", false)
		attach.call_deferred(body)


func attach(player: Node2D) -> void:
	reparent(player, false)
	position = Vector2(0, HOVER_HEIGHT)
