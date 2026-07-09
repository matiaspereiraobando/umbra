extends Node
## Global constants and enums for Umbra.
## Autoloaded as GameConstants.

# Grid / display
const TILE_SIZE: int = 16
const INTERNAL_WIDTH: int = 480
const INTERNAL_HEIGHT: int = 270

# Lamp
const LAMP_MAX_RADIUS: int = 4
const LAMP_DECAY_PER_SEC: float = 1.0

# Tolerance (seconds in wrong medium before dissolve)
const TOLERANCE_GRACE: float = 0.5
const TOLERANCE_WARNING: float = 1.0
const TOLERANCE_DANGER: float = 1.5
const TOLERANCE_MAX: float = 1.5

# Movement
const PHANTOM_SPEED: float = 80.0

# Phantom types
enum PhantomType { SHADOW, LIGHT }

# Lamp states
enum LampState { CARRIED, PLACED, EXTINGUISHED, INERT }

# Light source kinds (from JSON)
enum LightSourceType { POINT, RECT }

# Level paths (dev)
const LEVEL_PATHS: Array[String] = [
	"res://levels/level_01.json",
	"res://levels/level_02.json",
	"res://levels/level_03.json",
	"res://levels/level_04.json",
]

const PLAYGROUND_PATH: String = "res://levels/playground.json"
const DEFAULT_MAP_PATH: String = "res://maps/chapel_base.tmx"

# Tiled layer names
const LAYER_FLOOR: String = "floor"
const LAYER_WALLS: String = "walls"
const LAYER_FURNITURE: String = "furniture"

# Collision tile GIDs (from chapel_tileset.tsx)
const GID_FLOOR: int = 1
const GID_WALL: int = 2
const GID_PEW: int = 3
const GID_FURNITURE: int = 4

# Debug colors
const COLOR_LIGHT_TILE: Color = Color(1.0, 0.95, 0.7, 0.35)
const COLOR_SHADOW_TILE: Color = Color(0.05, 0.05, 0.15, 0.45)
const COLOR_WALL_TILE: Color = Color(0.3, 0.3, 0.35, 0.6)
const COLOR_FRONTIER: Color = Color(0.9, 0.5, 1.0, 0.8)
const COLOR_SPAWN_SHADOW: Color = Color(0.2, 0.2, 0.5, 0.9)
const COLOR_SPAWN_LIGHT: Color = Color(1.0, 0.9, 0.5, 0.9)

# Stained-glass tints for floor light pools
const GLASS_LIGHT_COLORS: Dictionary = {
	"blue": Color(0.55, 0.68, 0.98, 0.42),
	"gold": Color(0.98, 0.82, 0.45, 0.4),
	"red": Color(0.95, 0.45, 0.42, 0.38),
	"rose": Color(1.0, 0.88, 0.82, 0.45),
}

const SHADOW_FLOOR_TINT: Color = Color(0.04, 0.04, 0.1, 0.5)
const CANDLE_LIGHT_COLOR: Color = Color(1.0, 0.85, 0.5, 0.38)
const VOTIVE_LIGHT_COLOR: Color = Color(1.0, 0.78, 0.35, 0.4)
