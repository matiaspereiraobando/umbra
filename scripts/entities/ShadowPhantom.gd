extends PhantomBase
class_name ShadowPhantom
## Shadow phantom — moves with WASD by default.

func _ready() -> void:
	phantom_type = GameConstants.PhantomType.SHADOW
	uses_wasd = true
	super._ready()
