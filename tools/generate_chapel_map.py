#!/usr/bin/env python3
"""Generate chapel_base.tmx for Tiled / Umbra LevelLoader."""

from pathlib import Path

# 30×17 tiles = 480×272 px — matches internal viewport width (480).
WIDTH, HEIGHT = 30, 17
MARGIN_X = 5  # centers the 20-wide nave inside the 30-wide map
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "maps" / "chapel_base.tmx"

GID_FLOOR = 1
GID_WALL = 2
GID_PEW = 3
GID_FURNITURE = 4


def empty_layer(fill: int = 0) -> list[int]:
    return [fill] * (WIDTH * HEIGHT)


def set_tile(layer: list[int], x: int, y: int, gid: int) -> None:
    if 0 <= x < WIDTH and 0 <= y < HEIGHT:
        layer[y * WIDTH + x] = gid


def build_floor() -> list[int]:
    return empty_layer(GID_FLOOR)


def build_walls() -> list[int]:
    layer = empty_layer(0)
    for x in range(WIDTH):
        set_tile(layer, x, 0, GID_WALL)
        set_tile(layer, x, HEIGHT - 1, GID_WALL)
    for y in range(HEIGHT):
        set_tile(layer, 0, y, GID_WALL)
        set_tile(layer, WIDTH - 1, y, GID_WALL)
    # Sacristy arch north center
    cx = WIDTH // 2
    for x in range(cx - 2, cx + 2):
        set_tile(layer, x, 1, GID_WALL)
    return layer


def build_furniture() -> list[int]:
    layer = empty_layer(0)
    ox = MARGIN_X
    cx = WIDTH // 2
    # Altar 2x2 north center
    for x in range(cx - 1, cx + 1):
        for y in range(2, 4):
            set_tile(layer, x, y, GID_FURNITURE)
    # Confessional west
    for x in range(ox + 2, ox + 4):
        for y in range(5, 8):
            set_tile(layer, x, y, GID_FURNITURE)
    # Pews left column
    for y in range(6, 14, 2):
        set_tile(layer, ox + 6, y, GID_PEW)
        set_tile(layer, ox + 7, y, GID_PEW)
    # Pews right column
    for y in range(6, 14, 2):
        set_tile(layer, ox + 12, y, GID_PEW)
        set_tile(layer, ox + 13, y, GID_PEW)
    # Lectern southeast
    set_tile(layer, ox + 15, 13, GID_FURNITURE)
    # Bell west wall
    set_tile(layer, ox + 2, 12, GID_FURNITURE)
    return layer


def layer_to_csv(layer: list[int]) -> str:
    return ",".join(str(v) for v in layer)


floor = build_floor()
walls = build_walls()
furniture = build_furniture()

tmx = f'''<?xml version="1.0" encoding="UTF-8"?>
<map version="1.10" tiledversion="1.11.2" orientation="orthogonal" renderorder="right-down" width="{WIDTH}" height="{HEIGHT}" tilewidth="16" tileheight="16" infinite="0" nextlayerid="4" nextobjectid="1">
 <tileset firstgid="1" source="chapel_tileset.tsx"/>
 <layer id="1" name="floor" width="{WIDTH}" height="{HEIGHT}">
  <data encoding="csv">{layer_to_csv(floor)}</data>
 </layer>
 <layer id="2" name="walls" width="{WIDTH}" height="{HEIGHT}">
  <data encoding="csv">{layer_to_csv(walls)}</data>
 </layer>
 <layer id="3" name="furniture" width="{WIDTH}" height="{HEIGHT}">
  <data encoding="csv">{layer_to_csv(furniture)}</data>
 </layer>
</map>
'''

OUT.write_text(tmx, encoding="utf-8")
print(f"Wrote {OUT} ({WIDTH}x{HEIGHT} tiles)")
