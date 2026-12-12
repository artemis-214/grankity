extends CharacterBody2D


const SPEED = 130.0
const CRANK_TIME = 11.0

const JUMP_HEIGHT = 48.0
const JUMP_DISTANCE = 48.0
const AIR_TIME = JUMP_DISTANCE / SPEED
const JUMP_VELOCITY = -4.0 * JUMP_HEIGHT / AIR_TIME
const GRAVITY = 8.0 * JUMP_HEIGHT / (AIR_TIME * AIR_TIME)

var time_left := CRANK_TIME
var has_moved := false
var is_side := false
var death_y := INF

var has_key := false
var wind := Vector2.ZERO

# Anush: animation folder names
const DIRECTIONS = ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
var facing := Vector2.DOWN
var facing_right := true
var landing := false

@onready var sprite: AnimatedSprite2D = $sprite


func _ready() -> void:
	# 2 pits, 3 filled
	set_collision_mask_value(2, true)
	set_collision_mask_value(3, false)
	z_index = 1
	platform_floor_layers = 0 # crates don't carry you
	


	for layer in get_parent().find_children("*", "TileMapLayer", true, false):
		var bottom: float = layer.to_global(layer.map_to_local(layer.get_used_rect().end)).y
		if death_y == INF:
			death_y = bottom + 64.0
		else:
			death_y = max(death_y, bottom + 64.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if global_position.y > death_y:
		get_tree().reload_current_scene()
		return

	# one-way flip
	if not is_side:
		# timer waits for you
		if Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") != Vector2.ZERO:
			has_moved = true
		if has_moved:
			time_left -= delta
		if time_left <= 0.0:
			is_side = true
			get_tree().call_group("crates", "gravity_on", self)
			get_tree().call_group("vents", "gravity_on")
			set_collision_mask_value(2, false)
			set_collision_mask_value(3, true)
			platform_floor_layers = 0xFFFFFFFF
			stand_on_crate()

	if is_side:
		# Add the gravity.
		if not is_on_floor():
			velocity.y += GRAVITY * delta

		# Handle jump.
		var jumped := Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up")
		if jumped and is_on_floor() and crates_on_head().is_empty():
			velocity.y = JUMP_VELOCITY

		velocity.x = Input.get_axis("ui_left", "ui_right") * SPEED
	else:
		# Get the input direction and handle the movement/deceleration.
		# As good practice, you should replace UI actions with custom gameplay actions.
		var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		velocity = direction * SPEED

	apply_wind()
	var was_in_air := is_side and not is_on_floor()
	# crate on head pins you
	var on_head := crates_on_head()
	for crate in on_head:
		add_collision_exception_with(crate)
	move_and_slide()
	for crate in on_head:
		remove_collision_exception_with(crate)
	wind = Vector2.ZERO
	animate(was_in_air)

	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider().is_in_group("crates"):
			if is_side and abs(hit.get_normal().x) < 0.5:
				continue # no pushing from above
			hit.get_collider().push(-hit.get_normal(), delta)


# filled pit turns solid
func stand_on_crate() -> void:
	for layer in get_parent().find_children("*", "TileMapLayer", true, false):
		if not layer.tile_set or not layer.tile_set.resource_path.ends_with("top_down.tres"):
			continue
		var cell: Vector2i = layer.local_to_map(layer.to_local(global_position))
		while layer.get_cell_source_id(cell) in [28, 29]:
			global_position.y = layer.to_global(layer.map_to_local(cell)).y - 32.0
			cell += Vector2i.UP


func crates_on_head() -> Array:
	var found := []
	if not is_side or velocity.y < 0:
		return found
	var ignored := get_collision_exceptions()
	for crate in get_tree().get_nodes_in_group("crates"):
		var d: Vector2 = crate.global_position - global_position
		if abs(d.x) < 26.0 and d.y < -17.0 and d.y > -25.0 and not crate in ignored:
			found.append(crate)
	return found


func apply_wind() -> void:
	if wind.x != 0: # sideways air = lid
		velocity.y = max(velocity.y, 0.0)
	if not is_side:
		velocity += wind
		return
	velocity.x += wind.x
	# hover, don't rocket
	if wind.y < 0:
		velocity.y = min(velocity.y, wind.y)
	if wind.y > 0:
		velocity.y = max(velocity.y, wind.y)


func animate(was_in_air: bool) -> void:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if input.x != 0:
		facing_right = input.x > 0

	if not is_side:
		if input != Vector2.ZERO:
			facing = input
		var dir: String = DIRECTIONS[wrapi(roundi(facing.angle() / (PI / 4)), 0, 8)]
		play_anim(("top_walk_" if input != Vector2.ZERO else "top_idle_") + dir)
		return

	var side := "_right" if facing_right else "_left"
	if not is_on_floor():
		landing = false
		play_anim("side_jump" + side)
		return

	if was_in_air:
		landing = true
	if landing and (velocity.x != 0 or (sprite.animation.begins_with("side_land") and not sprite.is_playing())):
		landing = false

	if landing:
		play_anim("side_land" + side)
	elif velocity.x != 0:
		play_anim("side_walk" + side)
	else:
		play_anim("side_idle" + side)


func play_anim(anim: String) -> void:
	if sprite.animation != anim:
		sprite.play(anim)
