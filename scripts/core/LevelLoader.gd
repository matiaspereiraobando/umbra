class_name LevelLoader
extends RefCounted
## Loads JSON level definitions and Tiled maps.
## Produces LevelData + TmxMapData for GameManager to instantiate.

static func resolve_path(path: String) -> String:
	if path.begins_with("res://"):
		return path
	return "res://" + path.lstrip("/")


static func load_json(path: String) -> LevelData:
	var file := FileAccess.open(resolve_path(path), FileAccess.READ)
	if file == null:
		push_error("LevelLoader: cannot open JSON %s" % path)
		return LevelData.new()
	var text := file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("LevelLoader: invalid JSON in %s" % path)
		return LevelData.new()
	return LevelData.from_dict(parsed as Dictionary)


static func load_tmx(path: String) -> TmxLoader.TmxMapData:
	return TmxLoader.load(resolve_path(path))


static func build_light_sources(level: LevelData, lamp_state: Dictionary = {}) -> Array:
	var sources: Array = []
	for entry in level.lights:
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
	if not lamp_state.is_empty():
		sources.append_array(lamp_state.get("sources", []))
	return sources
