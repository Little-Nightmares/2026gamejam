#!/usr/bin/env python3

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

from generate_pixel_normals import bake_facade, bake_prop


def main() -> None:
    parser = argparse.ArgumentParser(description="Bake the normal maps defined by a COSArt recipe.")
    parser.add_argument("recipe", type=Path)
    args = parser.parse_args()
    recipe = json.loads(args.recipe.read_text(encoding="utf-8"))
    output = args.recipe.parent / "贴图"
    for component in recipe["components"]:
        mode = component.get("normal")
        if not mode:
            continue
        name = component["id"]
        with Image.open(output / f"{name}.png") as image:
            rgba = np.asarray(image.convert("RGBA"))
        if mode == "facade":
            result = bake_facade(rgba, **component.get("normalOptions", {}))
        elif mode in {"box", "dome", "character"}:
            result = bake_prop(rgba, mode=mode)
        else:
            raise ValueError(f"Unknown normal map mode for {name}: {mode}")
        result.save(output / f"{name}_normal.png")
        print(f"{name}: {result.width}×{result.height} {mode}")


if __name__ == "__main__":
    main()
