#!/usr/bin/env python3
"""Build high-craft pixel-art mid-background cityscapes, hand-painted modern props,
HDR emission masks, and 3x3 Sobel normal maps for all 3 eras."""

import os
import math
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART_MID = os.path.join(ROOT, "art", "cosart", "env_city_mid")
ART_PROP = os.path.join(ROOT, "art", "cosart", "prop_city_life")
BRAIN = r"C:\Users\xobby\.gemini\antigravity\brain\fd23307c-202d-4c39-8c67-41ae8327afad"

os.makedirs(ART_MID, exist_ok=True)
os.makedirs(ART_PROP, exist_ok=True)


def chroma_key_magenta(img: Image.Image, tol: int = 88) -> Image.Image:
    rgba = img.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            magenta_score = min(r, b) - g
            if magenta_score > tol and r > 120 and b > 120:
                px[x, y] = (0, 0, 0, 0)
            elif magenta_score > 30 and r > 90 and b > 90:
                new_r = min(r, g + 20)
                new_b = min(b, g + 20)
                alpha = int(max(0, min(255, 255 * (1.0 - (magenta_score - 30) / max(1, tol - 30)))))
                px[x, y] = (new_r, g, new_b, alpha)
    return rgba


def trim_and_pixelate(img: Image.Image, target_w: int, colors: int = 36, crop_box=None) -> Image.Image:
    if crop_box is not None:
        img = img.crop(crop_box)
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
    w, h = img.size
    target_h = max(8, int(round(h * (target_w / max(1, w)))))
    small = img.resize((target_w, target_h), Image.Resampling.BOX)
    spx = small.load()
    for y in range(target_h):
        for x in range(target_w):
            r, g, b, a = spx[x, y]
            if a < 140:
                spx[x, y] = (0, 0, 0, 0)
            else:
                if min(r, b) - g > 28:
                    r = min(r, g + 16)
                    b = min(b, g + 16)
                spx[x, y] = (r, g, b, 255)
    alpha_band = small.getchannel("A")
    quant = small.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    quant.putalpha(alpha_band)
    return quant


def extract_emission(img: Image.Image, mode: str = "warm") -> Image.Image:
    w, h = img.size
    em = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    epx = em.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                continue
            if mode == "warm":
                if r > 170 and g > 105 and (r - b) > 50:
                    epx[x, y] = (r, g, b, 255)
            elif mode == "future":
                warm = (r > 165 and g > 110 and (r - b) > 45)
                cyan = (b > 160 and g > 155 and (b - r) > 35)
                if warm or cyan:
                    epx[x, y] = (r, g, b, 255)
    return em


