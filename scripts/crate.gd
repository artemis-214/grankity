extends CharacterBody2D


const PUSH_SPEED = 60.0

const PIT = 30
const PIT_FILLED = 29
const PIT_FILLED_2 = 28

@export var is_crate_2 := false

var is_side := false


func _ready() -> void:
	if is_crate_2:
		$sprite.texture = preload("res://Assets/Items/crate-2.png")


func _physics_process(delta: float) -> void:
	if not is_side:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta
	velocity.x = 0
	move_and_slide()


func push(direction: Vector2, delta: float) -> void:
	if abs(direction.x) > abs(direction.y):
		direction = Vector2(sign(direction.x), 0)
	else:
		direction = Vector2(0, sign(direction.y))

	var hit := move_and_collide(direction * PUSH_SPEED * delta)
	if hit and hit.get_collider() is TileMapLayer:
		var layer: TileMapLayer = hit.get_collider()
		var cell := layer.local_to_map(layer.to_local(hit.get_position() + direction * 2))
		if layer.get_cell_source_id(cell) == PIT:
			layer.set_cell(cell, PIT_FILLED_2 if is_crate_2 else PIT_FILLED, Vector2i.ZERO)
			queue_free()
