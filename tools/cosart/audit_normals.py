#!/usr/bin/env python3
"""Audit and rebuild high-precision multi-scale Godot-convention tangent-space normal maps
(QuadMesh UV.y down -> G < 0.5 faces UP, G > 0.5 faces DOWN) for key architectural plates."""

import os
import math
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART = os.path.join(ROOT, "art", "cosart")

# Architectural plates confirmed to have vertical ghost-offset normal maps or needing Godot-Y Sobel rebuild
REBUILD_TARGETS = [
    ("env_01_ancient_shops", "frontage", 2.8),
    ("env_01_ancient_watergate", "stone_facade", 3.0),
    ("env_01_ancient_watchtower", "watch_room", 2.6),
    ("env_01_ancient_workshop_ext", "intact", 2.8),
    ("env_02_modern_street_1f", "old_ferry_market_street", 2.8),
    ("env_02_modern_foodhall", "ground_floor", 2.5),
    ("env_02_modern_foodhall", "upper_terrace", 2.5),
    ("env_02_modern_watergate", "ruin", 3.0),
    ("env_03_future_street_2f", "old_wu_and_public_services", 2.6),
    ("env_03_future_waterfront_1f", "historic_watergate_ruin", 3.0),
    ("env_city_mid", "ancient_courtyards", 2.6),
    ("env_city_mid", "future_towers", 2.4),
    ("prop_city_life", "modern_bikes", 2.2),
    ("prop_city_life", "modern_umbrella_stools", 2.2),
    ("prop_city_life", "modern_kiosk_cooler", 2.2),
    ("prop_city_life", "modern_planters_bin", 2.2),
]


def build_multiscale_godot_normal(img: Image.Image, strength: float = 2.8) -> Image.Image:
    """Multi-scale (3x3 micro detail + 5x5 architectural mass) tangent-space normal map
    calibrated for Godot QuadMesh (UV.y downward -> G < 0.5 = upward slope facing sky)."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    lum = [[0.0] * w for _ in range(h)]
    alpha = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= 128:
                alpha[y][x] = True
                lum[y][x] = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0

    # Mild 3x3 box-blurred luminance for broad architectural bevels
    blur = [[0.0] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if not alpha[y][x]:
                continue
            s = 0.0
            c = 0
            for dy in (-1, 0, 1):
                yy = max(0, min(h - 1, y + dy))
                for dx in (-1, 0, 1):
                    xx = max(0, min(w - 1, x + dx))
                    if alpha[yy][xx]:
                        s += lum[yy][xx]
                        c += 1
            blur[y][x] = s / max(1, c)

    out = Image.new("RGBA", (w, h), (128, 128, 255, 255))
    opx = out.load()
    for y in range(h):
        ym = max(0, y - 1)
        yp = min(h - 1, y + 1)
        ym2 = max(0, y - 2)
        yp2 = min(h - 1, y + 2)
        for x in range(w):
            if not alpha[y][x]:
                opx[x, y] = (128, 128, 255, 0)
                continue
            xm = max(0, x - 1)
            xp = min(w - 1, x + 1)
            xm2 = max(0, x - 2)
            xp2 = min(w - 1, x + 2)
            # Fine 3x3 Sobel
            gx1 = -lum[ym][xm] + lum[ym][xp] - 2.0 * lum[y][xm] + 2.0 * lum[y][xp] - lum[yp][xm] + lum[yp][xp]
            gy1 = -lum[ym][xm] - 2.0 * lum[ym][x] - lum[ym][xp] + lum[yp][xm] + 2.0 * lum[yp][x] + lum[yp][xp]
            # Broad 5x5 architectural mass bevel
            gx2 = (blur[y][xp2] - blur[y][xm2]) * 1.4
            gy2 = (blur[yp2][x] - blur[ym2][x]) * 1.4
            # Godot QuadMesh convention:
            # X: bright-right slope faces left -> nx = -gx
            # Y: UV.y increases downward, so bright-top (lum[ym] > lum[yp] -> gy < 0)
            # faces UPWARD -> G < 0.5 -> ny = +gy (negative when gy < 0)!
            nx = -(gx1 * 0.65 + gx2 * 0.35) * strength
            ny = +(gy1 * 0.65 + gy2 * 0.35) * strength
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            opx[x, y] = (
                int(max(0, min(255, (nx * inv * 0.5 + 0.5) * 255.0))),
                int(max(0, min(255, (ny * inv * 0.5 + 0.5) * 255.0))),
                int(max(0, min(255, (nz * inv * 0.5 + 0.5) * 255.0))),
                255,
            )
    return out


def main():
    rebuilt = 0
    for folder, stem, strength in REBUILD_TARGETS:
        src = os.path.join(ART, folder, f"{stem}.png")
        dst = os.path.join(ART, folder, f"{stem}_normal.png")
        if not os.path.isfile(src):
            continue
        im = Image.open(src)
        build_multiscale_godot_normal(im, strength).save(dst)
        rebuilt += 1
    print(f"AUDIT_NORMALS rebuilt={rebuilt} ok=true")


if __name__ == "__main__":
    main()
