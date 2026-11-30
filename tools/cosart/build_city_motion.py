"""Build pixel-aligned gait atlases from the approved COSArt citizen poses."""

from math import floor, pi, sin
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art/cosart/chr_npc_citizens"
OUTPUT = ROOT / "art/city_motion"
COLS, ROWS = 4, 3

# Cut row, back foot center and front foot center in the source canvas.
# Both feet are redrawn from their respective source pixels on a 2-pixel grid.
LEGS = {
    "ancient_canal_guard": (130, 56, 98),
    "ancient_market_neighbour": (140, 56, 92),
    "ancient_river_porter": (132, 55, 102),
    "future_lantern_child": (138, 57, 84),
    "future_night_maintainer": (132, 58, 94),
    "modern_commuter": (142, 62, 96),
    "modern_schoolchild": (136, 64, 93),
    "modern_waiting_patient": (144, 66, 88),
    "anan": (128, 51, 98),
}
WHEELS = {"future_district_delegate": (56, 148), "modern_wheelchair_elder": (58, 148)}


def nearest_two(value):
    return 2 * round(value / 2)


def foot(phase, stride):
    if phase < 0.5:
        return stride * (1 - 4 * phase), 0.0
    swing = (phase - 0.5) * 2
    smooth = swing * swing * (3 - 2 * swing)
    return stride * (2 * smooth - 1), sin(pi * swing) * 9


def walking_frame(source, pose, phase):
    cut, back_x, front_x = LEGS[pose]
    ground = source.getbbox()[3]
    midpoint = (back_x + front_x) * 0.5
    stride = 16.0
    offsets = [foot(phase, stride), foot((phase + 0.5) % 1, stride)]
    body_y = -2 if 0.18 < phase % 0.5 < 0.34 else 0
    canvas = Image.new("RGBA", source.size)
    canvas.paste(source.crop((0, 0, source.width, cut)), (0, body_y))
    for leg, origin in enumerate((back_x, front_x)):
        dx, lift = offsets[leg]
        dx += midpoint - origin
        for y in range(cut + body_y, ground):
            # Inverse sampling fills each scanline through a bent knee.
            span = ground - cut
            factor = (y - cut - body_y) / span
            source_y = y - body_y + (lift + body_y) * max(0.0, factor) ** 1.4
            if not cut <= source_y < ground:
                continue
            shift = nearest_two(dx * max(0.0, factor) ** 1.15)
            start, end = (0, int(midpoint)) if leg == 0 else (int(midpoint), source.width)
            for x in range(start, end):
                pixel = source.getpixel((x, min(ground - 1, floor(source_y))))
                if pixel[3] >= 120 and 0 <= x + shift < source.width:
                    if leg == 0:
                        pixel = tuple(round(c * 0.87) for c in pixel[:3]) + (pixel[3],)
                    canvas.putpixel((x + shift, y), pixel)
    grounded = Image.new("RGBA", canvas.size)
    grounded.paste(canvas, (0, 168 - canvas.getbbox()[3]))
    return grounded


def rolling_frame(source, pose, frame):
    from PIL import ImageDraw

    cx, cy = WHEELS[pose]
    result = source.copy()
    draw = ImageDraw.Draw(result)
    # Draw spokes within the wheel rim while retaining chassis and silhouette.
    draw.ellipse((cx-11, cy-11, cx+11, cy+11), fill=(42, 47, 48, 255))
    from math import cos
    for i in range(6):
        angle = (i / 6 + frame / 12) * 2 * pi
        draw.line((cx, cy, cx+round(cos(angle)*11), cy+round(sin(angle)*11)),
                  fill=(95, 101, 103, 255), width=2)
    draw.rectangle((cx-2, cy-2, cx+2, cy+2), fill=(137, 140, 132, 255))
    return result


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for archetype in (*(pose for pose in LEGS if pose != "anan"), *WHEELS):
        for suffix in ("", "_dye_02", "_dye_03"):
            stem = archetype + "_move" + suffix
            source = Image.open(SOURCE / (stem + ".png")).convert("RGBA")
            width, height = source.size
            atlas = Image.new("RGBA", (width * COLS, height * ROWS))
            for i in range(COLS * ROWS):
                if archetype in WHEELS:
                    pose = rolling_frame(source, archetype, i)
                else:
                    pose = walking_frame(source, archetype, i / (COLS * ROWS))
                atlas.paste(pose, (i % COLS * width, i // COLS * height))
            atlas.save(OUTPUT / (stem + ".png"), optimize=True)
    anan = Image.open(SOURCE.parent / "chr_a03_anan/run_after_light.png").convert("RGBA")
    width, height = anan.size
    atlas = Image.new("RGBA", (width * COLS, height * ROWS))
    for i in range(COLS * ROWS):
        atlas.paste(walking_frame(anan, "anan", i / (COLS * ROWS)),
                    (i % COLS * width, i // COLS * height))
    atlas.save(OUTPUT / "run_after_light.png", optimize=True)


if __name__ == "__main__":
    main()
