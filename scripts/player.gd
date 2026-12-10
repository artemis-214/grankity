extends CharacterBody2D


const SPEED = 130.0
const CRANK_TIME = 11.0

const JUMP_HEIGHT = 48.0
const JUMP_DISTANCE = 48.0
const AIR_TIME = JUMP_DISTANCE / SPEED
const JUMP_VELOCITY = -4.0 * JUMP_HEIGHT / AIR_TIME
const GRAVITY = 8.0 * JUMP_HEIGHT / (AIR_TIME * AIR_TIME)

var time_left := CRANK_TIME
var is_side := false
var death_y := INF

var has_key := false


func _ready() -> void:
	# Savya: mask 2 is pits, mask 3 is filled pits, both set up in top_down.tres.
	# Gravity off means pits are walls and filled pits are floor.
	set_collision_mask_value(2, true)
	set_collision_mask_value(3, false)
	z_index = 1

	for layer in get_parent().find_children("*", "TileMapLayer", true, false):
		var bottom: float = layer.to_global(layer.map_to_local(layer.get_used_rect().end)).y
		death_y = bottom + 64.0 if death_y == INF else max(death_y, bottom + 64.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if global_position.y > death_y:
		get_tree().reload_current_scene()
		return

	# Savya: one-way flip. Once gravity's on it stays on till the level restarts.
	if not is_side:
		time_left -= delta
		if time_left <= 0.0:
			is_side = true
			get_tree().call_group("crates", "gravity_on", self)
			set_collision_mask_value(2, false)
			set_collision_mask_value(3, true)

	if is_side:
		# Add the gravity.
		if not is_on_floor():
			velocity.y += GRAVITY * delta

		# Handle jump.
		if Input.is_action_just_pressed("ui_accept") and is_on_floor():
			velocity.y = JUMP_VELOCITY

		velocity.x = Input.get_axis("ui_left", "ui_right") * SPEED
	else:
		# Get the input direction and handle the movement/deceleration.
		# As good practice, you should replace UI actions with custom gameplay actions.
		var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		velocity = direction * SPEED

	move_and_slide()

	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider().is_in_group("crates"):
			if is_side and abs(hit.get_normal().x) < 0.5:
				continue
			hit.get_collider().push(-hit.get_normal(), delta)
