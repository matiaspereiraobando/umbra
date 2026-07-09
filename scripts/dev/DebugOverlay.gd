extends Node2D
## Dev-only debug overlay: light/shadow grid and entity markers.
## Toggle with G (grid) and H (markers).

@export var show_grid: bool = false
@export var show_markers: bool = false


func _ready() -> void:
	z_index = 100
	GameManager.light_grid.grid_recomputed.connect(queue_redraw)
	GameManager.level_loaded.connect(func(_id: String) -> void: queue_redraw())


func _draw() -> void:
	if GameManager.light_grid == null or GameManager.tmx == null:
		return
	var tile_size := GameConstants.TILE_SIZE
	if show_grid:
		for y in GameManager.light_grid.height:
			for x in GameManager.light_grid.width:
				var tile := Vector2i(x, y)
				var rect := Rect2(x * tile_size, y * tile_size, tile_size, tile_size)
				if GameManager.light_grid.is_blocking(tile):
					draw_rect(rect, GameConstants.COLOR_WALL_TILE, true)
				elif GameManager.light_grid.is_light_at(tile):
					draw_rect(rect, GameConstants.COLOR_LIGHT_TILE, true)
				else:
					draw_rect(rect, GameConstants.COLOR_SHADOW_TILE, true)
	if show_markers and GameManager.level_data:
		_draw_tile_marker(GameManager.level_data.get_spawn(GameConstants.PhantomType.SHADOW), GameConstants.COLOR_SPAWN_SHADOW, "Ss")
		_draw_tile_marker(GameManager.level_data.get_spawn(GameConstants.PhantomType.LIGHT), GameConstants.COLOR_SPAWN_LIGHT, "Sl")
		_draw_tile_marker(GameManager.level_data.get_frontier(GameConstants.PhantomType.SHADOW), GameConstants.COLOR_FRONTIER, "Fs")
		_draw_tile_marker(GameManager.level_data.get_frontier(GameConstants.PhantomType.LIGHT), GameConstants.COLOR_FRONTIER, "Fl")


func _draw_tile_marker(tile: Vector2i, color: Color, _label: String) -> void:
	var tile_size := GameConstants.TILE_SIZE
	var rect := Rect2(tile.x * tile_size + 2, tile.y * tile_size + 2, tile_size - 4, tile_size - 4)
	draw_rect(rect, color, false, 2.0)
