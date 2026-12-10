@tool
extends Node2D


enum Blow { LEFT, RIGHT, UP, DOWN }
const DIRECTIONS = { Blow.LEFT: Vector2.LEFT, Blow.RIGHT: Vector2.RIGHT, Blow.UP: Vector2.UP, Blow.DOWN: Vector2.DOWN }
const NAMES = { Blow.LEFT: "left", Blow.RIGHT: "right", Blow.UP: "up", Blow.DOWN: "down" }

const UP_WIND = 110.0

const SIDE_WIND = 200.0 # beats walking

@export var blow := Blow.UP:
	set(value):
		blow = value
		update_arrow()
@export var on_from_start := true
@export var reach := 8
# Anush: pulls toward vent
@export var suck := false:
	set(value):
		suck = value
		if is_node_ready():
			$sprite.modulate = PINK if suck else Color.WHITE

@export var deadly := false # touching mouth kills

const PINK = Color(1.0, 0.55, 0.8)
const SUCK_DOWN = 220.0 # beats up vents
const OPPOSITE = { Blow.LEFT: Blow.RIGHT, Blow.RIGHT: Blow.LEFT, Blow.UP: Blow.DOWN, Blow.DOWN: Blow.UP }

var is_on := false
var air_tiles: Array[AnimatedSprite2D] = []

@onready var air: Area2D = $air
@onready var air_shape: CollisionShape2D = $air/CollisionShape2D


func _ready() -> void:
	update_arrow()
	if suck:
		$sprite.modulate = PINK
	else:
		$sprite.modulate = Color.WHITE
	if Engine.is_editor_hint():
		return

	add_to_group("vents")
	is_on = on_from_start
	air_shape.shape = air_shape.shape.duplicate()

	var frames := SpriteFrames.new()
	for i in 4:
		var flow: Blow = OPPOSITE[blow] if suck else blow
		frames.add_frame("default", load("res://Assets/animations/vent_air_%s/pixil-frame-%d.png" % [NAMES[flow], i]))
	frames.set_animation_speed("default", 8.0)
	for i in reach:
		var tile := AnimatedSprite2D.new()
		tile.sprite_frames = frames
		tile.position = DIRECTIONS[blow] * 32.0 * (i + 1)
		tile.frame = i % 4
		tile.play()
		add_child(tile)
		air_tiles.append(tile)


func update_arrow() -> void:
	if is_node_ready():
		$arrow.visible = Engine.is_editor_hint()
		$arrow.texture = load("res://Assets/Items/airflow-arrow-%s.png" % NAMES[OPPOSITE[blow] if suck else blow])


func gravity_on() -> void:
	if on_from_start:
		pass # already on
	is_on = true


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var dir: Vector2 = DIRECTIONS[blow]
	var length := 0.0
	if is_on:
		length = stream_length(dir)
	var push := dir * (SIDE_WIND if dir.x != 0 else UP_WIND) * (-1.0 if suck else 1.0)

	# checker crate corks it
	var cork: Node = null
	if suck and length > 0.0:
		cork = corked_by()
	if cork:
		cork.wind += push
		if dir.x != 0:
			cork.pin_y = global_position.y
		length = 0.0
	$sprite.visible = not plugged() # crate covers vent

	for i in air_tiles.size():
		air_tiles[i].visible = (i + 1) * 32.0 < length - 8.0
	air_shape.disabled = length <= 0.0
	if length <= 0.0:
		return
	air_shape.shape.size = Vector2(length, 28.0) if dir.x != 0 else Vector2(28.0, length)
	air_shape.position = dir * (length / 2.0 - 16.0)

	var middle := air_shape.global_position
	if suck and deadly:
		var player := get_tree().current_scene.get_node_or_null("player")
		if player and player.global_position.distance_to(global_position) < 22.0:
			get_tree().reload_current_scene.call_deferred()
			return
	for body in air.get_overlapping_bodies():
		if body.name == "player" or (body.is_in_group("crates") and body.is_crate_2):
			# crates: any edge
			var off: Vector2 = body.global_position - middle
			if body.is_in_group("crates") or abs(off.y if dir.x != 0 else off.x) < 16.0:
				body.wind += push
				if body.is_in_group("crates") and dir.x != 0:
					body.pin_y = middle.y
				if body.name == "player" and suck and dir.x != 0:
					body.wind.y += SUCK_DOWN


func corked_by() -> Node:
	for crate in get_tree().get_nodes_in_group("crates"):
		if crate.is_crate_2 and crate.global_position.distance_to(global_position) < 20.0:
			return crate
	return null


func plugged() -> bool:
	for layer in get_tree().current_scene.find_children("*", "TileMapLayer", true, false):
		if layer.tile_set and layer.tile_set.resource_path.ends_with("top_down.tres"):
			var source: int = layer.get_cell_source_id(layer.local_to_map(layer.to_local(global_position)))
			return source == 28 or source == 29
	return false


func stream_length(dir: Vector2) -> float:
	# blown stuff doesn't block
	var exclude: Array[RID] = []
	for body in get_tree().get_nodes_in_group("crates"):
		if body.is_crate_2:
			exclude.append(body.get_rid())
	var player := get_tree().current_scene.get_node_or_null("player")
	if player:
		exclude.append(player.get_rid())

	# iron crate blocks vent
	var start := global_position - dir * 15.0
	var query := PhysicsRayQueryParameters2D.create(start, start + dir * 32.0 * (reach + 1), 1 | 4, exclude)
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit:
		return start.distance_to(hit.position)
	return 32.0 * (reach + 1)
