# Umbra — Architecture

This document describes the technical architecture of Umbra: how data flows from JSON/Tiled files into runtime systems, and where to extend each part.

**Engine:** Godot **4.7** (GL Compatibility). See `project.godot` → `config/features`.

## Design principles

1. **Data-driven levels** — Puzzle logic lives in `levels/*.json`, not hardcoded in scenes.
2. **Binary light grid** — Light and shadow are a tile bitmask, not engine lighting.
3. **Separation law enforced** — Frontier validation ensures phantoms never share a medium.
4. **Dev-first iteration** — `TestLevel` + debug overlay + hot reload are first-class tools.
5. **Jam scope** — No custom level editor; Tiled + JSON is the pipeline.

## High-level data flow

```
levels/level_XX.json ──────┐
                           ├──► LevelLoader ──► LevelData
maps/chapel_base.tmx ──────┘         │
                                     ▼
                              TmxLoader.TmxMapData
                                     │
                                     ▼
                              LightGrid.setup_from_tmx()
                                     │
              level lights + lamp ──► LightGrid.recompute()
                                     │
                                     ▼
                         is_light / is_shadow per tile
                                     │
                    ┌────────────────┴────────────────┐
                    ▼                                 ▼
            PhantomBase._check_medium()      LevelValidator.validate()
            VotiveLamp decay/sources         (frontier, spawns)
```

## Autoloads

| Name | Script | Role |
|---|---|---|
| `GameConstants` | `scripts/autoload/GameConstants.gd` | Enums, tuning values, paths |
| `GameManager` | `scripts/managers/GameManager.gd` | Level lifecycle, entities, light recompute, interact |

## Core modules (`scripts/core/`)

### `LevelData.gd`

Parsed representation of one JSON level file. Pure data — no scene tree access.

Key methods:
- `from_dict(data)` — construct from parsed JSON
- `get_spawn(phantom_type)` → `Vector2i`
- `get_frontier(phantom_type)` → `Vector2i`
- `get_color_grade()` → `Color`

### `LevelLoader.gd`

Static utilities for loading files.

- `load_json(path)` → `LevelData`
- `load_tmx(path)` → `TmxLoader.TmxMapData`
- `resolve_path(path)` — ensures `res://` prefix

### `TmxLoader.gd`

Minimal orthogonal `.tmx` parser (no external plugin). Reads CSV-encoded layers:

| Layer name | Purpose |
|---|---|
| `floor` | Visual only |
| `walls` | Blocking + visual |
| `furniture` | Blocking + visual |

GID mapping (see `GameConstants`):

| GID | Meaning |
|---|---|
| 1 | Floor (walkable) |
| 2 | Wall (blocks) |
| 3 | Pew (blocks) |
| 4 | Furniture (blocks) |

### `LightGrid.gd`

Binary grid over the chapel tilemap.

- `setup_from_tmx(tmx)` — size + blocking mask
- `recompute(sources)` — flood-fill from all active sources
- `is_light_at(tile)` / `is_shadow_at(tile)` / `is_blocking(tile)`
- `world_to_tile(world)` — phantom position → grid cell

**Light source dictionary format:**

```gdscript
{
  "type": "point",      # or "rect"
  "x": 10, "y": 3,
  "radius": 4,          # point only
  "width": 3, "height": 6,  # rect only
  "active": true,
}
```

Point lights use Manhattan BFS flood-fill blocked by walls/furniture.

### `LevelValidator.gd`

Runs after grid recompute. Returns `ValidationIssue` array and logs warnings.

Checks:
- Frontier tiles adjacent and opposite medium
- Spawn mediums match phantom type
- Lamp state consistency
- Interactable link IDs exist

## Entities (`scripts/entities/`)

### `PhantomBase.gd`

`CharacterBody2D` base for both phantoms.

- Movement from WASD or arrow keys (configurable per phantom)
- Tile blocking via `LightGrid.is_blocking`
- Tolerance timer in wrong medium → dissolve → `GameManager.on_phantom_dissolved`
- **No phantom-phantom collision** (layer/mask not paired between phantoms)

### `ShadowPhantom.gd` / `LightPhantom.gd`

Thin subclasses setting `phantom_type` and default input scheme.

### `VotiveLamp.gd`

State machine for the shared lamp.

| State | Light output | Carrier |
|---|---|---|
| `CARRIED` | Max radius at holder position | Light Phantom (lit) or Shadow (extinguished) |
| `PLACED` | Decaying radius at lamp position | — |
| `EXTINGUISHED` | None | Shadow can pick up |
| `INERT` | None | Shadow can pick up (ending) |

Signals: `picked_up`, `placed`, `extinguished`, `state_changed`

## Managers (`scripts/managers/`)

### `GameManager.gd`

Central orchestrator. Key public API:

| Method | Description |
|---|---|
| `load_level(path, root)` | Full level setup |
| `reload_current_level()` | Re-read JSON + tmx |
| `recompute_lights()` | Lamp + static sources → grid |
| `try_interact(phantom)` | Pick up / place / extinguish |
| `extinguish_light(id)` | Disable static source by ID |
| `save_checkpoint()` / `restore_checkpoint()` | Position + light state |
| `set_controls_swapped(bool)` | Accessibility control swap |

## Dev tools (`scripts/dev/`)

### `TestLevel.gd`

Root scene script. Handles dev hotkeys (F1–F4, L, G, H, R, Q).

### `DebugOverlay.gd`

`_draw()` overlay:
- Yellow tint = light tiles
- Blue tint = shadow tiles
- Gray = blocking
- Markers for spawns (Ss/Sl) and frontier (Fs/Fl)

## Scenes

| Scene | Purpose |
|---|---|
| `scenes/dev/TestLevel.tscn` | **Current main scene** — dev playtest |
| `scenes/entities/ShadowPhantom.tscn` | Shadow phantom prefab |
| `scenes/entities/LightPhantom.tscn` | Light phantom prefab |
| `scenes/entities/VotiveLamp.tscn` | Votive lamp prefab |

Future: `scenes/main/Game.tscn` for release (title → level select → ending).

## Tiled integration

```
maps/chapel_base.tmx       ← edit in Tiled (geometry)
maps/chapel_tileset.tsx    ← tile properties (blocks, kind)
maps/tiles/chapel_tiles.png
```

JSON coordinates **must match** Tiled tile indices (0-based column/row).

Regenerate map from script after layout changes:

```bash
python tools/generate_chapel_map.py
```

Or edit visually in Tiled and save — both produce compatible `.tmx` CSV layers.

## Extension points

| Feature | Where to add |
|---|---|
| New interactable type | JSON schema + `GameManager.try_interact` + scene prefab |
| New light source shape | `LightGrid._fill_*` + JSON `lights[]` type |
| New level | `levels/level_XX.json` + optional `GameConstants.LEVEL_PATHS` entry |
| Release game flow | `scenes/main/Game.tscn` replacing TestLevel as main scene |
| Audio | `assets/audio/` + phantom/lamp signal hooks |
| Ending script | `GameManager` on `level_complete` for `level_04` |

## Export notes

- **Dev scene** (`TestLevel`) is the current `run/main_scene` for jam development.
- For itch.io release: switch main scene to a production `Game.tscn`, exclude dev HUD from export.
- HTML5 export preset: **GL Compatibility** renderer (`renderer/rendering_method="gl_compatibility"` in `project.godot`). Required for browser builds on Godot 4.7.
