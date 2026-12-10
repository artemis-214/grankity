extends CharacterBody2D


const PUSH_SPEED = 60.0
const DRIFT_SPEED = 20.0 # slide apart speed
const DRIFT_GAP = 56.0
const FALL_GRAVITY = preload("res://scripts/player.gd").GRAVITY * 1.5

const PIT = 30
const PIT_FILLED = 29
const PIT_FILLED_2 = 28

@export var is_crate_2 := false

var is_side := false
var pit_layer: TileMapLayer
var held := false
var held_cell := Vector2i.ZERO
var wind := Vector2.ZERO
var pin_y := INF


func _ready() -> void:
	if is_crate_2:
		$sprite.texture = preload("res://Assets/Items/crate-2.png")

	set_collision_mask_value(3, true)
	platform_floor_layers = 0 # no double carry

	for layer in get_parent().find_children("*", "TileMapLayer", true, false):
		if layer.tile_set and layer.tile_set.resource_path.ends_with("top_down.tres"):
			pit_layer = layer


# Savya: order matters here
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

	# lowest pit tile = bottom
	var at_bottom := in_pit and pit_layer.get_cell_source_id(cell + Vector2i.DOWN) != PIT
	var cell_centre := Vector2.ZERO
	if in_pit:
		cell_centre = pit_layer.to_global(pit_layer.map_to_local(cell))

	var blown := is_side and wind.x != 0 # flies over pits
	if in_pit and not blown:
		set_collision_layer_value(1, false)
	elif blown:
		set_collision_layer_value(1, true)

	if not in_pit:
		drift_apart(delta)

	if not is_side:
		if wind != Vector2.ZERO and not in_pit:
			move_and_collide(wind * delta)
			wind = Vector2.ZERO
		if at_bottom:
			fill(cell)
		elif in_pit:
			global_position = cell_centre
			pit_layer.set_cell(cell, filled_tile(), Vector2i.ZERO)
			held = true
			held_cell = cell
		else:
			pass # just floating
		return

	if in_pit and not blown:
		global_position.x = cell_centre.x

	if not is_on_floor():
		velocity.y += FALL_GRAVITY * delta
	velocity.x = wind.x
	# sideways air pins it
	if wind.x != 0 and wind.y == 0:
		velocity.y = 0
		if pin_y != INF:
			global_position.y = move_toward(global_position.y, pin_y, 300.0 * delta)
	pin_y = INF
	if wind.y < 0:
		velocity.y = min(velocity.y, wind.y)
	if wind.y > 0:
		velocity.y = max(velocity.y, wind.y)
	wind = Vector2.ZERO
	move_and_slide()

	if blown:
		return
	if at_bottom and global_position.y >= cell_centre.y:
		fill(cell)
	elif in_pit and is_on_floor():
		fill(cell)


func filled_tile() -> int:
	if is_crate_2:
		return PIT_FILLED_2
	return PIT_FILLED


func fill(cell: Vector2i) -> void:
	pit_layer.set_cell(cell, filled_tile(), Vector2i.ZERO)
	queue_free()


func push(direction: Vector2, delta: float) -> void:
	if abs(direction.x) > abs(direction.y):
		direction = Vector2(sign(direction.x), 0)
	else:
		direction = Vector2(0, sign(direction.y))
	slide(direction * PUSH_SPEED * delta)


# shoves chain, carries riders
func slide(motion: Vector2) -> void:
	var ahead := crate_ahead(motion.normalized())
	if ahead:
		ahead.slide(motion)

	var riders := []
	if is_side and motion.x != 0:
		riders = crates_on_top()
	var before := global_position
	# riders would jam us
	for rider in riders:
		add_collision_exception_with(rider)
	# move_and_collide snags floor
	var saved := velocity
	velocity = motion / get_physics_process_delta_time()
	move_and_slide()
	velocity = saved
	for rider in riders:
		remove_collision_exception_with(rider)
		rider.slide(Vector2(global_position.x - before.x, 0))


func crate_ahead(dir: Vector2) -> Node:
	for other in get_tree().get_nodes_in_group("crates"):
		var d: Vector2 = other.global_position - global_position
		var along := d.dot(dir)
		var across: float = abs(d.dot(dir.orthogonal()))
		if other != self and not other.held and along > 0.0 and along < 31.0 and across < 26.0:
			return other
	return null


func crates_on_top() -> Array:
	var riders := []
	for other in get_tree().get_nodes_in_group("crates"):
		var d: Vector2 = other.global_position - global_position
		if other != self and abs(d.x) < 28.0 and d.y < -24.0 and d.y > -36.0:
			riders.append(other)
	return riders


func drift_apart(delta: float) -> void:
	for other in get_tree().get_nodes_in_group("crates"):
		if other == self or other.held:
			continue
		var d: Vector2 = other.global_position - global_position
		var sideways: bool = abs(d.x) >= abs(d.y)
		if is_side and not sideways:
			continue # stacks stay stacked
		var gap: float = abs(d.x) if sideways else abs(d.y)
		var overlap: float = abs(d.y) if sideways else abs(d.x)
		if gap < DRIFT_GAP and overlap < 28.0:
			var away: Vector2
			if sideways:
				away = Vector2(-sign(d.x), 0)
			else:
				away = Vector2(0, -sign(d.y))
			move_and_collide(away * DRIFT_SPEED * delta)
