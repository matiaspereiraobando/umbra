extends Node2D
## Development playtest scene.
## Loads levels from JSON + Tiled map. Not included in release export.
## See docs/development.md for hotkeys.

@onready var debug_overlay: Node2D = $DebugOverlay
@onready var hud: Label = $UI/HUD

var _current_path: String = GameConstants.LEVEL_PATHS[0]
var _controls_swapped: bool = false


func _ready() -> void:
	GameManager.level_complete.connect(_on_level_complete)
	GameManager.checkpoint_saved.connect(_on_checkpoint_saved)
	_load_initial_level()
	_update_hud()


func _load_initial_level() -> void:
	GameManager.load_level(_current_path, self)
	_update_hud()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_grid"):
		debug_overlay.show_grid = not debug_overlay.show_grid
		debug_overlay.queue_redraw()
	if event.is_action_pressed("debug_markers"):
		debug_overlay.show_markers = not debug_overlay.show_markers
		debug_overlay.queue_redraw()
	if event.is_action_pressed("reload_level"):
		GameManager.reload_current_level()
	if event.is_action_pressed("restart_level"):
		GameManager.reload_current_level()
	if event.is_action_pressed("checkpoint"):
		GameManager.save_checkpoint()
	if event.is_action_pressed("swap_controls"):
		_controls_swapped = not _controls_swapped
		GameManager.set_controls_swapped(_controls_swapped)
	if event.is_action_pressed("interact"):
		if GameManager.shadow_phantom:
			GameManager.try_interact(GameManager.shadow_phantom)
		if GameManager.light_phantom:
			GameManager.try_interact(GameManager.light_phantom)
	if event.is_action_pressed("dev_level_1"):
		_switch_level(GameConstants.LEVEL_PATHS[0])
	elif event.is_action_pressed("dev_level_2"):
		_switch_level(GameConstants.LEVEL_PATHS[1])
	elif event.is_action_pressed("dev_level_3"):
		_switch_level(GameConstants.LEVEL_PATHS[2])
	elif event.is_action_pressed("dev_level_4"):
		_switch_level(GameConstants.LEVEL_PATHS[3])


func _switch_level(path: String) -> void:
	_current_path = path
	GameManager.load_level(path, self)
	_update_hud()


func _on_level_complete() -> void:
	hud.text += "\n[LEVEL COMPLETE] Frontier reached."


func _on_checkpoint_saved() -> void:
	hud.text += "\n[Checkpoint saved]"


func _update_hud() -> void:
	hud.text = """UMBRA — TestLevel (dev)
F1-F4: levels | L: reload | Q: restart
G: light grid | H: markers | R: checkpoint
WASD: shadow | Arrows: light | Space: interact
Shift: swap controls
Level: %s""" % GameManager.level_data.display_name if GameManager.level_data else "Loading..."
