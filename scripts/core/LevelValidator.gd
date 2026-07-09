class_name LevelValidator
extends RefCounted
## Validates level JSON and post-compute grid state.

class ValidationIssue:
	var severity: String
	var message: String
	var tile: Vector2i = Vector2i(-1, -1)

	func _init(p_severity: String, p_message: String, p_tile: Vector2i = Vector2i(-1, -1)) -> void:
		severity = p_severity
		message = p_message
		tile = p_tile


static func validate(level: LevelData, grid: LightGrid) -> Array:
	var issues: Array = []
	issues.append_array(_validate_json_structure(level))
	issues.append_array(_validate_frontier(level, grid))
	issues.append_array(_validate_spawns(level, grid))
	issues.append_array(_validate_lamp(level))
	issues.append_array(_validate_interactable_links(level))
	for issue in issues:
		var entry: ValidationIssue = issue
		var prefix := "ERROR" if entry.severity == "error" else "WARN"
		if entry.tile.x >= 0:
			push_warning("[%s] LevelValidator %s at (%d,%d): %s" % [prefix, level.id, entry.tile.x, entry.tile.y, entry.message])
		else:
			push_warning("[%s] LevelValidator %s: %s" % [prefix, level.id, entry.message])
	return issues


static func _validate_json_structure(level: LevelData) -> Array:
	var issues: Array = []
	if level.id.is_empty():
		issues.append(ValidationIssue.new("error", "Missing level id"))
	if not level.spawns.has("shadow") or not level.spawns.has("light"):
		issues.append(ValidationIssue.new("error", "Spawns must include shadow and light"))
	if not level.frontier.has("shadow") or not level.frontier.has("light"):
		issues.append(ValidationIssue.new("error", "Frontier must include shadow and light tiles"))
	return issues


static func _validate_frontier(level: LevelData, grid: LightGrid) -> Array:
	var issues: Array = []
	var shadow_tile := level.get_frontier(GameConstants.PhantomType.SHADOW)
	var light_tile := level.get_frontier(GameConstants.PhantomType.LIGHT)
	var delta: Vector2i = shadow_tile - light_tile
	var adjacent := (absi(delta.x) + absi(delta.y)) == 1
	if not adjacent:
		issues.append(ValidationIssue.new("error", "Frontier tiles must be orthogonally adjacent", shadow_tile))
	if grid.is_light_at(shadow_tile) == grid.is_light_at(light_tile):
		issues.append(ValidationIssue.new("error", "Frontier tiles must be opposite mediums (one light, one shadow)", shadow_tile))
	if grid.is_light_at(shadow_tile):
		issues.append(ValidationIssue.new("error", "Shadow frontier tile is in light", shadow_tile))
	if grid.is_shadow_at(light_tile):
		issues.append(ValidationIssue.new("error", "Light frontier tile is in shadow", light_tile))
	return issues


static func _validate_spawns(level: LevelData, grid: LightGrid) -> Array:
	var issues: Array = []
	var shadow_spawn := level.get_spawn(GameConstants.PhantomType.SHADOW)
	var light_spawn := level.get_spawn(GameConstants.PhantomType.LIGHT)
	if grid.is_light_at(shadow_spawn):
		issues.append(ValidationIssue.new("warning", "Shadow spawn is in light", shadow_spawn))
	if grid.is_shadow_at(light_spawn):
		issues.append(ValidationIssue.new("warning", "Light spawn is in shadow", light_spawn))
	if grid.is_blocking(shadow_spawn):
		issues.append(ValidationIssue.new("error", "Shadow spawn is inside blocking tile", shadow_spawn))
	if grid.is_blocking(light_spawn):
		issues.append(ValidationIssue.new("error", "Light spawn is inside blocking tile", light_spawn))
	if shadow_spawn == light_spawn:
		issues.append(ValidationIssue.new("error", "Spawns cannot share the same tile", shadow_spawn))
	return issues


static func _validate_lamp(level: LevelData) -> Array:
	var issues: Array = []
	var state: String = str(level.lamp.get("state", "extinguished"))
	var held_by = level.lamp.get("held_by", null)
	if state == "carried" and held_by == null:
		issues.append(ValidationIssue.new("error", "Carried lamp must specify held_by"))
	return issues


static func _validate_interactable_links(level: LevelData) -> Array:
	var issues: Array = []
	var known_ids: Dictionary = {}
	for entry in level.interactables:
		var id: String = str(entry.get("id", ""))
		if not id.is_empty():
			known_ids[id] = true
	for entry in level.interactables:
		for linked_id in entry.get("linked", []) as Array:
			if not known_ids.has(str(linked_id)):
				issues.append(ValidationIssue.new("warning", "Unknown linked id: %s" % str(linked_id)))
	return issues
