extends Node
## Central game state: level loading, light grid, phantoms, frontier completion.

signal level_loaded(level_id: String)
signal level_complete
signal checkpoint_saved

var current_level_path: String = ""
var level_data: LevelData
var tmx: TmxLoader.TmxMapData
var light_grid: LightGrid

var shadow_phantom: PhantomBase
var light_phantom: PhantomBase
var votive_lamp: VotiveLamp

var _active_lights: Array = []
var _controls_swapped: bool = false
var _level_root: Node2D = null
var _checkpoint: Dictionary = {}


func _ready() -> void:
	light_grid = LightGrid.new()


func load_level(path: String, root: Node2D) -> void:
	current_level_path = path
	_level_root = root
	_clear_level()
	level_data = LevelLoader.load_json(path)
	tmx = LevelLoader.load_tmx(level_data.tilemap_path)
	light_grid.setup_from_tmx(tmx)
	_spawn_tilemap_visuals(root)
	_spawn_entities(root)
	_active_lights = _build_static_light_sources()
	recompute_lights()
	LevelValidator.validate(level_data, light_grid)
	_apply_color_grade(root)
	level_loaded.emit(level_data.id)
	print("GameManager: loaded level '%s' from %s" % [level_data.display_name, path])


func reload_current_level() -> void:
	if current_level_path.is_empty() or _level_root == null:
		return
	load_level(current_level_path, _level_root)


func recompute_lights() -> void:
	var sources := _active_lights.duplicate()
	if votive_lamp:
		sources.append_array(votive_lamp.get_light_sources())
	light_grid.recompute(sources)
	_check_frontier()


func _build_static_light_sources() -> Array:
	var sources: Array = []
	for entry in level_data.lights:
		if not bool(entry.get("lit", true)):
			continue
		sources.append({
			"id": str(entry.get("id", "")),
			"type": str(entry.get("type", "point")),
			"x": int(entry.get("x", 0)),
			"y": int(entry.get("y", 0)),
			"radius": int(entry.get("radius", 2)),
			"width": int(entry.get("width", 1)),
			"height": int(entry.get("height", 1)),
			"active": true,
			"extinguishable": bool(entry.get("extinguishable", false)),
		})
	return sources


func extinguish_light(light_id: String) -> bool:
	for entry in _active_lights:
		if str(entry.get("id", "")) == light_id:
			entry["active"] = false
			# Also update level data for checkpoint consistency.
			for level_light in level_data.lights:
				if str(level_light.get("id", "")) == light_id:
					level_light["lit"] = false
			recompute_lights()
			return true
	return false


func try_interact(phantom: PhantomBase) -> void:
	if votive_lamp:
		if votive_lamp.global_position.distance_to(phantom.global_position) <= GameConstants.TILE_SIZE:
			if votive_lamp.lamp_state == GameConstants.LampState.CARRIED and phantom == votive_lamp.holder:
				if votive_lamp.try_place(phantom):
					return
			if votive_lamp.try_pick_up(phantom):
				return
	if phantom.phantom_type == GameConstants.PhantomType.LIGHT:
		_try_extinguish_nearby(phantom)


func _try_extinguish_nearby(phantom: PhantomBase) -> void:
	if votive_lamp == null or votive_lamp.lamp_state != GameConstants.LampState.CARRIED:
		return
	if votive_lamp.holder != phantom:
		return
	var phantom_tile := light_grid.world_to_tile(phantom.global_position)
	for entry in level_data.lights:
		if not bool(entry.get("extinguishable", false)):
			continue
		if not bool(entry.get("lit", true)):
			continue
		var light_tile := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		if phantom_tile.distance_to(light_tile) <= 1.5:
			extinguish_light(str(entry.get("id", "")))
			print("GameManager: extinguished %s" % str(entry.get("id", "")))


func _check_frontier() -> void:
	if shadow_phantom == null or light_phantom == null:
		return
	var shadow_tile := shadow_phantom.get_tile_position()
	var light_tile := light_phantom.get_tile_position()
	var goal_shadow := level_data.get_frontier(GameConstants.PhantomType.SHADOW)
	var goal_light := level_data.get_frontier(GameConstants.PhantomType.LIGHT)
	if shadow_tile == goal_shadow and light_tile == goal_light:
		level_complete.emit()
		print("GameManager: frontier reached — level complete!")


func on_phantom_dissolved(_phantom: PhantomBase) -> void:
	await get_tree().create_timer(1.0).timeout
	restore_checkpoint()


func save_checkpoint() -> void:
	_checkpoint = {
		"shadow_tile": shadow_phantom.get_tile_position() if shadow_phantom else Vector2i.ZERO,
		"light_tile": light_phantom.get_tile_position() if light_phantom else Vector2i.ZERO,
		"lights": level_data.lights.duplicate(true),
	}
	checkpoint_saved.emit()
	print("GameManager: checkpoint saved")


