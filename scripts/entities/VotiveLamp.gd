extends Node2D
class_name VotiveLamp
## Shared votive lamp: carried (max light), placed (decay), extinguished.

signal state_changed
signal picked_up(by_phantom: GameConstants.PhantomType)
signal placed(at_tile: Vector2i)
signal extinguished

var lamp_state: GameConstants.LampState = GameConstants.LampState.EXTINGUISHED
var held_by: GameConstants.PhantomType = GameConstants.PhantomType.LIGHT
var decay_radius: float = float(GameConstants.LAMP_MAX_RADIUS)
var _decay_timer: float = 0.0

@onready var sprite: ColorRect = $Sprite
@onready var flame: ColorRect = $Flame
@onready var halo: ColorRect = $Halo


func _ready() -> void:
	_update_visual()


func _process(delta: float) -> void:
	if lamp_state == GameConstants.LampState.PLACED:
		_decay_timer += delta
		while _decay_timer >= GameConstants.LAMP_DECAY_PER_SEC and decay_radius > 0.0:
			_decay_timer -= GameConstants.LAMP_DECAY_PER_SEC
			decay_radius -= 1.0
			state_changed.emit()
			GameManager.recompute_lights()
		if decay_radius <= 0.0:
			_set_state(GameConstants.LampState.EXTINGUISHED)
	if lamp_state == GameConstants.LampState.CARRIED and holder != null:
		global_position = holder.global_position + Vector2(0, -4)
		var holder_tile := GameManager.light_grid.world_to_tile(holder.global_position)
		if holder_tile != _last_holder_tile:
			_last_holder_tile = holder_tile
			GameManager.recompute_lights()


var holder: Node2D = null
var _last_holder_tile: Vector2i = Vector2i(-9999, -9999)


func initialize_from_dict(data: Dictionary) -> void:
	var state_name: String = str(data.get("state", "extinguished"))
	var held: Variant = data.get("held_by", null)
	match state_name:
		"carried":
			lamp_state = GameConstants.LampState.CARRIED
			decay_radius = float(GameConstants.LAMP_MAX_RADIUS)
			held_by = GameConstants.PhantomType.LIGHT if str(held) == "light" else GameConstants.PhantomType.SHADOW
		"placed":
			lamp_state = GameConstants.LampState.PLACED
			decay_radius = float(data.get("decay_radius", GameConstants.LAMP_MAX_RADIUS))
		"inert":
			lamp_state = GameConstants.LampState.INERT
			decay_radius = 0.0
		_:
			lamp_state = GameConstants.LampState.EXTINGUISHED
			decay_radius = 0.0
	_update_visual()


func can_be_picked_by(phantom: PhantomBase) -> bool:
	match lamp_state:
		GameConstants.LampState.CARRIED:
			return false
		GameConstants.LampState.PLACED:
			return phantom.phantom_type == GameConstants.PhantomType.LIGHT
		GameConstants.LampState.EXTINGUISHED, GameConstants.LampState.INERT:
			# Light re-lights; Shadow carries the dead lamp.
			return true
	return false


func try_pick_up(phantom: PhantomBase) -> bool:
	if not can_be_picked_by(phantom):
		return false
	if phantom.phantom_type == GameConstants.PhantomType.LIGHT:
		held_by = GameConstants.PhantomType.LIGHT
		decay_radius = float(GameConstants.LAMP_MAX_RADIUS)
		_set_state(GameConstants.LampState.CARRIED)
	else:
		held_by = GameConstants.PhantomType.SHADOW
		_set_state(GameConstants.LampState.CARRIED)
	holder = phantom
	_last_holder_tile = GameManager.light_grid.world_to_tile(holder.global_position)
	picked_up.emit(phantom.phantom_type)
	GameManager.recompute_lights()
	return true


func try_place(phantom: PhantomBase) -> bool:
	if lamp_state != GameConstants.LampState.CARRIED:
		return false
	if phantom.phantom_type != GameConstants.PhantomType.LIGHT:
		return false
	var tile := GameManager.light_grid.world_to_tile(global_position)
	if GameManager.light_grid.is_blocking(tile):
		return false
	holder = null
	decay_radius = float(GameConstants.LAMP_MAX_RADIUS)
	_decay_timer = 0.0
	_set_state(GameConstants.LampState.PLACED)
	global_position = GameManager.tmx.tile_to_world(tile)
	placed.emit(tile)
	GameManager.recompute_lights()
	return true


func get_light_sources() -> Array:
	if lamp_state == GameConstants.LampState.CARRIED and holder != null:
		if held_by != GameConstants.PhantomType.LIGHT:
			return []
		var tile := GameManager.light_grid.world_to_tile(holder.global_position)
		return [{
			"id": "votive_carried",
			"type": "point",
			"x": tile.x,
			"y": tile.y,
			"radius": GameConstants.LAMP_MAX_RADIUS,
			"active": true,
		}]
	if lamp_state == GameConstants.LampState.PLACED and decay_radius > 0.0:
		var tile := GameManager.light_grid.world_to_tile(global_position)
		return [{
			"id": "votive_placed",
			"type": "point",
			"x": tile.x,
			"y": tile.y,
			"radius": int(ceil(decay_radius)),
			"active": true,
		}]
	return []


func _set_state(new_state: GameConstants.LampState) -> void:
	lamp_state = new_state
	if new_state == GameConstants.LampState.EXTINGUISHED:
		decay_radius = 0.0
		extinguished.emit()
	_update_visual()
	state_changed.emit()


func _update_visual() -> void:
	var lit := false
	match lamp_state:
		GameConstants.LampState.CARRIED:
			lit = held_by == GameConstants.PhantomType.LIGHT
		GameConstants.LampState.PLACED:
			lit = true
	flame.visible = lit
	if halo:
		halo.visible = lit
	if lit:
		flame.color = Color(1.0, 0.75, 0.2, 1.0)
