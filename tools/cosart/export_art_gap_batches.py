"""Export approved batch 2/3 native masters, normals and emission masks.

Usage: python tools/cosart/export_art_gap_batches.py --batch all
Run sync_assets.py afterwards. Native masters are the approved authored pixels,
including line repairs and raster lettering, and need no machine-local fonts.
"""
from __future__ import annotations

import argparse
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('pixel_normals', ROOT / 'tools/cinematic/generate_pixel_normals.py')
normals = importlib.util.module_from_spec(spec)
spec.loader.exec_module(normals)


def limit_palette(image: Image.Image) -> Image.Image:
    """Merge only rare repair colors, preserving silhouettes and alpha exactly."""
    rgba = np.array(image)
    opaque = rgba[..., 3] > 0
    colors, counts = np.unique(rgba[opaque, :3], axis=0, return_counts=True)
    while len(colors) > 24:
        index = int(np.argmin(counts))
        distance = np.sum((colors.astype(float) - colors[index]) ** 2, axis=1)
        distance[index] = np.inf
        nearest = int(np.argmin(distance))
        selected = opaque & np.all(rgba[..., :3] == colors[index], axis=2)
        rgba[selected, :3] = colors[nearest]
        counts[nearest] += counts[index]
        colors = np.delete(colors, index, axis=0)
        counts = np.delete(counts, index)
    return Image.fromarray(rgba)


def export(batch: int) -> None:
    pack = ROOT / 'COSArt/场景与建筑/跨时代' / f'art_gap_batch{batch}'
    recipe = json.loads((pack / 'recipe.json').read_text(encoding='utf8'))
    output = pack / '贴图'
    output.mkdir(exist_ok=True)
    emissions = 0
    for component in recipe['components']:
        stem = component['id']
        image = limit_palette(Image.open(pack / component['source']).convert('RGBA'))
        rgba = np.array(image)
        normal = Image.new('RGB', image.size, (128, 128, 255))
        if component['normal'] != 'flat':
            normal = normals.bake_prop(rgba, component['normal'])
        image.save(output / f'{stem}.png')
        normal.save(output / f'{stem}_normal.png')
        assert normal.size == image.size
        if component.get('emissionSource'):
            light = Image.open(pack / component['emissionSource']).convert('RGBA')
            assert light.size == image.size and light.getbbox(), stem
            assert not np.any((np.array(light)[..., 3] > 0) & (rgba[..., 3] == 0)), stem
            light.save(output / f'{stem}_emission.png')
            emissions += 1
    print(f'ART_GAP_BATCH{batch}_EXPORT textures={len(recipe["components"])} normals={len(recipe["components"])} emissions={emissions}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--batch', choices=['2', '3', 'all'], default='all')
    args = parser.parse_args()
    for number in ([2, 3] if args.batch == 'all' else [int(args.batch)]):
        export(number)
