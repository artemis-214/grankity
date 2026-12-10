extends CharacterBody2D


const PUSH_SPEED = 60.0
const FALL_GRAVITY = preload("res://scripts/player.gd").GRAVITY * 1.5

const PIT = 30
const PIT_FILLED = 29
const PIT_FILLED_2 = 28

@export var is_crate_2 := false

var is_side := false
var pit_layer: TileMapLayer
var held := false
var held_cell := Vector2i.ZERO


func _ready() -> void:
	if is_crate_2:
		$sprite.texture = preload("res://Assets/Items/crate-2.png")

	set_collision_mask_value(3, true)

	for layer in get_parent().find_children("*", "TileMapLayer", true, false):
		if layer.tile_set and layer.tile_set.resource_path.ends_with("top_down.tres"):
			pit_layer = layer


# Savya: the blob calls this the second gravity flips, BEFORE it changes its own collision.
# Order matters, swap those and the blob gets stuck inside the tile.
func gravity_on(player: Node) -> void:
	is_side = true
	if held:
		pit_layer.set_cell(held_cell, PIT, Vector2i.ZERO)
		pit_layer.update_internals()
		held = false
		add_collision_exception_with(player)


func _physics_process(delta: float) -> void:
	if held:
		return

	var cell := Vector2i.ZERO
	var in_pit := false
	if pit_layer:
		cell = pit_layer.local_to_map(pit_layer.to_local(global_position))
		in_pit = pit_layer.get_cell_source_id(cell) == PIT

	# Anush: a pit's bottom is its lowest pit tile. No ground needed under it, so paint pits as deep as you like.
	var at_bottom := in_pit and pit_layer.get_cell_source_id(cell + Vector2i.DOWN) != PIT
	var cell_centre := pit_layer.to_global(pit_layer.map_to_local(cell)) if in_pit else Vector2.ZERO

	if in_pit:
		set_collision_layer_value(1, false)

	if not is_side:
		if at_bottom:
			fill(cell)
		elif in_pit:
			global_position = cell_centre
			pit_layer.set_cell(cell, filled_tile(), Vector2i.ZERO)
			held = true
			held_cell = cell
		return

	if in_pit:
		global_position.x = cell_centre.x

	if not is_on_floor():
		velocity.y += FALL_GRAVITY * delta
	velocity.x = 0
	move_and_slide()

	if at_bottom and global_position.y >= cell_centre.y:
		fill(cell)
	elif in_pit and is_on_floor():
		fill(cell)


func filled_tile() -> int:
	return PIT_FILLED_2 if is_crate_2 else PIT_FILLED


func fill(cell: Vector2i) -> void:
	pit_layer.set_cell(cell, filled_tile(), Vector2i.ZERO)
	queue_free()


func push(direction: Vector2, delta: float) -> void:
	if abs(direction.x) > abs(direction.y):
		direction = Vector2(sign(direction.x), 0)
	else:
		direction = Vector2(0, sign(direction.y))

	move_and_collide(direction * PUSH_SPEED * delta)
