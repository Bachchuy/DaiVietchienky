#!/usr/bin/env python3
"""Generate flat continuous ground hex tiles + overlays (EasyTech technique: plain ground, 2.5D props on top).

Decorative props (forest, hills, swamp, cities, forts) are NOT painted here; they come from
res://assets_placeholder/gc_rome/ (DEV_PLACEHOLDER, Pha 0-4) via game/battle/map/map_prop_layer.gd.

Outputs under res://assets_clean/daiviet/map/:
  - terrain_hex_atlas.png  (512x1924: 4 variants x 13 terrain rows, 128x148 each)
  - hex_overlays_atlas.png (896x148:  7 overlays [unexplored, shrouded, reach, attack, skill, select, grid])
"""

from __future__ import annotations

import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

TILE_W = 128
TILE_H = 148
COLS = 4
ROWS = 14

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets_clean" / "daiviet" / "map"

# Base ground colour per atlas row (same colour family across neighbours => seamless continuous ground).
ROW_BASE = [
    (168, 180, 104),  # 0 PLAINS
    (140, 162, 92),   # 1 FOREST floor (trees come from props)
    (170, 160, 112),  # 2 HILLS ground
    (128, 156, 116),  # 3 SWAMP ground
    (78, 146, 190),   # 4 SHALLOW_RIVER
    (40, 86, 132),    # 5 DEEP_WATER
    (176, 166, 134),  # 6 FORT pad
    (184, 178, 128),  # 7 ROAD_PORT
    (66, 132, 178),   # 8 STAKED_WATER
    (176, 186, 100),  # 9 PADDY (plains on cropland)
    (158, 150, 112),  # 10 MOUNTAIN ground
    (56, 116, 160),   # 11 COASTAL_WATER
    (150, 156, 132),  # 12 FOREIGN_LAND
    (142, 134, 118),  # 13 HIGH_MOUNTAIN rock ridge
]
WATER_ROWS = {4, 5, 8, 11}


def hex_poly(cx: float, cy: float, scale: float = 1.0) -> list[tuple[float, float]]:
    hw = (TILE_W * 0.5) * scale
    hh = (TILE_H * 0.5) * scale
    qh = (TILE_H * 0.25) * scale
    return [(cx, cy - hh), (cx + hw, cy - qh), (cx + hw, cy + qh),
            (cx, cy + hh), (cx - hw, cy + qh), (cx - hw, cy - qh)]


def hex_mask(scale: float = 1.0) -> Image.Image:
    m = Image.new("L", (TILE_W, TILE_H), 0)
    ImageDraw.Draw(m).polygon(hex_poly(TILE_W * 0.5, TILE_H * 0.5, scale), fill=255)
    return m


def paint_ground_tile(row: int, col: int) -> Image.Image:
    rng = random.Random(7919 + row * 131 + col * 977)
    base = ROW_BASE[row]
    # Clean solid ground (no blotchy spots); only roads and stakes carry tile detail.
    img = Image.new("RGBA", (TILE_W, TILE_H), (*base, 255))
    d = ImageDraw.Draw(img, "RGBA")
    if row == 7:  # road
        d.line((14, 74, 114, 74), fill=(154, 132, 92, 180), width=8)
    elif row == 8:  # stakes on transparent/waterless overlay or subtle water
        for sx, sy in [(46, 60), (66, 52), (84, 66), (52, 88), (74, 86)]:
            d.line((sx - 3, sy + 5, sx + 4, sy - 12), fill=(92, 58, 32, 240), width=4)
    out = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
    out.paste(img, (0, 0), hex_mask(1.025))
    return out


def build_terrain_atlas() -> None:
    atlas = Image.new("RGBA", (TILE_W * COLS, TILE_H * ROWS), (0, 0, 0, 0))
    for r in range(ROWS):
        for c in range(COLS):
            atlas.paste(paint_ground_tile(r, c), (c * TILE_W, r * TILE_H))
    atlas.save(OUT_DIR / "terrain_hex_atlas.png")


def build_overlays_atlas() -> None:
    atlas = Image.new("RGBA", (TILE_W * 7, TILE_H), (0, 0, 0, 0))
    mask = hex_mask(1.0)
    poly_full = hex_poly(TILE_W * 0.5, TILE_H * 0.5, 0.99)
    poly_inner = hex_poly(TILE_W * 0.5, TILE_H * 0.5, 0.90)
    poly_grid = hex_poly(TILE_W * 0.5, TILE_H * 0.5, 0.995)
    specs = [
        (0, (206, 196, 170, 224), (168, 158, 134, 180), 2),  # UNEXPLORED
        (1, (24, 36, 46, 118), None, 0),                      # SHROUDED
        (2, (56, 198, 148, 86), (120, 245, 200, 215), 3),     # REACHABLE
        (3, (214, 62, 54, 96), (255, 110, 96, 225), 3),       # ATTACKABLE
        (4, (232, 184, 58, 92), (255, 224, 112, 225), 3),     # SKILL
        (5, (255, 226, 130, 36), (255, 232, 146, 245), 4),    # SELECTION / HOVER
    ]
    for idx, fill_col, stroke_col, sw in specs:
        tile = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
        d = ImageDraw.Draw(tile, "RGBA")
        d.polygon(poly_full, fill=fill_col)
        if stroke_col is not None and sw > 0:
            d.line(poly_inner + [poly_inner[0]], fill=stroke_col, width=sw, joint="curve")
        clipped = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
        clipped.paste(tile, (0, 0), mask)
        atlas.paste(clipped, (idx * TILE_W, 0))
    # Column 6: faint EasyTech-style hex grid outline
    grid = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
    ImageDraw.Draw(grid, "RGBA").line(poly_grid + [poly_grid[0]], fill=(40, 46, 30, 70), width=2)
    atlas.paste(grid, (6 * TILE_W, 0))
    atlas.save(OUT_DIR / "hex_overlays_atlas.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_terrain_atlas()
    build_overlays_atlas()
    for stale in ("ridge_bridge_sprites.png", "facility_markers_atlas.png"):
        for p in (OUT_DIR / stale, OUT_DIR / (stale + ".import")):
            if p.exists():
                p.unlink()
    print(f"Generated flat ground tiles + overlays in {OUT_DIR}")


if __name__ == "__main__":
    main()
