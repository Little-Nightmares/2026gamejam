"""Finish approved native pixels and bake batch 1. Run sync_assets.py afterwards."""
from pathlib import Path
import importlib.util
import json

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / 'COSArt/场景与建筑/跨时代/art_gap_batch1'
OUTPUT = PACK / '贴图'
spec = importlib.util.spec_from_file_location('pixel_normals', ROOT / 'tools/cinematic/generate_pixel_normals.py')
normals = importlib.util.module_from_spec(spec)
spec.loader.exec_module(normals)

# Localized light-bearing regions. Neutral walls, foliage and paving never emit.
LIGHT_REGIONS = {
    'ancient_teahouse_2f': [(19, 29, 27, 43), (178, 31, 187, 47), (49, 32, 56, 43), (64, 32, 71, 43), (79, 32, 86, 43)],
    'modern_residential_blocks_a': [(28, 103, 50, 120), (131, 75, 154, 93), (132, 162, 155, 182), (253, 166, 275, 181), (298, 123, 320, 137)],
    'modern_residential_blocks_b': [(35, 65, 55, 82), (117, 100, 138, 119), (203, 63, 226, 81), (263, 103, 283, 120), (296, 64, 317, 82)],
    'modern_arcade_shops': [(68, 28, 77, 62), (80, 35, 119, 68)],
    'future_lantern_workshop_2f': [(20, 31, 27, 39), (31, 32, 37, 40), (45, 23, 52, 30), (109, 27, 133, 34), (150, 32, 162, 37)],
    'future_control_hub_2f': [(34, 19, 46, 20), (64, 20, 76, 21), (104, 20, 117, 21), (140, 19, 154, 20), (31, 37, 164, 38)],
    'future_deck_girder_pixel': [(40, 20, 63, 26), (112, 20, 137, 26)],
    'future_glass_balustrade_fg': [(149, 2, 157, 21)],
}


def finish_pixels(stem, image):
    draw = ImageDraw.Draw(image)
    if stem == 'ancient_rice_warehouse':
        # Pulley center to the basket rim. One continuous native-pixel rope.
        draw.line([(171, 43), (171, 70)], fill=(130, 106, 73, 255), width=1)
        draw.line([(171, 64), (165, 70)], fill=(130, 106, 73, 255), width=1)
        draw.line([(171, 64), (177, 70)], fill=(130, 106, 73, 255), width=1)
    elif stem == 'ancient_willow_curtain_fg':
        pixels = np.array(image)
        # Four restrained foreground tones eliminate near-white leaf-edge noise.
        luminance = pixels[..., :3].mean(axis=2)
        ramp = np.array([(14, 28, 28), (20, 39, 36), (28, 51, 43), (38, 64, 50)], dtype=np.uint8)
        pixels[..., :3] = ramp[np.clip((luminance / 64).astype(int), 0, 3)]
        image = Image.fromarray(pixels)
    elif stem == 'modern_viaduct_pier_fg':
        draw.line([(0, 2), (95, 2)], fill=(120, 121, 112, 255), width=1)
    elif stem == 'future_glass_balustrade_fg':
        draw.line([(5, 24), (155, 24)], fill=(133, 106, 76, 255), width=1)
    return image


def split_glass(image):
    glass = Image.new('RGBA', image.size)
    pixels = np.array(image)
    layer = np.array(glass)
    # Keep posts, fasteners and both rails opaque in the frame texture.
    for left, right in [(8, 39), (43, 74), (78, 109), (113, 145)]:
        region = pixels[28:49, left:right]
        layer[28:49, left:right] = region
        layer[28:49, left:right, 3] = np.where(region[..., 3] > 0, 72, 0)
        pixels[28:49, left:right] = 0
    return Image.fromarray(pixels), Image.fromarray(layer)


def emission(stem, image):
    pixels = np.array(image)
    rgb = pixels[..., :3].astype(float)
    allowed = Image.new('L', image.size)
    draw = ImageDraw.Draw(allowed)
    for rect in LIGHT_REGIONS[stem]:
        draw.rectangle(rect, fill=255)
    warm = (rgb[..., 0] > rgb[..., 2] * 1.13) & (rgb[..., 0] > 110) & (rgb[..., 1] > 72)
    cool = (rgb[..., 2] > rgb[..., 0] * 1.08) & (rgb[..., 1] > 110)
    selected = (np.array(allowed) > 0) & (pixels[..., 3] > 0)
    if stem.startswith('modern_residential'):
        # Explicitly selected windows include cool, unlit source panes.
        pixels[selected, :3] = (218, 178, 112)
    else:
        selected &= warm | cool
    pixels[~selected] = 0
    return Image.fromarray(pixels)


def bake(stem, image):
    rgba = np.array(image)
    is_facade = any(part in stem for part in ['teahouse', 'warehouse', 'community', 'arcade', 'residential'])
    normal = normals.bake_facade(rgba) if is_facade else normals.bake_prop(rgba, 'box')
    normal.save(OUTPUT / f'{stem}_normal.png')
    image.save(OUTPUT / f'{stem}.png')


def main():
    OUTPUT.mkdir(exist_ok=True)
    entries = json.loads((PACK / '母版/entries.json').read_text(encoding='utf8'))
    for entry in entries:
        stem = entry['stem']
        image = finish_pixels(stem, Image.open(PACK / '像素母版' / f'{stem}.png').convert('RGBA'))
        if stem == 'future_glass_balustrade_fg':
            image, glass = split_glass(image)
            bake('future_glass_balustrade_glass', glass)
        bake(stem, image)
        if stem in LIGHT_REGIONS:
            light = emission(stem, image)
            assert light.getbbox(), f'Empty emission for {stem}'
            light.save(OUTPUT / f'{stem}_emission.png')
    recipe = {'id': 'art_gap_batch1', 'components': entries,
              'rebuild': ['node tools/cosart/build_art_gap_batch1.cjs <codixel-core>',
                          'python tools/cosart/export_art_gap_batch1.py',
                          'python tools/cosart/sync_assets.py']}
    (PACK / 'recipe.json').write_text(json.dumps(recipe, ensure_ascii=False, indent=2), encoding='utf8')
    print(f'ART_GAP_EXPORT bases=18 glass=1 normals=19 emissions=8 files={len(list(OUTPUT.glob("*.png")))}')


if __name__ == '__main__':
    main()
