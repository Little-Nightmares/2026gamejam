#!/usr/bin/env python3

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def main() -> None:
    parser = argparse.ArgumentParser(description="Render exact Chinese glyphs within a Codixel sprite.")
    parser.add_argument("recipe", type=Path)
    parser.add_argument("--font", type=Path, required=True)
    args = parser.parse_args()
    recipe = json.loads(args.recipe.read_text(encoding="utf-8"))
    output = args.recipe.parent / "贴图"
    font = ImageFont.truetype(str(args.font), 72)
    for lettering in recipe.get("lettering", []):
        sprite = output / f'{lettering["id"]}.png'
        with Image.open(sprite) as raw:
            image = raw.convert("RGBA")
        center, y = lettering["anchor"]
        size = lettering["size"]
        for index, character in enumerate(lettering["text"]):
            glyph = Image.new("L", (108, 108))
            ImageDraw.Draw(glyph).text((6, 6), character, font=font, fill=255)
            glyph = glyph.crop(glyph.getbbox())
            glyph.thumbnail((size, size), Image.Resampling.LANCZOS)
            edge = glyph.point(lambda value: 120 if value >= 100 else 0)
            inset = glyph.point(lambda value: 185 if value >= 100 else 0)
            left = center - glyph.width // 2
            top = y + index * lettering["step"]
            image.paste((159, 163, 161, 255), (left, top + 1), edge)
            image.paste((53, 58, 61, 255), (left, top), inset)
        image.save(sprite)


if __name__ == "__main__":
    main()
