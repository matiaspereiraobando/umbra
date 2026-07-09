# Umbra

**Umbra** is a browser puzzle game for the [Phantoms](https://itch.io/jam) game jam — two phantoms, one chapel, a dying votive lamp, and a reunion that can never quite happen.

| | |
|---|---|
| **Engine** | Godot 4.7 (GL Compatibility) |
| **Platform** | HTML5 / itch.io browser |
| **Perspective** | Top-down 2D pixel art |
| **Controls** | Bimanual — WASD (shadow) + Arrow keys (light) |

## Quick start

### Requirements

- [Godot 4.7](https://godotengine.org/download) (project targets `4.7` in `project.godot`; this is the tested version)
- [Tiled Map Editor](https://www.mapeditor.org/) (optional, for editing `maps/chapel_base.tmx`)
- Python 3.10+ (optional, for regenerating placeholder tiles/map)

### Run locally (development)

1. Clone the repository.
2. Install **Godot 4.7** and open the project folder (`project.godot`).
3. If Godot prompts to update project settings for 4.7, accept — `project.godot` should list `"4.7"` under `config/features`.
4. Press **F5** — the `TestLevel` dev scene runs by default.
5. Use **F1–F4** to switch levels, **G** to toggle the light grid overlay.

See **[docs/development.md](docs/development.md)** for the full dev workflow, hotkeys, and level design loop.

### Regenerate placeholder map assets

```bash
pip install pillow
python tools/generate_tiles.py
python tools/generate_chapel_map.py
```

## Repository layout

```
umbra/
├── project.godot          # Godot 4.7 project (config/features: "4.7", GL Compatibility)
├── docs/                  # Design & technical documentation
│   ├── umbra-gdd-en.md    # Game Design Document (authoritative)
│   ├── level-format.md    # JSON level schema
│   ├── architecture.md    # Code architecture
│   └── development.md     # Dev setup & workflow
├── levels/                # Puzzle definitions (JSON)
├── maps/                  # Tiled chapel geometry
│   ├── chapel_base.tmx
│   ├── chapel_tileset.tsx
│   └── tiles/
├── scenes/                # Godot scenes
│   ├── dev/TestLevel.tscn # Dev playtest scene (main for now)
│   └── entities/          # Phantom & lamp scenes
├── scripts/               # GDScript source
├── assets/                # Sprites, audio (placeholder stage)
└── tools/                 # Map/tile generation scripts
```

## Level design pipeline

| What | Where | Tool |
|---|---|---|
| Room shape (walls, pews) | `maps/chapel_base.tmx` | Tiled |
| Puzzle logic (spawns, lights, frontier) | `levels/level_XX.json` | Any text editor |
| Playtesting | `scenes/dev/TestLevel.tscn` | Godot (F5) |

**Typical iteration:** edit JSON → press `L` in-game to reload → press `G` to verify light/shadow grid → playtest. Under 30 seconds per tweak.

Full schema: **[docs/level-format.md](docs/level-format.md)**

## Controls (in-game)

| Key | Action |
|---|---|
| WASD | Move Shadow Phantom |
| Arrow keys | Move Light Phantom |
| Space | Interact (pick up / place lamp, blow out candle) |
| R | Save checkpoint |
| Q | Restart level |
| Shift | Swap control assignment |
| G | Toggle light/shadow debug grid |
| H | Toggle spawn/frontier markers |
| L | Hot-reload current level JSON |
| F1–F4 | Load levels 1–4 |

## Documentation index

| Document | Contents |
|---|---|
| [umbra-gdd-en.md](docs/umbra-gdd-en.md) | Full game design — mechanics, levels, art, audio, production plan |
| [level-format.md](docs/level-format.md) | JSON level schema and validation rules |
| [architecture.md](docs/architecture.md) | Code structure, data flow, class responsibilities |
| [development.md](docs/development.md) | Setup, Tiled workflow, debugging, export to itch.io |

## Current implementation status

### Done (scaffold)

- [x] Godot 4.7 project with pixel-perfect 480×270 viewport
- [x] JSON level loader + Tiled `.tmx` parser
- [x] Binary `LightGrid` (flood-fill, wall blocking)
- [x] Level validator (frontier, spawns, links)
- [x] Shadow / Light phantoms with tolerance dissolve
- [x] Votive lamp FSM (carried max light, placed decay, extinguish)
- [x] Extinguish static lights (while carrying lamp)
- [x] Frontier level completion check
- [x] Dev `TestLevel` scene with hot-reload and debug overlay
- [x] Tiled chapel base map + placeholder tileset
- [x] Level JSON stubs for all 4 levels + playground

### Next (jam days)

- [ ] Tune Level 1–4 coordinates against real chapel map
- [ ] Interactables (switches, pressure plates, doors)
- [ ] Checkpoint persistence (lamp state, extinguished lights)
- [ ] Level 4 scripted ending
- [ ] Art pass (replace placeholder ColorRects)
- [ ] Audio (ambient, SFX)
- [ ] HTML5 export + itch.io page

## License

TBD — jam submission.
