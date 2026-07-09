class_name TmxLoader
extends RefCounted
## Minimal Tiled .tmx parser for orthogonal maps.


class TmxMapData:
	var width: int = 0
	var height: int = 0
	var tile_width: int = GameConstants.TILE_SIZE
	var tile_height: int = GameConstants.TILE_SIZE
	var layers: Dictionary = {}
	var blocking_gids: Array[int] = [
		GameConstants.GID_WALL,
		GameConstants.GID_PEW,
		GameConstants.GID_FURNITURE,
	]

	func get_gid(layer_name: String, x: int, y: int) -> int:
		if not layers.has(layer_name):
			return 0
		if x < 0 or y < 0 or x >= width or y >= height:
			return 0
		var layer: PackedInt32Array = layers[layer_name]
		return layer[y * width + x]

	func is_blocking(x: int, y: int) -> bool:
		for layer_name in [GameConstants.LAYER_WALLS, GameConstants.LAYER_FURNITURE]:
			var gid := get_gid(layer_name, x, y)
			if gid in blocking_gids:
				return true
		return false

	func tile_to_world(tile: Vector2i) -> Vector2:
		return Vector2(
			tile.x * tile_width + tile_width * 0.5,
			tile.y * tile_height + tile_height * 0.5
		)


static func load(path: String) -> TmxMapData:
	var data := TmxMapData.new()
	var xml := XMLParser.new()
	var err := xml.open(path)
	if err != OK:
		push_error("TmxLoader: XML parse error %s (%d)" % [path, err])
		return data

	var current_layer := ""
	var in_data := false
	var csv_buffer := ""

	while true:
		err = xml.read()
		if err == ERR_FILE_EOF:
			break
		if err != OK:
			push_error("TmxLoader: XML read error in %s (%d)" % [path, err])
			break

		match xml.get_node_type():
			XMLParser.NODE_ELEMENT:
				var node_name := xml.get_node_name()
				if node_name == "map":
					for i in xml.get_attribute_count():
						match xml.get_attribute_name(i):
							"width":
								data.width = int(xml.get_attribute_value(i))
							"height":
								data.height = int(xml.get_attribute_value(i))
							"tilewidth":
								data.tile_width = int(xml.get_attribute_value(i))
							"tileheight":
								data.tile_height = int(xml.get_attribute_value(i))
				elif node_name == "layer":
					current_layer = _read_attribute(xml, "name")
					in_data = false
					csv_buffer = ""
				elif node_name == "data" and not current_layer.is_empty():
					in_data = true
					csv_buffer = ""
			XMLParser.NODE_TEXT:
				if in_data:
					csv_buffer += xml.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				if xml.get_node_name() == "data" and in_data:
					data.layers[current_layer] = _parse_csv_layer(csv_buffer, data.width, data.height)
					in_data = false
					csv_buffer = ""

	return data


static func _parse_csv_layer(csv_text: String, width: int, height: int) -> PackedInt32Array:
	var result := PackedInt32Array()
	result.resize(width * height)
	var parts := csv_text.split(",")
	var index := 0
	for part in parts:
		var trimmed := part.strip_edges()
		if trimmed.is_empty():
			continue
		if index < result.size():
			result[index] = int(trimmed)
		index += 1
	return result


static func _read_attribute(xml: XMLParser, attr_name: String, default_value: String = "") -> String:
	for i in xml.get_attribute_count():
		if xml.get_attribute_name(i) == attr_name:
			return xml.get_attribute_value(i)
	return default_value