def build_sobel_normal(img: Image.Image, strength: float = 2.6) -> Image.Image:
    """Generate a clean 3x3 Sobel tangent-space normal map from pixel luminance + silhouette bevel."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    lum = [[0.0] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                lum[y][x] = 0.0
            else:
                lum[y][x] = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0

    out = Image.new("RGBA", (w, h), (128, 128, 255, 255))
    opx = out.load()
    for y in range(h):
        ym = max(0, y - 1)
        yp = min(h - 1, y + 1)
        for x in range(w):
            if px[x, y][3] < 128:
                opx[x, y] = (128, 128, 255, 0)
                continue
            xm = max(0, x - 1)
            xp = min(w - 1, x + 1)
            gx = (
                -lum[ym][xm] + lum[ym][xp]
                - 2.0 * lum[y][xm] + 2.0 * lum[y][xp]
                - lum[yp][xm] + lum[yp][xp]
            )
            gy = (
                -lum[ym][xm] - 2.0 * lum[ym][x] - lum[ym][xp]
                + lum[yp][xm] + 2.0 * lum[yp][x] + lum[yp][xp]
            )
            nx = -gx * strength
            ny = -gy * strength
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            opx[x, y] = (
                int(max(0, min(255, (nx * inv * 0.5 + 0.5) * 255.0))),
                int(max(0, min(255, (ny * inv * 0.5 + 0.5) * 255.0))),
                int(max(0, min(255, (nz * inv * 0.5 + 0.5) * 255.0))),
                255,
            )
    return out


def save_asset(directory: str, name: str, img: Image.Image, em_mode: str = "", norm_strength: float = 2.6):
    img.save(os.path.join(directory, f"{name}.png"))
    build_sobel_normal(img, norm_strength).save(os.path.join(directory, f"{name}_normal.png"))
    if em_mode:
        extract_emission(img, em_mode).save(os.path.join(directory, f"{name}_emission.png"))


def process_generated_plates():
    # 1. Ancient mid-ground courtyards (hand-painted generated plate)
    anc_raw = Image.open(os.path.join(BRAIN, "mid_ancient_courtyards_raw_1795764356604.jpg"))
    anc_key = chroma_key_magenta(anc_raw, tol=78)
    anc_pix = trim_and_pixelate(anc_key, target_w=340, colors=36)
    save_asset(ART_MID, "ancient_courtyards", anc_pix, "warm", 2.8)

    # 2. Future mid-ground eco-cyber towers (hand-painted generated plate)
    fut_raw = Image.open(os.path.join(BRAIN, "mid_future_towers_raw_1795764361149.jpg"))
    fut_key = chroma_key_magenta(fut_raw, tol=78)
    fut_pix = trim_and_pixelate(fut_key, target_w=360, colors=40)
    save_asset(ART_MID, "future_towers", fut_pix, "future", 2.6)

    # 3. Modern 4 hand-painted street props
    mod_raw = Image.open(os.path.join(BRAIN, "props_modern_raw_1795764376809.jpg"))
    mod_key = chroma_key_magenta(mod_raw, tol=78)
    mw, mh = mod_key.size
    slices = [
        ("modern_bikes", (0, 0, int(mw * 0.31), mh), 86, ""),
        ("modern_umbrella_stools", (int(mw * 0.32), 0, int(mw * 0.51), mh), 62, ""),
        ("modern_kiosk_cooler", (int(mw * 0.51), 0, int(mw * 0.74), mh), 78, "warm"),
        ("modern_planters_bin", (int(mw * 0.74), 0, mw, mh), 72, ""),
    ]
    for name, box, tw, em_mode in slices:
        sp = trim_and_pixelate(mod_key, target_w=tw, colors=32, crop_box=box)
        save_asset(ART_PROP, name, sp, em_mode, 2.4)


def synth_painterly_modern_apartments():
    """Painterly, soft-edged dusk residential silhouette (no harsh black outlines!) with subtle masonry & warm/cool windows."""
    w, h = 340, 150
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    em = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    de = ImageDraw.Draw(em)
    rng = random.Random(2008)

    blocks = [
        (6, 94, 118, (88, 92, 98), (72, 76, 82), (104, 106, 110), 5),
        (118, 108, 134, (78, 88, 98), (62, 72, 82), (94, 104, 114), 6),
        (242, 90, 112, (94, 88, 86), (76, 71, 70), (110, 102, 98), 5),
    ]
    for bx, bw, bh, base_c, dark_c, lit_c, floors in blocks:
        top = h - bh
        # Soft atmospheric concrete body (no black border!)
        d.rectangle([bx, top, bx + bw, h - 1], fill=base_c + (255,))
        # Subtle side shadow column for 3D architectural mass
        d.rectangle([bx + bw - 10, top, bx + bw, h - 1], fill=dark_c + (255,))
        # Weathered horizontal masonry bands & speckles
        for y in range(top + 2, h - 2, 3):
            for x in range(bx + 1, bx + bw - 11, 5):
                if rng.random() < 0.22:
                    c = dark_c if rng.random() < 0.6 else lit_c
                    d.rectangle([x, y, x + 3, y + 1], fill=c + (255,))
        # Soft parapet & rooftop silhouettes
        d.rectangle([bx - 1, top - 2, bx + bw + 1, top + 2], fill=dark_c + (255,))
        tx = bx + int(bw * 0.60)
        d.rectangle([tx, top - 12, tx + 16, top - 2], fill=dark_c + (255,))
        d.rectangle([tx + 1, top - 11, tx + 11, top - 9], fill=lit_c + (255,))
        ax = bx + int(bw * 0.36)
        d.line([(ax, top - 2), (ax, top - 17)], fill=dark_c + (255,), width=1)
        d.line([(ax - 5, top - 13), (ax + 5, top - 13)], fill=dark_c + (255,), width=1)

        fl_h = bh // floors
        cols = max(3, bw // 22)
        for fl in range(floors):
            fy = top + 6 + fl * fl_h
            # Horizontal floor slab ledge
            d.rectangle([bx - 1, fy + fl_h - 3, bx + bw + 1, fy + fl_h - 2], fill=dark_c + (255,))
            for c in range(cols):
                wx = bx + 7 + c * ((bw - 24) // max(1, cols - 1))
                wy = fy + 2
                ww, wh = 11, min(9, fl_h - 8)
                d.rectangle([wx - 1, wy - 1, wx + ww + 1, wy + wh + 1], fill=dark_c + (255,))
                roll = rng.random()
                if roll < 0.30:
                    wc = (232, 186, 114, 255)
                    d.rectangle([wx, wy, wx + ww, wy + wh], fill=wc)
                    de.rectangle([wx + 1, wy + 1, wx + ww - 1, wy + wh - 1], fill=(224, 172, 98, 255))
                elif roll < 0.44:
                    wc = (158, 198, 214, 255)
                    d.rectangle([wx, wy, wx + ww, wy + wh], fill=wc)
                    de.rectangle([wx + 1, wy + 1, wx + ww - 1, wy + wh - 1], fill=(128, 174, 194, 255))
                else:
                    d.rectangle([wx, wy, wx + ww, wy + wh], fill=(44, 52, 60, 255))
                # Delicate mullion divider
                d.line([(wx + ww // 2, wy), (wx + ww // 2, wy + wh)], fill=dark_c + (255,), width=1)
                if rng.random() < 0.38 and wx + ww + 6 < bx + bw - 10:
                    ax0 = wx + ww + 2
                    d.rectangle([ax0, wy + 3, ax0 + 4, wy + 7], fill=lit_c + (255,))

    img.save(os.path.join(ART_MID, "modern_apartments.png"))
    em.save(os.path.join(ART_MID, "modern_apartments_emission.png"))
    build_sobel_normal(img, 2.2).save(os.path.join(ART_MID, "modern_apartments_normal.png"))


if __name__ == "__main__":
    process_generated_plates()
    synth_painterly_modern_apartments()
    print("CITY_PACK_BUILD ok=true")
