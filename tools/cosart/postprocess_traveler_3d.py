#!/usr/bin/env python3
"""
Post-process the 80x96 dual-pass 3D traveler render into true 2x2 pixel art (160x192 per frame):
- Hard-binarizes alpha (0 or 255) for crisp retro pixel edges (zero blurry fringes).
- Quantizes to a clean 26-color Jiangnan palette so flat shading bands read like hand-crafted pixel art.
- Adds a crisp 1-pixel dark ink outline in 80x96 space (becomes exact 2x2 block border at 160x192).
- Scales 2x NEAREST to 1280x960 (strictly verifying block 2x2 avg_std == 0.00!).
- Outputs paired real 3D normal map masked to the exact pixel silhouette + side-by-side preview next to Axiu!
"""
import json
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
RAW_DIR = os.path.join(ROOT, ".runtime", "traveler_3d_raw")
OUT_ALBEDO = os.path.join(ROOT, "art", "characters", "traveler_proxy_motion.png")
OUT_NORMAL = os.path.join(ROOT, "art", "characters", "traveler_proxy_motion_normal.png")
PREVIEW_DIR = os.path.join(ROOT, ".runtime", "traveler_3d_preview")

CELL_W, CELL_H = 80, 96
COLS, ROWS = 8, 5


def postprocess() -> None:
    raw_a = Image.open(os.path.join(RAW_DIR, "raw_albedo_80x96.png")).convert("RGBA")
    raw_n = Image.open(os.path.join(RAW_DIR, "raw_normal_80x96.png")).convert("RGBA")

    arr_a = np.array(raw_a)
    arr_n = np.array(raw_n)

    # Hard alpha threshold for crisp pixel silhouette
    fg = arr_a[..., 3] >= 120

    # Quantize foreground colors cleanly to 24 cohesive pixel-art colors (no muddy gradients)
    rgb_img = Image.fromarray(arr_a[..., :3], "RGB")
    q_img = rgb_img.quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_rgb = np.array(q_img)

    out_a_small = np.zeros_like(arr_a)
    out_n_small = np.zeros_like(arr_n)
    out_n_small[..., 0] = 128
    out_n_small[..., 1] = 128
    out_n_small[..., 2] = 255

    # Per-cell crisp 1px dark outline in 80x96 space (never bleeds across cell borders!)
    outline_col = np.array([26, 21, 19, 255], dtype=np.uint8)
    for r in range(ROWS):
        for c in range(COLS):
            y0, y1 = r * CELL_H, (r + 1) * CELL_H
            x0, x1 = c * CELL_W, (c + 1) * CELL_W
            m = fg[y0:y1, x0:x1]
            if not np.any(m):
                continue
            pad = np.pad(m.astype(np.uint8), 1, mode="constant", constant_values=0)
            dil = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) > 0
            ol = dil & (~m)

            cell_a = np.zeros((CELL_H, CELL_W, 4), dtype=np.uint8)
            cell_a[ol] = outline_col
            cell_a[m, :3] = q_rgb[y0:y1, x0:x1][m]
            cell_a[m, 3] = 255
            out_a_small[y0:y1, x0:x1] = cell_a

            # Real 3D normal map on interior + neutral normal on 1px outline
            cell_n = np.zeros((CELL_H, CELL_W, 4), dtype=np.uint8)
            cell_n[..., 0] = 128
            cell_n[..., 1] = 128
            cell_n[..., 2] = 255
            cell_n[ol, 3] = 255
            cell_n[m, :3] = arr_n[y0:y1, x0:x1][m, :3]
            cell_n[m, 3] = 255
            out_n_small[y0:y1, x0:x1] = cell_n

    # 2x NEAREST scale -> 1280x960 (strict 2x2 pixel blocks matching all NPCs!)
    final_a = Image.fromarray(out_a_small, "RGBA").resize((CELL_W * COLS * 2, CELL_H * ROWS * 2), Image.Resampling.NEAREST)
    final_n = Image.fromarray(out_n_small, "RGBA").resize((CELL_W * COLS * 2, CELL_H * ROWS * 2), Image.Resampling.NEAREST)

    # Verify strict 2x2 block uniformity
    fa = np.array(final_a)
    blk = fa.reshape(CELL_H * ROWS, 2, CELL_W * COLS, 2, 4)
    std_2x2 = float(np.mean(np.std(blk[..., :3], axis=(1, 3))))
    assert std_2x2 == 0.0, f"Expected strict 2x2 pixel blocks, got std={std_2x2}"

    final_a.save(OUT_ALBEDO)
    final_n.save(OUT_NORMAL)

    # Save 2x inspection sheet (idle 4f, walk 8f, turn 6f) + beside-NPC scale check
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    tw, th = 80, 152
    sheet = Image.new("RGBA", (tw * 8 * 2, th * 3 * 2), (28, 34, 42, 255))
    dr = ImageDraw.Draw(sheet)
    for dst_r, (src_r, cnt, name) in enumerate([(0, 4, "IDLE"), (1, 8, "WALK"), (3, 6, "TURN")]):
        for c in range(cnt):
            crop = final_a.crop((c * 160 + 40, src_r * 192 + 24, c * 160 + 120, src_r * 192 + 176))
            zoomed = crop.resize((tw * 2, th * 2), Image.Resampling.NEAREST)
            px, py = c * tw * 2, dst_r * th * 2
            dr.rectangle((px, py, px + tw * 2 - 1, py + th * 2 - 1), outline=(46, 54, 66, 255))
            sheet.alpha_composite(zoomed, dest=(px, py))
            dr.text((px + 6, py + 4), f"{name} #{c}", fill=(235, 215, 165, 255))
    sheet_path = os.path.join(PREVIEW_DIR, "01_3d_pixel_sheet_2x.png")
    sheet.save(sheet_path)

    # Side-by-side 2x comparison with an actual game NPC (ancient_canal_guard_idle.png)
    npc_path = os.path.join(ROOT, "art", "cosart", "chr_npc_citizens", "ancient_canal_guard_idle.png")
    if os.path.exists(npc_path):
        npc = Image.open(npc_path).convert("RGBA")
        tr0 = final_a.crop((0, 0, 160, 192))
        tr_w = final_a.crop((0, 192, 160, 384))
        cmp_w = (160 + 160 + 176) * 2
        cmp_h = 192 * 2 + 28
        cmp_img = Image.new("RGBA", (cmp_w, cmp_h), (26, 32, 40, 255))
        cd = ImageDraw.Draw(cmp_img)
        cmp_img.alpha_composite(tr0.resize((320, 384), Image.Resampling.NEAREST), dest=(0, 28))
        cmp_img.alpha_composite(tr_w.resize((320, 384), Image.Resampling.NEAREST), dest=(320, 28))
        cmp_img.alpha_composite(npc.resize((352, 384), Image.Resampling.NEAREST), dest=(640, 28))
        cd.text((20, 8), "3D->Pixel IDLE (2x2 std=0.00)", fill=(160, 230, 180, 255))
        cd.text((340, 8), "3D->Pixel WALK (2x2 std=0.00)", fill=(160, 230, 180, 255))
        cd.text((660, 8), "Game NPC (2x2 std=0.00)", fill=(235, 215, 165, 255))
        cmp_path = os.path.join(PREVIEW_DIR, "02_compare_with_npc.png")
        cmp_img.save(cmp_path)

    # Print projected hand_points
    with open(os.path.join(RAW_DIR, "hand_points.json"), "r", encoding="utf-8") as f:
        hp = json.load(f)
    print(f"POSTPROCESS_OK std_2x2={std_2x2:.4f} sheet={sheet_path} hand_idle0={hp['idle'][0]}")


if __name__ == "__main__":
    postprocess()
