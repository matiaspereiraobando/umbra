class_name LevelData
extends RefCounted
## Parsed level definition from JSON.
## See docs/level-format.md for schema.

var id: String = ""
var display_name: String = ""
var tilemap_path: String = "res://maps/chapel_base.tmx"

var visual: Dictionary = {}
var spawns: Dictionary = {}
var frontier: Dictionary = {}
var lamp: Dictionary = {}
var lights: Array = []
var interactables: Array = []
var checkpoints: Array = []


static func from_dict(data: Dictionary) -> LevelData:
	var level := LevelData.new()
	level.id = str(data.get("id", ""))
	level.display_name = str(data.get("name", level.id))
	level.tilemap_path = str(data.get("tilemap", "res://maps/chapel_base.tmx"))
	level.visual = data.get("visual", {}) as Dictionary
	level.spawns = data.get("spawns", {}) as Dictionary
	level.frontier = data.get("frontier", {}) as Dictionary
	level.lamp = data.get("lamp", {}) as Dictionary
	level.lights = data.get("lights", []) as Array
	level.interactables = data.get("interactables", []) as Array
	level.checkpoints = data.get("checkpoints", []) as Array
	return level


func get_spawn(phantom_type: int) -> Vector2i:
	var key := "shadow" if phantom_type == GameConstants.PhantomType.SHADOW else "light"
	var pos: Dictionary = spawns.get(key, {}) as Dictionary
	return Vector2i(int(pos.get("x", 0)), int(pos.get("y", 0)))


func get_frontier(phantom_type: int) -> Vector2i:
	var key := "shadow" if phantom_type == GameConstants.PhantomType.SHADOW else "light"
	var pos: Dictionary = frontier.get(key, {}) as Dictionary
	return Vector2i(int(pos.get("x", 0)), int(pos.get("y", 0)))


func get_color_grade() -> Color:
	## CanvasModulate multiplies the scene — keep values bright enough to see gameplay.
	var hex: String = str(visual.get("color_grade", "#d8dce8"))
	var tint := Color.from_string(hex, Color("#d8dce8"))
	return Color(
		maxf(tint.r, 0.72),
		maxf(tint.g, 0.72),
		maxf(tint.b, 0.78),
		1.0
	)
