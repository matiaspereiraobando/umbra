class_name LightGrid
extends RefCounted
## Binary light/shadow grid computed from all active light sources.
## Walls and furniture block light propagation (puzzle "shadow casting").
##
## This is intentional: gameplay uses this grid, NOT Godot Light2D shadows.
## When any source moves, toggles, or decays, GameManager.recompute_lights() rebuilds the grid.

signal grid_recomputed

var width: int = 0
var height: int = 0
var _is_light: PackedByteArray = PackedByteArray()
var _is_blocking: PackedByteArray = PackedByteArray()
var _tmx: TmxLoader.TmxMapData


func setup_from_tmx(tmx: TmxLoader.TmxMapData) -> void:
	_tmx = tmx
	width = tmx.width
	height = tmx.height
	_is_light = PackedByteArray()
	_is_light.resize(width * height)
	_is_blocking = PackedByteArray()
	_is_blocking.resize(width * height)
	_build_blocking_mask()


func _build_blocking_mask() -> void:
	for y in height:
		for x in width:
			var idx := _index(x, y)
			_is_blocking[idx] = 1 if _tmx.is_blocking(x, y) else 0


func clear_lights() -> void:
	_is_light.fill(0)


func recompute(sources: Array) -> void:
	clear_lights()
	for source in sources:
		if not (source as Dictionary).get("active", true):
			continue
		var kind: String = str(source.get("type", "point"))
		if kind == "rect":
			_fill_rect(source)
		else:
			_fill_point(source)
	grid_recomputed.emit()


func is_light_at(tile: Vector2i) -> bool:
	if not _in_bounds(tile):
		return false
	return _is_light[_index(tile.x, tile.y)] == 1


func is_shadow_at(tile: Vector2i) -> bool:
	return not is_light_at(tile)


func is_blocking(tile: Vector2i) -> bool:
	if not _in_bounds(tile):
		return true
	return _is_blocking[_index(tile.x, tile.y)] == 1


func get_medium(tile: Vector2i) -> String:
	return "light" if is_light_at(tile) else "shadow"


func world_to_tile(world: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(world.x / GameConstants.TILE_SIZE)),
		int(floor(world.y / GameConstants.TILE_SIZE))
	)


func _fill_point(source: Dictionary) -> void:
	var center := Vector2i(int(source.get("x", 0)), int(source.get("y", 0)))
	var radius: int = int(source.get("radius", GameConstants.LAMP_MAX_RADIUS))
	var radius_bonus: int = int(source.get("radius_bonus", 0))
	radius += radius_bonus
	_flood_fill(center, radius)


func _fill_rect(source: Dictionary) -> void:
	var origin := Vector2i(int(source.get("x", 0)), int(source.get("y", 0)))
	var rect_w: int = int(source.get("width", 1))
	var rect_h: int = int(source.get("height", 1))
	for y in range(origin.y, origin.y + rect_h):
		for x in range(origin.x, origin.x + rect_w):
			_set_light(Vector2i(x, y))


func _flood_fill(origin: Vector2i, max_radius: int) -> void:
	if not _in_bounds(origin):
		return
	var queue: Array[Vector2i] = [origin]
	var visited: Dictionary = {origin: 0}

	while not queue.is_empty():
		var tile: Vector2i = queue.pop_front()
		var dist: int = visited[tile]
		_set_light(tile)
		if dist >= max_radius:
			continue
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = tile + offset
			if not _in_bounds(next):
				continue
			if visited.has(next):
				continue
			if _is_blocking[_index(next.x, next.y)] == 1:
				continue
			visited[next] = dist + 1
			queue.append(next)


func _set_light(tile: Vector2i) -> void:
	if _in_bounds(tile):
		_is_light[_index(tile.x, tile.y)] = 1


func _in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < width and tile.y < height


func _index(x: int, y: int) -> int:
	return y * width + x
