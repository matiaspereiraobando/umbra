extends Node2D
class_name LightVisuals
## Always-visible floor lighting: warm pools where the grid is lit,
## cool shadow tint everywhere else. Furniture/walls drawn above hide blocked areas.

var _glass_key: String = "blue"


func _ready() -> void:
	z_index = 1
	GameManager.light_grid.grid_recomputed.connect(queue_redraw)
	GameManager.level_loaded.connect(_on_level_loaded)


func _on_level_loaded(_level_id: String) -> void:
	if GameManager.level_data:
		_glass_key = str(GameManager.level_data.visual.get("glass_color", "blue"))
	queue_redraw()


func _draw() -> void:
	if GameManager.light_grid == null:
		return
	var grid := GameManager.light_grid
	var tile_size := GameConstants.TILE_SIZE
	var glass_tint: Color = GameConstants.GLASS_LIGHT_COLORS.get(_glass_key, GameConstants.GLASS_LIGHT_COLORS["blue"])

	for y in grid.height:
		for x in grid.width:
			var tile := Vector2i(x, y)
			if grid.is_blocking(tile):
				continue
			var rect := Rect2(x * tile_size, y * tile_size, tile_size, tile_size)
			if grid.is_light_at(tile):
				var pool_color := _color_for_light_tile(tile, glass_tint)
				draw_rect(rect, pool_color, true)
			else:
				draw_rect(rect, GameConstants.SHADOW_FLOOR_TINT, true)

	_draw_source_halos()
	# Votive lamp pool tint follows the carried/placed lamp via the grid.


func _color_for_light_tile(tile: Vector2i, glass_default: Color) -> Color:
	# Votive / candle tiles get warmer tint; glass rects keep stained-glass color.
	if _tile_has_source_type(tile, "glass"):
		return glass_default
	if _tile_has_source_type(tile, "altar") or _tile_has_source_type(tile, "hanging"):
		return GameConstants.CANDLE_LIGHT_COLOR
	if _tile_has_source_type(tile, "votive"):
		return GameConstants.VOTIVE_LIGHT_COLOR
	return glass_default


func _tile_has_source_type(tile: Vector2i, kind: String) -> bool:
	if GameManager.level_data == null:
		return false
	for entry in GameManager.level_data.lights:
		if not bool(entry.get("lit", true)):
			continue
		var id: String = str(entry.get("id", ""))
		var sx: int = int(entry.get("x", 0))
		var sy: int = int(entry.get("y", 0))
		match kind:
			"glass":
				if "glass" in id and str(entry.get("type")) == "rect":
					var w: int = int(entry.get("width", 1))
					var h: int = int(entry.get("height", 1))
					if tile.x >= sx and tile.x < sx + w and tile.y >= sy and tile.y < sy + h:
						return true
			"altar", "hanging":
				if kind in id or (kind == "altar" and "candle" in id):
					var radius: int = int(entry.get("radius", 2))
					if tile.distance_to(Vector2i(sx, sy)) <= radius:
						return true
	return false


func _draw_source_halos() -> void:
	var tile_size := GameConstants.TILE_SIZE
	for entry in GameManager.get_active_light_sources():
		var id: String = str(entry.get("id", ""))
		if id.begins_with("frontier"):
			continue
		var center := Vector2(
			int(entry.get("x", 0)) * tile_size + tile_size * 0.5,
			int(entry.get("y", 0)) * tile_size + tile_size * 0.5
		)
		var radius_px: float
		if str(entry.get("type")) == "rect":
			radius_px = float(max(int(entry.get("width", 1)), int(entry.get("height", 1)))) * tile_size * 0.45
		else:
			radius_px = float(int(entry.get("radius", 2)) + 0.5) * tile_size
		var halo := Color(1.0, 0.92, 0.7, 0.12)
		if "glass" in id:
			halo = GameConstants.GLASS_LIGHT_COLORS.get(_glass_key, halo)
			halo.a = 0.15
		elif "votive" in id:
			halo = GameConstants.VOTIVE_LIGHT_COLOR
			halo.a = 0.2
		draw_circle(center, radius_px, halo)
