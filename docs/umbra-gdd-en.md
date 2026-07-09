# Umbra — Game Design Document

**Title:** Umbra
**Jam theme:** Phantoms
**Jam format:** itch.io 3-day mini-jam
**Platform:** Web (HTML5) — plays in browser via itch.io
**Scope:** 3 days
**Visual style:** Top-down 2D pixel art
**Camera:** Top-down (bird's-eye), fixed per level
**Setting:** A small chapel in a cathedral
**Engine:** Godot 4.7 (GL Compatibility)
**Date:** July 2026
**Version:** 2.1

---

## 0. Status

### What this document is

This is the authoritative design document for **Umbra**, a 3-day game jam entry under the "Phantoms" theme. It defines mechanics, levels, art direction, audio, production plan, and recommended engine.

### Locked decisions ✅

- **Perspective:** top-down 2D (not side-view, not isometric)
- Two-phantom system (Shadow Phantom + Light Phantom)
- Bimanual control (WASD + Arrow keys, simultaneous)
- Optional accessibility mode: hold `Shift` to swap which phantom receives WASD
- Votive candle/lamp as shared object on a brass stand
- **Separation law:** phantoms never meet — every tile is strictly light **or** shadow; phantoms never share a tile or collide
- **Carried lamp shines at maximum radius** — this is how the Light Phantom survives shadow zones
- **Placed lamp decays** from maximum radius down to zero
- **Pickup recharges** placed lamp back to maximum (Light Phantom only)
- **Extinguished lamp** can only be carried by Shadow Phantom; Light Phantom re-lights it on pickup
- 1.5s tolerance system (no HP bar, no regeneration)
- Light/shadow defined as a **strict binary grid**, not dynamic engine lighting
- **Extinguishable static lights** (altar candle, hanging lamps) — Light Phantom can blow them out while carrying the votive
- Checkpoints: auto on puzzle milestones + auto every 30s + manual `R` + level restart via `Q`
- 4 levels, same chapel floor plan reused with different stained-glass color grades
- Playable ending with silent moment, then scripted fade
- Audio: ambient only, no music, diegetic sounds
- Static lights (non-extinguishable): stained glass windows, rose window (Level 4)
- Switches are **toggle/latch** (not hold-to-open)
- Web: click-to-focus overlay required for itch.io embed

### Open questions ❓

- Exact tolerance timing (1.5s baseline — tune in playtest)
- Exact decay timing (4s at max radius — tune in playtest)
- Whether ending smoke particle is worth the art time (nice-to-have)

### Risks ⚠️

- Bimanual control learning curve — mitigated by Level 1 and optional `Shift` swap mode
- Carried-lamp + extinguish puzzle combo is complex — mitigated by introducing carry in L1, extinguish in L2
- Ending emotional impact — mitigated by scripting after final player input
- Level design must enforce separation — mitigated by frontier tile pairs and playtesting

---

## 1. Concept

### High concept

Two phantoms — one made of shadow, one made of light — haunt a small chapel. They are drawn toward each other, but the laws of their being make meeting impossible: one can only exist in light, the other only in shadow. They coordinate through a shared votive lamp and the chapel's dying flames to reach each other — as close as the frontier allows.

The objective of each level is to bring both phantoms to a **frontier** — adjacent tiles on the border between light and shadow. The objective of the game is to discover what even that proximity costs.

In the final level, the lamp dies. One phantom remains in the eternal light of the rose window. The other walks away alone, carrying the cold lamp. They never touch. They never meet.

### Tone

- Sacred, melancholic, reverent
- Longing expressed through proximity without contact
- Atmosphere lives in negative space, silence, and colored light on stone
- Narrative is environmental; the player deduces the bond from mechanics
- The chapel is the only character

### Inspirations

| Game | What we take |
|---|---|
| **Contrast** | Light/shadow as core puzzle language |
| **Lovers in a Dangerous Spacetime** | Bimanual coordination |
| **Baba Is You** | Systemic thinking, rules made visible |
| **Hyper Light Drifter** | Top-down sacred spaces, color as mood |
| **Gris** | Palette progression as emotional arc |
| **The Swapper** | Duplicate selves, sacrifice |
| **Stilstand** | Short, wordless, melancholic |
| **Journey** | Emotional payoff through movement |
| **Tunic** | Top-down readability, sacred architecture |

---

## 2. Perspective Decision

### Why top-down (locked)

| Perspective | Verdict | Reason |
|---|---|---|
| **Top-down** | ✅ **Chosen** | Light/shadow floor patches read instantly. Both paths visible for bimanual play. Frontier tiles are clear. Faster art. |
| Side-view | ❌ Rejected | Obscures one phantom; ambiguous light zones; more art time |
| Isometric | ❌ Rejected | Too complex for 3 days |

### Camera rules

- Fixed camera per level — entire chapel visible or minimal scroll
- Internal resolution: **480×270**, scaled 2×–3× (pixel-perfect)
- Tile size: **16×16** pixels
- North = top of screen (altar, rose window). South = entrance.

---

## 3. Core Mechanics

### 3.1 The separation law (fundamental rule)

This is the most important design constraint in Umbra.

```
Every floor tile is EITHER light OR shadow. Never both. Never neutral.

Light Phantom  → can only stand on LIGHT tiles
Shadow Phantom → can only stand on SHADOW tiles

The two phantoms can NEVER occupy the same tile.
The two phantoms do NOT collide with each other — they pass through.
They can NEVER meet. At most, they face each other across the frontier:
  one tile of light adjacent to one tile of shadow.
```

**Level design obligation:** Every level is validated so that:
1. All ghost start tiles match their phantom type
2. All goal tiles are **frontier pairs** — one light tile, one shadow tile, orthogonally adjacent
3. No puzzle requires phantoms to cross into the same tile
4. No tile is reachable by both phantoms

**Emotional purpose:** The phantoms long to reunite but physics forbids it. The frontier is the closest they can ever get. The ending makes this permanent.

### 3.2 The two phantoms

| Attribute | Shadow Phantom | Light Phantom |
|---|---|---|
| Natural medium | Shadow (darkness) | Light |
| Speed in natural medium | 100% | 100% |
| Speed in wrong medium | 100% (0–0.5s) → 50% (0.5–1.0s) → 20% (1.0–1.5s) | Same |
| Can carry **lit** lamp | ❌ | ✅ |
| Can carry **extinguished** lamp | ✅ | ❌ (re-lights on pickup instead) |
| Collision | Walls, furniture, placed lamp only | Same |
| Ghost collision | **None** — phantoms pass through each other | Same |

**How Light Phantom crosses shadow zones:** Carry the lit votive lamp. While carried, the lamp emits **maximum radius** light centered on the Light Phantom. The phantom is always standing inside their own lamp light.

**How Shadow Phantom crosses light zones:** Only via brief tolerance crossings (≤1.0s recommended). No portable light source.

### 3.3 The light grid (technical foundation)

Light and shadow are a **strict binary grid** computed from all active light sources. We do **not** use Godot's `Light2D` shadow pipeline for gameplay — puzzle rules require custom flood-fill blocked by furniture.

| Approach | Used? | Why |
|---|---|---|
| **Custom `LightGrid` flood-fill** | ✅ Yes | Same data drives gameplay + floor visuals; walls/pews block light |
| **Godot `Light2D` + shadows** | ❌ No | Hard to enforce binary phantom mediums and exact tile radii |

**Dynamic updates:** Lamp move, place, decay, or extinguish → `recompute_lights()` → grid + floor pools refresh. Carried lamp updates when holder enters a new tile.

```
Default: all tiles are SHADOW.

For each active light source:
  Flood-fill LIGHT onto the grid up to its radius.
  Walls and furniture block propagation.

Final tile value:
  If ANY source illuminates a tile → LIGHT
  Otherwise → SHADOW

Phantom medium = grid cell at phantom's center point.
```

| Source | Shape | Radius | Extinguishable? |
|---|---|---|---|
| Stained glass (E/W) | Rectangular flood | 4×6 tiles | ❌ No (architectural) |
| Rose window (L4) | Circular | 5 tiles | ❌ No |
| Altar candle | Circular | 3 tiles | ✅ Yes |
| Hanging lamp | Circular | 2 tiles | ✅ Yes |
| Votive lamp (carried) | Circular | **4 tiles (max, always)** | — |
| Votive lamp (placed) | Circular | 4→3→2→1→0 (decay) | — |
| Votive lamp (extinguished) | — | 0 tiles | — |

**Overlap rule:** If any source makes a tile light, it is light. Extinguishing static sources can carve new shadow corridors through previously lit areas.

### 3.4 The votive lamp

**Visual:** Small flame in a glass holder on a brass stand. 1 tile footprint.

#### States

| State | Visual | Light output | Who can carry |
|---|---|---|---|
| **Carried (lit)** | Steady flame | Max radius (4 tiles) on carrier | Light Phantom only |
| **Placed (decaying)** | Flickering flame | 4→3→2→1→0 (1 tile/sec) | Light Phantom only |
| **Extinguished** | No flame, wisp of smoke | 0 tiles | Shadow Phantom only |
| **Inert** | Cold wax stub | 0 tiles | Shadow Phantom only (ending state) |

#### State transitions

| Action | Result |
|---|---|
| Light Phantom picks up Placed (decaying) | → Carried (lit), **max radius restored** |
| Light Phantom picks up Extinguished | → Carried (lit), **re-lit at max radius** |
| Light Phantom places Carried | → Placed (decaying), timer starts at radius 4 |
| Placed decay reaches 0 | → Extinguished (on ground) |
| Shadow Phantom picks up Extinguished | → Carried (extinguished), no light |
| Shadow Phantom picks up Inert | → Carried (extinguished) |
| Shadow Phantom places Extinguished/Inert | Stays extinguished |
| Light Phantom picks up Inert | → Carried (lit), re-lit at max radius |

**Key rules:**
- **Carried = max radius.** The lamp is always brightest in hand. This lets the Light Phantom walk through shadow while carrying.
- **Placed = decay.** Forces the Light Phantom to stay near the lamp or retreat to static light before it dies.
- **Pickup = recharge.** Picking up a decaying placed lamp resets to max.
- **Extinguished lamp cannot be re-lit on the ground.** Only the Light Phantom can re-light, by picking it up.
- **Shadow Phantom can only carry extinguished/inert lamps.** A lit lamp cannot be held by shadow.

### 3.5 Extinguishing static lights

The Light Phantom can blow out certain static light sources by pressing `Space` while adjacent.

| Requirement | Reason |
|---|---|
| Must be **carrying the lit votive lamp** | Without their own light, blowing out a nearby source would plunge them into shadow → dissolve |
| Only **altar candles** and **hanging lamps** | Stained glass and rose window are structural — cannot be extinguished |

**Puzzle purpose:** Extinguishing static lights **creates shadow corridors** for the Shadow Phantom. The Light Phantom sacrifices ambient light (often their own safe path) to open routes for the other.

**Failure case:** If the Light Phantom blows out a light while NOT carrying the votive → the tile they stand on may become shadow → tolerance countdown begins. Deliberate risk only in edge cases; design should not require this.

**Feedback:** Soft blow sound, flame sputter, light pool shrinks to zero over 0.5s.

### 3.6 Tolerance system

When a phantom enters the wrong medium, a 1.5-second timer accumulates. Leaving wrong medium does not reset the timer during that life. Checkpoint respawn resets it.

| Phase | Time in wrong zone | Speed | Visual | Audio |
|---|---|---|---|---|
| Grace | 0.0–0.5s | 100% | Subtle tremble | Soft low tone |
| Warning | 0.5–1.0s | 50% | Flicker | Rising tone |
| Danger | 1.0–1.5s | 20% | Heavy glitch | Alarm buzz |
| Dissolve | 1.5s+ | — | Fade out | Low boom → silence |

Level design should not require more than ~1.0s tolerance per crossing.

**Death:** 1-second fade to black → respawn at checkpoint. Silent. No "Game Over."

### 3.7 Interactables

| Object | Behavior |
|---|---|
| **Frontier marker (pair)** | Two adjacent tiles — one light, one shadow. Level completes when each phantom stands on their tile simultaneously. |
| **Toggle switch (Shadow)** | Shadow Phantom steps on it → latches ON/OFF |
| **Toggle switch (Light)** | Light Phantom only. Same behavior. |
| **Pressure plate** | ON while a phantom stands on it; OFF when they leave |
| **Linked door** | Opens when all linked switches/plates are ON. Stays open (latched). |
| **Extinguishable candle/lamp** | Light Phantom + carrying votive + `Space` → light source turns off permanently (this level) |
| **Bell rope** | Light Phantom + `Space` → one-time +1 tile radius pulse on all light sources for 3 seconds |

### 3.8 Checkpoint system

**Saved state:**

- Level ID
- Both phantom positions and facing
- Lamp: position, state, decay timer (if placed)
- All static light sources (lit/extinguished)
- All switch/plate states
- Door open/closed

| Trigger | Effect |
|---|---|
| Auto on puzzle milestone | Save |
| Auto every 30s | Save |
| Manual `R` | Save |
| `Q` | Restart level |

---

## 4. Level Designs

All levels share the **same chapel floor plan**. Light sources, interactables, start positions, and color grade change per level.

### Chapel floor plan (shared)

```
N ▲  ALTAR WALL
    ┌────────────────────────────────────────┐
    │              [ROSE WINDOW]             │  ← Level 4 only
    │                 [ALTAR]                │
    │              [altar 🕯️]                │
    │                                        │
W ◄ │  [CONF]   ┌──pews──┐   [GLASS E]  │ ► E
    │           └──pews──┘                 │
    │              NAVE                    │
    │           ┌──pews──┐                 │
    │           └──pews──┘                 │
    │   [hanging 🕯️]      [hanging 🕯️]     │
    │                                        │
    │              [ENTRANCE]                │
    └────────────────────────────────────────┘
S ▼  SOUTH DOOR
```

---

### Level 1 — "First Light" (Tutorial)

**Stained glass:** Deep blue (night)
**Introduces:** Dual movement, carried lamp, frontier reunion, tolerance (optional)

**Starts:**
- Shadow Phantom → west confessional alcove (shadow)
- Light Phantom → east glass light patch (light)
- Votive lamp → center nave floor (shadow zone)

**Goal:** Frontier pair at center nave — `F_shadow` (west tile) and `F_light` (east tile), orthogonally adjacent.

**Puzzle flow:**

1. Player moves each phantom in their safe zone. Learn WASD / arrows.
2. Light Phantom must reach the votive in the center (shadow). Options:
   - Brief tolerance crossing (~3 tiles), OR
   - Walk around through the east glass zone (longer path)
3. Light Phantom picks up lamp → **carried max-radius light** surrounds them. Can now walk freely through shadow.
4. Shadow Phantom walks north through the west shadow aisle toward `F_shadow`.
5. Light Phantom walks to `F_light` carrying the lamp.
6. Both phantoms stand on their frontier tiles → level complete. They face each other across the border. They do not meet.

**Tolerance use:** One optional crossing to reach the lamp before pickup. After pickup, none required.

**Checkpoint:** Auto-save on lamp pickup.

---

### Level 2 — "The Darkening" (Extinguish + decay)

**Stained glass:** Golden (afternoon)
**Introduces:** Extinguishing static lights, placed-lamp decay, frontier at distance

**Starts:**
- Shadow Phantom → south entrance (shadow)
- Light Phantom → north altar candle zone (light), carrying votive (lit)
- Two hanging lamps illuminate the central nave

**Goal:** Frontier pair behind the altar — `F_shadow` (northwest alcove, shadow) and `F_light` (altar candle zone, light).

**Puzzle flow:**

1. The central nave is lit by hanging lamps + golden glass. Shadow Phantom cannot cross.
2. Light Phantom walks into the nave (carrying lamp — safe) and **blows out hanging lamps** one at a time, carving a shadow corridor through the nave.
3. Shadow Phantom walks north through the new shadow corridor.
4. A remaining lit gap (glass spill) blocks the northwest alcove. Light Phantom **places the votive** at the gap edge → decaying light lets Shadow cross the last lit tiles via tolerance (~1s).
5. Before lamp dies, Light Phantom picks it back up (recharge to max), retreats to altar zone.
6. Both phantoms reach their frontier tiles → complete.

**Teaches:** Extinguish creates shadow paths. Placed lamp is temporary. Pickup recharges.

**Checkpoint:** Auto-save when both hanging lamps are extinguished.

---

### Level 3 — "The Two Seals" (Cooperation)

**Stained glass:** Deep red (sunset)
**Introduces:** Element-restricted switches, pressure plate, simultaneous cooperation

**Starts:**
- Shadow Phantom → west confessional (shadow)
- Light Phantom → east glass light (light), votive on stand in east zone (lit, placed)

**Goal:** Frontier pair inside opened sacristy — `F_shadow` (sacristy shadow corner) and `F_light` (sacristy light corner).

**Puzzle flow:**

1. Sacristy door (center-north) is locked.
2. **Shadow Seal** (northwest, shadow) — Shadow Phantom toggles ON.
3. **Light Seal** (southeast, light) — blocked by a grate. Shadow Phantom must hold a **pressure plate** in the south nave to keep the grate open.
4. Light Phantom picks up the votive (must carry to cross shadow areas if needed), passes through grate, toggles Light Seal ON.
5. Door opens. Shadow walks through shadow aisle into sacristy. Light walks through glass-lit path into sacristy.
6. Each phantom reaches their frontier tile inside the sacristy. They face each other across the threshold. Complete.

**Tolerance use:** None if intended path is followed.

**Checkpoint:** Auto-save when sacristy door opens.

---

### Level 4 — "The Reunion" (Finale)

**Stained glass:** Rose window (white-gold-pink dawn)
**Mechanics:** Decay race, irreversible extinguishing, scripted ending

**Starts:**
- Shadow Phantom → south entrance (shadow)
- Light Phantom → center nave, carrying votive (starts **decaying** as if just placed — timer already running at radius 4)

**Goal:** Final frontier at the rose window — then sacrifice.

**Layout:**
- Rose window (north) casts a 5-tile light pool (permanent, unextinguishable)
- Frontier pair: `F_light` inside rose pool, `F_shadow` on the shadow tile just south of the pool edge
- South exit door (shadow path out)

**Puzzle flow (player-controlled):**

1. Light Phantom carries the decaying lamp toward the north. Lamp radius shrinking — must reach the frontier before it dies.
2. Shadow Phantom walks north through west shadow aisle toward `F_shadow`.
3. Light Phantom places the lamp at the pool's southern edge (last moment of light), reaches `F_light` inside the rose pool as the placed lamp dies → **Extinguished**.
4. Both phantoms reach frontier tiles — closest they have ever been. Brief pause (0.5s). They face each other across the light/shadow edge.
5. Shadow Phantom picks up the **extinguished** lamp from the ground (only shadow can carry it now).
6. Light Phantom is inside the rose pool — cannot leave without dissolving. Player may realize this.

**Ending script (input locks after step 5):**

| Beat | Time | What happens |
|---|---|---|
| 1 | 0.0s | Input locks |
| 2 | 0.0–3.0s | Both visible. Light in rose pool. Shadow on frontier with dead lamp. Silence. |
| 3 | 3.0–5.0s | Shadow Phantom walks south to exit (automated) |
| 4 | 5.0–7.0s | Fade to black. No text. |
| 5 | 7.0s | End screen |

**The sacrifice:** The Light Phantom is trapped in eternal light. The Shadow Phantom leaves with the dead lamp. They never met.

**Checkpoint:** Auto-save when both reach frontier (before pick-up).

---

## 5. Controls

| Input | Action |
|---|---|
| **WASD** | Move Shadow Phantom |
| **↑ ↓ ← →** | Move Light Phantom |
| **Space** | Interact: pick up / place lamp, blow out static light, ring bell, toggle switch |
| **R** | Manual checkpoint |
| **Q** | Restart level |
| **Shift** (hold) | Swap WASD ↔ phantom assignment |
| **Esc** | Pause |

### Interaction priority

`Space` targets the nearest interactable to the phantom who moved last. Light Phantom actions (pick up lit lamp, blow out light) take priority when both are in range.

### Web-specific

- Click-to-focus overlay on start
- Never bind `Backspace` — browser navigation conflict

---

## 6. Visual Style

### Art direction

- Top-down 2D pixel art, 480×270 internal, 16×16 tiles
- **High contrast** between light pools and shadow — readability is survival
- Phantoms: abstract silhouettes (~12×14 px)
- Frontier tiles: subtle mosaic pattern — **half light, half shadow** on adjacent tiles (visual only; gameplay remains binary)

### Per-level color grade

| Level | Glass | Arc |
|---|---|---|
| 1 | Deep blue | Night |
| 2 | Golden | Afternoon |
| 3 | Deep red | Sunset |
| 4 | White / pink / gold | Dawn |

### Effects (minimal)

| Effect | Priority |
|---|---|
| Light pool overlay (soft-edged) | Required |
| Lamp radius visible when carried (subtle ring) | Required |
| Tolerance glitch (tint + jitter) | Required |
| Dissolve (alpha fade) | Required |
| Blow-out flame sputter | Required |
| Ending smoke wisp | Nice-to-have |

---

## 7. Audio

- **No music.** Silence carries the emotion.
- Ambient: wind, stone room tone
- Diegetic: candle crackle, blow-out sputter, switch click, door weight
- Tolerance: rising tone → alarm → dissolve boom
- Ending: wind → absolute silence → fade

### Checklist

- [ ] Chapel ambient loop (~30s)
- [ ] Candle flame crackle
- [ ] Blow out / extinguish sputter
- [ ] Switch click
- [ ] Door open
- [ ] Lamp pick up / place
- [ ] Tolerance rising tone + alarm + dissolve boom

---

## 8. Technical

### Recommended engine: Godot 4.7

Target **Godot 4.7 stable** with the **GL Compatibility** renderer for HTML5 / itch.io export.

**Architecture:**

```
Main
├── GameManager        # level flow, checkpoints, ending script
├── LightGrid          # binary flood-fill, query API, recompute on change
├── Level              # TileMap, spawn points, frontier pairs
├── Entities
│   ├── ShadowPhantom  # CharacterBody2D, no ghost collision
│   ├── LightPhantom   # CharacterBody2D, no ghost collision
│   └── VotiveLamp     # state machine, light source when carried/placed
├── Interactables      # Switch, Plate, Door, ExtinguishableLight, Frontier
└── UI                 # focus overlay, pause, control hints
```

**LightGrid recompute triggers:**
- Lamp picked up / placed / decay tick / extinguished
- Static light blown out
- Bell pulse (temporary radius boost)

**Validation tool (dev only):** Highlight any tile reachable by both phantoms. Flag level data errors at edit time.

### Level data pipeline (no custom editor)

**Do not build a graphical level editor for the jam.** A custom editor would cost 1–2 full days — more than all four levels combined.

Instead, use a **hybrid data pipeline** optimized for fast iteration:

| Layer | Tool | Purpose |
|---|---|---|
| **Static geometry** | [Tiled](https://www.mapeditor.org/) (free) or Godot TileMap | Walls, floor, pews — visual layout |
| **Puzzle logic** | JSON per level | Spawns, lights, switches, frontier, color grade |
| **Playtesting** | `TestLevel` dev scene | Hot-reload, debug overlay, level picker |

#### Why this works for a puzzle jam

- JSON edits are **git-diffable** — tweak a spawn coordinate, save, reload in 2 seconds
- Tiled gives **visual layout** without building an editor
- Debug overlay replaces the need to "see" light zones while editing blind
- Same JSON schema works post-jam if you ever build a real editor

#### What NOT to do

| Approach | Verdict |
|---|---|
| Custom in-game level editor | ❌ Too much scope for 3 days |
| Hardcoded levels in GDScript | ❌ Every tweak needs code changes + rebuild |
| Pure JSON including tile layers | ⚠️ Works but painful to visualize room shape |
| One Godot scene per level | ⚠️ Visual but puzzle data buried in scene tree |

#### Dev test scene (`scenes/dev/TestLevel.tscn`)

A dedicated scene used only during development (stripped from release export):

| Feature | Key / behavior |
|---|---|
| Load level from JSON | `@export_file var level_path` in inspector |
| Quick level switch | `F1`–`F4` load `level_01.json`–`level_04.json` |
| Hot reload | `L` reloads current JSON without restarting game |
| Light grid overlay | `G` toggles light/shadow tile colors |
| Entity markers | `H` toggles spawn, frontier, light source markers |
| Validation | On load: warn if frontier tiles are same medium or not adjacent |

#### Time budget

| Task | When | Time |
|---|---|---|
| JSON schema + `LevelLoader` | Day 1 morning | ~2 hours |
| Debug overlay + TestLevel scene | Day 1 morning | ~1 hour |
| Tiled chapel base map (optional) | Day 1 afternoon | ~1 hour |
| Level 1–4 iteration in JSON | Days 2–3 | Ongoing |

See `docs/level-format.md` for the full JSON schema and `levels/level_01.json` for a working example.

### Performance targets

- 60 fps, <5s load, <8 MB build
- Chrome, Firefox, Edge

---

## 9. Three-Day Production Plan

### Day 1 — Core loop

- Godot setup, `LevelLoader` (JSON), `TestLevel` dev scene with hot reload
- `LightGrid` with debug overlay (light/shadow tiles colored)
- Both phantoms move, wall collision, no ghost collision
- Votive lamp FSM: carry (max light), place (decay), extinguish, pickup recharge
- Tolerance + dissolve + checkpoint
- Level 1 defined in `levels/level_01.json` + gray-box playtest
- First web export (release build excludes `TestLevel`)

### Day 2 — Systems + content

- Extinguishable static lights
- Levels 2–3
- Toggle switches, pressure plate, frontier completion check
- Color grades, core SFX
- Minimum art pass

### Day 3 — Ending + ship

- Level 4 + scripted ending
- Level validation (no meeting possible)
- Browser testing, tune decay/tolerance
- itch.io upload

---

## 10. Narrative Arc

| Level | Arc | Mechanical metaphor |
|---|---|---|
| 1 | Night | "We can see each other across the divide" |
| 2 | Afternoon | "I darken my world so you can walk" |
| 3 | Sunset | "We must act in parallel" |
| 4 | Dawn | "Proximity was never union" |

---

## Appendix A — Mechanics Quick Reference

```
SEPARATION:     Phantoms never meet. Binary grid. Frontier = adjacent light/shadow pair.
LAMP CARRIED:   Max radius (4 tiles). Light Phantom only. Enables shadow-zone travel.
LAMP PLACED:    Decays 4→0 at 1 tile/sec. Pickup recharges to max.
LAMP DEAD:      Shadow Phantom carries. Light Phantom re-lights on pickup.
EXTINGUISH:     Light Phantom + carrying lamp + Space on altar/hanging light.
TOLERANCE:      1.5s max in wrong medium, then dissolve.
CONTROLS:       WASD=shadow, Arrows=light, Shift=swap, Q=restart, R=checkpoint.
```

## Appendix B — Changelog

### v2.1 (current)

| Change | Reason |
|---|---|
| Carried lamp → max radius (not off) | Light Phantom must survive shadow while carrying |
| Placed lamp → decay; pickup → recharge | Core puzzle rhythm |
| Separation law formalized | Phantoms never meet — design foundation |
| Removed ghost-ghost collision | Meeting is impossible by grid rules |
| Removed neutral/sacred mosaic tiles | Binary grid only; frontier pairs replace reunion |
| Shadow carries extinguished lamp only | User specification |
| Light re-lights lamp on pickup | Only way to restore extinguished lamp |
| Extinguishable static lights | New puzzle verb; requires carrying lamp |
| Level 2 redesigned as "The Darkening" | Uses extinguish mechanic |
| Levels 1–4 updated for frontier goals | No meeting at any level |
| Dev validation tool added to tech section | Enforce separation at build time |

### v2.0

Top-down perspective, new level designs, Godot 4.7, toggle switches, checkpoint payload, web controls.

### v1.0

Initial concept, side-view examples, mechanic prototypes.
