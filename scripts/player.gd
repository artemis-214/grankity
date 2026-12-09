extends CharacterBody2D


const SPEED = 90.0
const JUMP_VELOCITY = -150.0
const CRANK_TIME = 11.0

var time_left := CRANK_TIME
var is_side := false


func _physics_process(delta: float) -> void:
	# One-way flip, once you're in side view you stay there for the level.
	if not is_side:
		time_left -= delta
		if time_left <= 0.0:
			is_side = true

	if is_side:
		# Add the gravity.
		if not is_on_floor():
			velocity += get_gravity() * delta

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
