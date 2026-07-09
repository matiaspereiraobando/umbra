extends Node2D
## Development playtest scene.
## Loads levels from JSON + Tiled map. Not included in release export.
## See docs/development.md for hotkeys.

@onready var debug_overlay: Node2D = $DebugOverlay
@onready var hud: Label = $UI/HUD

var _current_path: String = GameConstants.LEVEL_PATHS[0]
var _controls_swapped: bool = false
var _feedback_timer: float = 0.0
var _feedback_text: String = ""


func _ready() -> void:
	GameManager.level_complete.connect(_on_level_complete)
	GameManager.checkpoint_saved.connect(_on_checkpoint_saved)
	GameManager.interact_feedback.connect(_on_interact_feedback)
	_load_initial_level()
	_update_hud()


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			_feedback_text = ""
			_update_hud()


func _load_initial_level() -> void:
	GameManager.load_level(_current_path, self)
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_interact()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("debug_grid"):
		debug_overlay.show_grid = not debug_overlay.show_grid
		debug_overlay.queue_redraw()
	elif event.is_action_pressed("debug_markers"):
		debug_overlay.show_markers = not debug_overlay.show_markers
		debug_overlay.queue_redraw()
	elif event.is_action_pressed("reload_level"):
		GameManager.reload_current_level()
	elif event.is_action_pressed("restart_level"):
		GameManager.reload_current_level()
	elif event.is_action_pressed("checkpoint"):
		GameManager.save_checkpoint()
	elif event.is_action_pressed("swap_controls"):
		_controls_swapped = not _controls_swapped
		GameManager.set_controls_swapped(_controls_swapped)
	elif event.is_action_pressed("dev_level_1"):
		_switch_level(GameConstants.LEVEL_PATHS[0])
	elif event.is_action_pressed("dev_level_2"):
		_switch_level(GameConstants.LEVEL_PATHS[1])
	elif event.is_action_pressed("dev_level_3"):
		_switch_level(GameConstants.LEVEL_PATHS[2])
	elif event.is_action_pressed("dev_level_4"):
		_switch_level(GameConstants.LEVEL_PATHS[3])


func _try_interact() -> void:
	GameManager.try_interact_any()


func _switch_level(path: String) -> void:
	_current_path = path
	GameManager.load_level(path, self)
	_update_hud()


func _on_level_complete() -> void:
	_feedback_text = "[LEVEL COMPLETE] Frontier reached."
	_feedback_timer = 4.0
	_update_hud()


func _on_checkpoint_saved() -> void:
	_feedback_text = "[Checkpoint saved]"
	_feedback_timer = 2.0
	_update_hud()


func _on_interact_feedback(message: String) -> void:
	_feedback_text = message
	_feedback_timer = 2.0
	_update_hud()


func _update_hud() -> void:
	var feedback_line := _feedback_text if not _feedback_text.is_empty() else ""
	hud.text = """UMBRA dev  |  F1-F4 levels  L reload  G grid  H markers  R checkpoint  Q restart
WASD shadow  |  Arrows light  |  Space interact  |  Shift swap
Level: %s
%s""" % [
		GameManager.level_data.display_name if GameManager.level_data else "Loading...",
		feedback_line,
	]
