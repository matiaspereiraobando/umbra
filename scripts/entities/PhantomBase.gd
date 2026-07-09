extends CharacterBody2D
class_name PhantomBase
## Base class for Shadow and Light phantoms.

signal dissolved(phantom_type: GameConstants.PhantomType)
signal moved

@export var phantom_type: GameConstants.PhantomType = GameConstants.PhantomType.SHADOW

var uses_wasd: bool = true
var tolerance_time: float = 0.0
var is_dissolving: bool = false

@onready var sprite: ColorRect = $Sprite


func _ready() -> void:
	_update_placeholder_color()


func _physics_process(delta: float) -> void:
	if is_dissolving:
		return
	var input_vector := _get_input_vector()
	if input_vector == Vector2.ZERO:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	velocity = input_vector * GameConstants.PHANTOM_SPEED
	var motion := velocity * delta
	var current_tile := GameManager.light_grid.world_to_tile(global_position)
	var next_tile := GameManager.light_grid.world_to_tile(global_position + motion)
	if next_tile != current_tile and GameManager.light_grid.is_blocking(next_tile):
		velocity = Vector2.ZERO
	else:
		move_and_slide()
		moved.emit()
	_check_medium(delta)


func _get_input_vector() -> Vector2:
	var prefix := "shadow_" if uses_wasd else "light_"
	var x := 0.0
	var y := 0.0
	if Input.is_action_pressed(prefix + "move_left"):
		x -= 1.0
	if Input.is_action_pressed(prefix + "move_right"):
		x += 1.0
	if Input.is_action_pressed(prefix + "move_up"):
		y -= 1.0
	if Input.is_action_pressed(prefix + "move_down"):
		y += 1.0
	return Vector2(x, y).normalized()


func get_tile_position() -> Vector2i:
	return GameManager.light_grid.world_to_tile(global_position)


func is_in_correct_medium() -> bool:
	var tile := get_tile_position()
	var is_light := GameManager.light_grid.is_light_at(tile)
	if phantom_type == GameConstants.PhantomType.LIGHT:
		return is_light
	return not is_light


func _check_medium(delta: float) -> void:
	if is_in_correct_medium():
		tolerance_time = 0.0
		sprite.modulate = Color.WHITE
		return
	tolerance_time += delta
	_apply_tolerance_feedback()
	if tolerance_time >= GameConstants.TOLERANCE_MAX:
		_dissolve()


func _apply_tolerance_feedback() -> void:
	var t := tolerance_time
	if t < GameConstants.TOLERANCE_GRACE:
		sprite.modulate = Color(1, 1, 1, 1)
	elif t < GameConstants.TOLERANCE_WARNING:
		sprite.modulate = Color(1.2, 0.8, 0.8, 1)
	else:
		sprite.modulate = Color(1.6, 0.4, 0.4, 0.8)


func _dissolve() -> void:
	if is_dissolving:
		return
	is_dissolving = true
	dissolved.emit(phantom_type)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void:
		visible = false
		GameManager.on_phantom_dissolved(self)
	)


func reset_to(tile: Vector2i) -> void:
	tolerance_time = 0.0
	is_dissolving = false
	modulate = Color.WHITE
	visible = true
	global_position = GameManager.tmx.tile_to_world(tile)


func _update_placeholder_color() -> void:
	if phantom_type == GameConstants.PhantomType.SHADOW:
		sprite.color = Color(0.45, 0.48, 0.72, 1.0)
	else:
		sprite.color = Color(1.0, 0.96, 0.82, 1.0)
