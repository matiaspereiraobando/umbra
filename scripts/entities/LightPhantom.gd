extends PhantomBase
class_name LightPhantom
## Light phantom — moves with arrow keys by default.

func _ready() -> void:
	phantom_type = GameConstants.PhantomType.LIGHT
	uses_wasd = false
	super._ready()
