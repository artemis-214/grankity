@tool
extends Area2D


enum Mouth { LEFT, RIGHT, UP, DOWN }
const DIRECTIONS = { Mouth.LEFT: Vector2.LEFT, Mouth.RIGHT: Vector2.RIGHT, Mouth.UP: Vector2.UP, Mouth.DOWN: Vector2.DOWN }
const NAMES = { Mouth.LEFT: "left", Mouth.RIGHT: "right", Mouth.UP: "up", Mouth.DOWN: "down" }


@export var other_end: Area2D
@export var mouth := Mouth.LEFT:
	set(value):
		mouth = value
		update_sprite()
@export var copper := false:
	set(value):
		copper = value
		update_sprite()


func _ready() -> void:
	update_sprite()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func update_sprite() -> void:
	if not is_node_ready():
		pass # setters fire early
	else:
		$sprite.texture = load("res://Assets/Items/teleport-pipe/%s-%s.png" % ["copper" if copper else "brass", NAMES[mouth]])


func _on_body_entered(body: Node2D) -> void:
	if other_end == null:
		return
	if body.name != "player" and not body.is_in_group("crates"):
		return

	var out: Vector2 = DIRECTIONS[other_end.mouth]
	var exit: Vector2 = other_end.global_position + out * 32.0

	#shove parked crate
	for crate in get_tree().get_nodes_in_group("crates"):
		if crate != body and crate.global_position.distance_to(exit) < 28.0:
			crate.move_and_collide(out * 32.0)
			if crate.global_position.distance_to(exit) < 28.0:
				return

	body.set_deferred("global_position", exit)
