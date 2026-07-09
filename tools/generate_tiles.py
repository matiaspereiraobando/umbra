#!/usr/bin/env python3
"""Generate placeholder chapel tiles and export Tiled-compatible assets."""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TILES_DIR = ROOT / "maps" / "tiles"
TILES_DIR.mkdir(parents=True, exist_ok=True)

COLORS = {
    1: (64, 61, 56),    # floor
    2: (38, 38, 46),    # wall
    3: (89, 64, 38),    # pew
    4: (102, 89, 77),   # furniture
}

img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
for i, (gid, rgb) in enumerate(COLORS.items()):
    for x in range(16):
        for y in range(16):
            img.putpixel((i * 16 + x, y), (*rgb, 255))

out = TILES_DIR / "chapel_tiles.png"
img.save(out)
print(f"Wrote {out}")
