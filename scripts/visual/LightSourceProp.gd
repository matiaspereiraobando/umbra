extends Node2D
class_name LightSourceProp
## Visible lamp / candle / window prop at a JSON light source position.

var source_id: String = ""
var _flame: ColorRect
var _body: ColorRect
var _is_lit: bool = true


func setup_from_entry(entry: Dictionary) -> void:
	source_id = str(entry.get("id", ""))
	_is_lit = bool(entry.get("lit", true))
	var tile := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
	position = Vector2(
		tile.x * GameConstants.TILE_SIZE + GameConstants.TILE_SIZE * 0.5,
		tile.y * GameConstants.TILE_SIZE + GameConstants.TILE_SIZE * 0.5
	)
	z_index = 4
	_build_visual(entry)


func set_lit(lit: bool) -> void:
	_is_lit = lit
	if _flame:
		_flame.visible = lit


func _build_visual(entry: Dictionary) -> void:
	var id: String = str(entry.get("id", ""))

	if "glass" in id:
		_build_stained_glass(entry)
	elif "hanging" in id:
		_build_hanging_lamp()
	elif "candle" in id or "altar" in id:
		_build_altar_candle()
	else:
		_build_altar_candle()


func _build_altar_candle() -> void:
	_body = _make_rect(-3, 0, 6, 8, Color(0.5, 0.42, 0.3))
	_flame = _make_rect(-2, -6, 4, 6, Color(1.0, 0.75, 0.2))
	add_child(_body)
	add_child(_flame)
	_flame.visible = _is_lit


func _build_hanging_lamp() -> void:
	var chain := _make_rect(-1, -14, 2, 10, Color(0.35, 0.35, 0.38))
	_body = _make_rect(-5, -4, 10, 6, Color(0.4, 0.35, 0.28))
	_flame = _make_rect(-2, -3, 4, 4, Color(1.0, 0.8, 0.35))
	add_child(chain)
	add_child(_body)
	add_child(_flame)
	_flame.visible = _is_lit


func _build_stained_glass(entry: Dictionary) -> void:
	var w: int = int(entry.get("width", 2))
	var h: int = int(entry.get("height", 4))
	var glass_key := "blue"
	if GameManager.level_data:
		glass_key = str(GameManager.level_data.visual.get("glass_color", "blue"))
	var tint: Color = GameConstants.GLASS_LIGHT_COLORS.get(glass_key, Color.CORNFLOWER_BLUE)
	tint.a = 0.85
	_body = _make_rect(-w * 8, -h * 8 + 8, w * 16, h * 16, tint.darkened(0.25))
	_flame = _make_rect(-w * 8 + 2, -h * 8 + 10, w * 16 - 4, h * 16 - 4, tint)
	_body.z_index = 0
	_flame.z_index = 1
	add_child(_body)
	add_child(_flame)
	_flame.visible = _is_lit


func _make_rect(x: float, y: float, w: float, h: float, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = Vector2(x, y)
	rect.size = Vector2(w, h)
	rect.color = color
	return rect
