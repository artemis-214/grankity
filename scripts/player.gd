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

# Anush: these names are the folder names in Assets/animations (top_walk_ + one of these, etc).
# New frames dropped in a folder don't show up by themselves, add them to the sprite's SpriteFrames in player.tscn too.
const DIRECTIONS = ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
var facing := Vector2.DOWN
var facing_right := true
var landing := false

@onready var sprite: AnimatedSprite2D = $sprite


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

	var was_in_air := is_side and not is_on_floor()
	move_and_slide()
	animate(was_in_air)

	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider().is_in_group("crates"):
			if is_side and abs(hit.get_normal().x) < 0.5:
				continue
			hit.get_collider().push(-hit.get_normal(), delta)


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