func restore_checkpoint() -> void:
	if _checkpoint.is_empty():
		reload_current_level()
		return
	if shadow_phantom:
		shadow_phantom.reset_to(_checkpoint.get("shadow_tile", level_data.get_spawn(GameConstants.PhantomType.SHADOW)))
	if light_phantom:
		light_phantom.reset_to(_checkpoint.get("light_tile", level_data.get_spawn(GameConstants.PhantomType.LIGHT)))
	if _checkpoint.has("lights"):
		level_data.lights = (_checkpoint.get("lights") as Array).duplicate(true)
		_active_lights = _build_static_light_sources()
	recompute_lights()


func set_controls_swapped(swapped: bool) -> void:
	_controls_swapped = swapped
	if shadow_phantom:
		shadow_phantom.uses_wasd = not swapped
	if light_phantom:
		light_phantom.uses_wasd = swapped


func _clear_level() -> void:
	for child in _level_root.get_children():
		if child.name != "CanvasModulate" and child.name != "DebugOverlay" and child.name != "UI":
			child.queue_free()
	shadow_phantom = null
	light_phantom = null
	votive_lamp = null


func _spawn_tilemap_visuals(root: Node2D) -> void:
	var tilemap_node := Node2D.new()
	tilemap_node.name = "TilemapVisuals"
	root.add_child(tilemap_node)
	for layer_name in [GameConstants.LAYER_FLOOR, GameConstants.LAYER_WALLS, GameConstants.LAYER_FURNITURE]:
		if not tmx.layers.has(layer_name):
			continue
		var layer := TileMapLayer.new()
		layer.name = layer_name
		layer.tile_set = _create_placeholder_tileset()
		layer.z_index = 0 if layer_name == GameConstants.LAYER_FLOOR else 1
		tilemap_node.add_child(layer)
		var gids: PackedInt32Array = tmx.layers[layer_name]
		for y in tmx.height:
			for x in tmx.width:
				var gid := gids[y * tmx.width + x]
				if gid > 0:
					layer.set_cell(Vector2i(x, y), 0, Vector2i(gid - 1, 0))


func _create_placeholder_tileset() -> TileSet:
	var tileset := TileSet.new()
	var atlas := TileSetAtlasSource.new()
	var image := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	var colors := [
		Color(0.25, 0.24, 0.22),  # floor
		Color(0.15, 0.15, 0.18),  # wall
		Color(0.35, 0.25, 0.15),  # pew
		Color(0.4, 0.35, 0.3),    # furniture
	]
	for i in colors.size():
		for px in 16:
			for py in 16:
				image.set_pixel(i * 16 + px, py, colors[i])
	var texture := ImageTexture.create_from_image(image)
	atlas.texture = texture
	atlas.texture_region_size = Vector2i(16, 16)
	for i in colors.size():
		atlas.create_tile(Vector2i(i, 0))
	tileset.add_source(atlas, 0)
	return tileset


func _spawn_entities(root: Node2D) -> void:
	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var shadow_scene: PackedScene = load("res://scenes/entities/ShadowPhantom.tscn")
	var light_scene: PackedScene = load("res://scenes/entities/LightPhantom.tscn")
	var lamp_scene: PackedScene = load("res://scenes/entities/VotiveLamp.tscn")

	shadow_phantom = shadow_scene.instantiate()
	light_phantom = light_scene.instantiate()
	votive_lamp = lamp_scene.instantiate()

	entities.add_child(shadow_phantom)
	entities.add_child(light_phantom)
	entities.add_child(votive_lamp)

	shadow_phantom.reset_to(level_data.get_spawn(GameConstants.PhantomType.SHADOW))
	light_phantom.reset_to(level_data.get_spawn(GameConstants.PhantomType.LIGHT))
	votive_lamp.initialize_from_dict(level_data.lamp)
	votive_lamp.global_position = tmx.tile_to_world(Vector2i(int(level_data.lamp.get("x", 0)), int(level_data.lamp.get("y", 0))))

	if level_data.lamp.get("state", "") == "carried":
		var held: String = str(level_data.lamp.get("held_by", "light"))
		votive_lamp.try_pick_up(light_phantom if held == "light" else shadow_phantom)


func _apply_color_grade(root: Node2D) -> void:
	var modulate := root.get_node_or_null("CanvasModulate")
	if modulate == null:
		modulate = CanvasModulate.new()
		modulate.name = "CanvasModulate"
		root.add_child(modulate)
	modulate.color = level_data.get_color_grade()
