# Umbra — Development Guide

Step-by-step guide for setting up, running, designing levels, and shipping to itch.io.

---

## 1. Environment setup

### Install Godot

1. Download **Godot 4.7** (Standard or .NET) from [godotengine.org](https://godotengine.org/download).
2. Open Godot → **Import** → select `project.godot` in this repository.
3. First open will import assets and generate `.godot/` (gitignored).
4. Godot may update `project.godot` to match the editor version — this is expected. The project pins **`4.7`** under `config/features`.

> **Engine version:** Umbra is developed and tested on **Godot 4.7** with the **GL Compatibility** renderer. Older 4.x editors may open the project, but use 4.7 to avoid compatibility prompts and API mismatches.

### Install Tiled (recommended)

1. Download from [mapeditor.org](https://www.mapeditor.org/).
2. Open `maps/chapel_base.tmx` to edit chapel geometry.
3. Keep layer names exactly: `floor`, `walls`, `furniture`.

### Optional: Python tools

```bash
pip install pillow
```

Used by `tools/generate_tiles.py` and `tools/generate_chapel_map.py` to regenerate placeholder art.

---

## 2. Running the game

### From Godot editor

1. Open project.
2. Main scene is `scenes/dev/TestLevel.tscn` (set in `project.godot`).
3. Press **F5** (Run Project) or **F6** (Run Current Scene).

### Dev hotkeys

| Key | Action |
|---|---|
| **F1** | Load `levels/level_01.json` |
| **F2** | Load `levels/level_02.json` |
| **F3** | Load `levels/level_03.json` |
| **F4** | Load `levels/level_04.json` |
| **L** | Hot-reload current level JSON (same file, re-read from disk) |
| **Q** | Restart level |
| **R** | Save checkpoint |
| **G** | Toggle light/shadow grid overlay |
| **H** | Toggle spawn + frontier markers |
| **Shift** | Swap WASD ↔ phantom assignment |

### Gameplay controls

| Key | Action |
|---|---|
| **WASD** | Shadow Phantom |
| **Arrow keys** | Light Phantom |
| **Space** | Interact |

---

## 3. Level design workflow

### Overview

```
Tiled (geometry)  +  JSON (puzzle)  +  TestLevel (playtest)
```

### Step-by-step: create or edit a level

#### A. Edit chapel geometry (infrequent)

1. Open `maps/chapel_base.tmx` in Tiled.
2. Paint on layers:
   - `floor` — walkable stone (GID 1)
   - `walls` — perimeter, blocking (GID 2)
   - `furniture` — pews, altar, confessional (GID 3–4)
3. Save. Godot reads the updated `.tmx` on next level load / `L` reload.

**Tile GIDs** (from `chapel_tileset.tsx`):

| GID | Tile | Blocks movement |
|---|---|---|
| 1 | Floor | No |
| 2 | Wall | Yes |
| 3 | Pew | Yes |
| 4 | Furniture | Yes |

#### B. Edit puzzle logic (frequent)

1. Open `levels/level_XX.json` in VS Code / Cursor / any editor.
2. Adjust:
   - `spawns.shadow` / `spawns.light` — start tiles
   - `frontier.shadow` / `frontier.light` — goal tiles (must be adjacent, opposite medium)
   - `lights[]` — static light sources
   - `lamp` — votive initial state
   - `interactables[]` — switches, doors, plates
3. Save file.
4. In running game, press **L** to reload.
5. Press **G** to verify light/shadow grid.
6. Playtest with both phantoms.

#### C. Use playground for experiments

Copy ideas to `levels/playground.json` first. Load it by temporarily changing `TestLevel.gd` `_current_path` or adding an F5 hotkey.

### Frontier design rules

The **separation law** requires:

1. `frontier.shadow` tile must be in **shadow** (after grid compute).
2. `frontier.light` tile must be in **light**.
3. Tiles must be **orthogonally adjacent** (not diagonal).
4. Design paths so phantoms arrive at their frontier tiles simultaneously.

**Workflow tip:** Place frontier pair first, then design paths backward.

### Validation output

On level load, `LevelValidator` prints warnings to Godot **Output** panel:

```
WARN LevelValidator level_01 at (8,10): Shadow frontier tile is in light
```

Fix coordinates or light sources until validation is clean.

---

## 4. Lamp mechanics (implementation reference)

| Player action | Result |
|---|---|
| Light Phantom picks up placed/decaying lamp | Carried, max radius restored |
| Light Phantom places carried lamp | Placed, decay starts at radius 4 |
| Light Phantom picks up extinguished lamp | Carried, re-lit at max radius |
| Shadow Phantom picks up extinguished lamp | Carried, no light |
| Lamp decay reaches 0 while placed | Extinguished on ground |
| Light Phantom blows out static light (`Space`) | Requires carrying lit lamp; source removed from grid |

---

## 5. Debugging

### Light grid looks wrong

1. Press **G** — visualize grid.
2. Check `lights[]` in JSON: positions, radius, `lit: true/false`.
3. Check if lamp is carried (light follows Light Phantom) or placed (decaying).
4. Remember walls/pews **block** light flood-fill.

### Phantoms dissolve unexpectedly

1. Press **G** — phantom is standing in wrong medium.
2. Light Phantom in shadow without carried lamp → dissolve.
3. Shadow Phantom in light → tolerance then dissolve.

### Level won't complete

1. Press **H** — see frontier markers (magenta outlines).
2. Both phantoms must stand **exactly** on their frontier tiles.
3. Validator must confirm opposite mediums.

### JSON changes not appearing

- Press **L** in-game (hot reload).
- Or restart scene (F6).

---

## 6. Project structure for new contributors

| I want to… | Edit this |
|---|---|
| Change movement speed | `GameConstants.PHANTOM_SPEED` |
| Change lamp decay rate | `GameConstants.LAMP_DECAY_PER_SEC` |
| Change tolerance window | `GameConstants.TOLERANCE_MAX` |
| Add a level | `levels/level_XX.json` + `GameConstants.LEVEL_PATHS` |
| Change chapel layout | `maps/chapel_base.tmx` |
| Change placeholder tiles | `tools/generate_tiles.py` → run script |
| Add a new interactable | See `docs/architecture.md` extension points |

---

## 7. Export to itch.io (HTML5)

### Create export preset (once)

1. Godot 4.7 → **Project → Export**.
2. Add **Web** preset.
3. Export path: `build/web/index.html`
4. Ensure renderer is **GL Compatibility** (matches `project.godot`).
5. Options: consider `Canvas` resize policy for itch embed.

### Build

1. **Project → Export → Export Project**.
2. Output to `build/web/`.

### itch.io upload

1. Create new project on itch.io.
2. Upload **zip of `build/web/` contents** (or use itch HTML embed).
3. Check **"This file will be played in the browser"**.
4. Add **click-to-focus** instructions on the page (keyboard capture in iframe).

### Release vs dev

Before shipping, change `run/main_scene` in `project.godot` from `TestLevel.tscn` to a production `Game.tscn` with title screen and no debug HUD.

---

## 8. Git workflow

```bash
# Clone
git clone git@github.com:<user>/umbra.git
cd umbra

# After editing levels
git add levels/level_01.json
git commit -m "level: tune level 01 frontier coordinates"

# After editing Tiled map
git add maps/chapel_base.tmx
git commit -m "map: widen west shadow aisle"
```

Keep JSON and `.tmx` changes in separate commits when possible — easier to review puzzle vs geometry changes.

---

## 9. Troubleshooting

| Problem | Solution |
|---|---|
| Godot won't open project | Use **Godot 4.7**, not Godot 3.x. Check `config/features` includes `"4.7"` in `project.godot` |
| Godot asks to convert the project | Safe to confirm when opening in 4.7 — commit `project.godot` changes so the team stays in sync |
| `.tmx` not loading | Path must be `res://maps/chapel_base.tmx` in JSON |
| Black screen on run | Check Output panel for script errors |
| Phantoms pass through walls | `walls`/`furniture` layers must have blocking GIDs |
| Tiled shows wrong tiles | Open `chapel_tileset.tsx` — image path is `tiles/chapel_tiles.png` |

---

## 10. Related documents

- [Game Design Document](umbra-gdd-en.md)
- [Level JSON schema](level-format.md)
- [Architecture](architecture.md)
- [README](../README.md)
