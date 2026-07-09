# Umbra — Level Data Format

Levels are defined by **JSON files** in `levels/`. Static chapel geometry can optionally come from a shared Tiled map (`maps/chapel_base.tmx`); puzzle elements always live in JSON.

## File layout

```
levels/
  level_01.json      # First Light
  level_02.json      # The Darkening
  level_03.json      # The Two Seals
  level_04.json      # The Reunion
maps/
  chapel_base.tmx    # Optional — shared walls/pews/floor (Tiled)
```

## Coordinate system

- Origin: top-left of chapel interior
- Unit: **tiles** (16×16 px)
- Chapel map size: **30×17 tiles** (480×272 px) — matches internal viewport width
- Positions use tile centers: `{ "x": 5, "y": 8 }` = column 5, row 8

## Schema

```json
{
  "id": "level_01",
  "name": "First Light",
  "tilemap": "res://maps/chapel_base.tmx",

  "visual": {
    "glass_color": "blue",
    "color_grade": "#1a2a4a"
  },

  "spawns": {
    "shadow": { "x": 3, "y": 6 },
    "light":  { "x": 14, "y": 6 }
  },

  "frontier": {
    "shadow": { "x": 8, "y": 10 },
    "light":  { "x": 9, "y": 10 }
  },

  "lamp": {
    "x": 10,
    "y": 10,
    "state": "extinguished",
    "held_by": null
  },

  "lights": [
    {
      "id": "altar_candle",
      "type": "point",
      "x": 10,
      "y": 2,
      "radius": 3,
      "extinguishable": true,
      "lit": true
    },
    {
      "id": "glass_east",
      "type": "rect",
      "x": 15,
      "y": 4,
      "width": 4,
      "height": 6,
      "extinguishable": false,
      "lit": true
    }
  ],

  "interactables": [
    {
      "type": "door",
      "id": "sacristy_door",
      "x": 10,
      "y": 3,
      "linked": ["shadow_seal", "light_seal"],
      "open": false
    },
    {
      "type": "switch",
      "id": "shadow_seal",
      "x": 3,
      "y": 3,
      "phantom": "shadow",
      "latched": false
    },
    {
      "type": "pressure_plate",
      "id": "grate_plate",
      "x": 8,
      "y": 14,
      "phantom": "shadow",
      "linked": ["east_grate"]
    }
  ],

  "checkpoints": [
    { "id": "lamp_pickup", "trigger": "lamp_picked_up" }
  ]
}
```

## Field reference

### Root

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | string | yes | Unique level ID |
| `name` | string | yes | Display name |
| `tilemap` | string | no | Path to Tiled map; omit to use Godot TileMap scene |
| `visual` | object | yes | Color grade and glass tint |
| `spawns` | object | yes | Phantom start positions |
| `frontier` | object | yes | Goal tile pair (must be adjacent, opposite medium) |
| `lamp` | object | yes | Votive lamp initial state |
| `lights` | array | yes | All light sources |
| `interactables` | array | no | Switches, doors, plates, bells |
| `checkpoints` | array | no | Named milestone triggers |

### `visual`

| Field | Values |
|---|---|
| `glass_color` | `blue`, `gold`, `red`, `rose` |
| `color_grade` | Hex color for `CanvasModulate` |

### `lamp`

| Field | Values |
|---|---|
| `state` | `carried`, `placed`, `extinguished`, `inert` |
| `held_by` | `light`, `shadow`, or `null` |
| `decay_radius` | 1–4, only when `state` is `placed` |

### `lights[]`

| Field | Type | Description |
|---|---|---|
| `id` | string | Unique within level |
| `type` | `point` or `rect` | Circular vs rectangular flood |
| `radius` | number | For `point` lights (tiles) |
| `width`, `height` | number | For `rect` lights (tiles) |
| `extinguishable` | bool | Can Light Phantom blow it out? |
| `lit` | bool | Starts illuminated? |

### `interactables[]`

| `type` | Extra fields |
|---|---|
| `switch` | `phantom`: `light` or `shadow`, `latched`: bool |
| `pressure_plate` | `phantom`, `linked`: array of IDs |
| `door` | `linked`: switch IDs, `open`: bool |
| `bell` | `used`: bool |
| `grate` | `open`: bool, linked to pressure plate |

## Validation (run on load)

The `LevelLoader` should emit warnings/errors for:

1. Frontier tiles are not orthogonally adjacent
2. Frontier tiles have the same medium (both light or both shadow) after grid compute
3. Spawn tile medium does not match phantom type
4. Lamp starts in an invalid state (e.g. `carried` with no `held_by`)
5. Unknown `linked` IDs in interactables

In dev builds, validation failures print to console and highlight tiles in the debug overlay.

## Workflow for designing a level

1. Open `levels/level_XX.json` in your editor
2. Adjust spawn coordinates, light positions, frontier pair
3. Run `TestLevel` scene in Godot (or press `L` to hot-reload)
4. Press `G` to see light/shadow grid — verify separation law
5. Playtest with both phantoms
6. Repeat — typical iteration cycle is **under 30 seconds**

### Tips

- Place frontier pair first — design the puzzle backward from the goal
- Use `G` overlay to confirm shadow corridors are continuous before playtesting movement
- Keep a `levels/playground.json` for wild experiments without breaking real levels
- Comment JSON with `"_note"` fields (loader ignores keys starting with `_`)

## Tiled integration (optional)

If using Tiled for the chapel base map:

1. Create `chapel_base.tmx` with layers: `floor`, `walls`, `furniture`
2. Object layer `markers` is **not** used — all puzzle objects stay in JSON
3. JSON coordinates must match Tiled tile coordinates
4. Godot 4.7 loads `.tmx` layers via the built-in `TmxLoader` GDScript parser (no plugin required). You can also paint collision in Tiled and re-export.

This gives visual room layout in Tiled and fast puzzle iteration in JSON — best of both worlds without a custom editor.
