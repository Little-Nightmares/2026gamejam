#!/usr/bin/env python3

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def put_text(image: Image.Image, text: str, center: tuple, size: int, color: tuple, font: ImageFont.ImageFont) -> None:
    mask = Image.new("L", (180, 100))
    ImageDraw.Draw(mask).text((8, 8), text, font=font, fill=255)
    glyph = mask.crop(mask.getbbox())
    glyph.thumbnail((size, size), Image.Resampling.LANCZOS)
    solid = glyph.point(lambda value: 255 if value > 101 else 0)
    position = (center[0] - glyph.width // 2, center[1] - glyph.height // 2)
    image.paste(color + (255,), position, solid)


def main() -> None:
    parser = argparse.ArgumentParser(description="Create the labeled COSArt Chinese chess board and 14 pieces.")
    parser.add_argument("recipe", type=Path)
    parser.add_argument("--font", type=Path, required=True)
    args = parser.parse_args()
    directory = args.recipe.parent
    recipe = json.loads(args.recipe.read_text(encoding="utf-8"))
    data = recipe["placement"]
    font = ImageFont.truetype(str(args.font), 60)
    exports = {}
    with Image.open(directory / "贴图/board_grain.png") as raw:
        board = raw.convert("RGBA")
    for entry in data["riverLabels"]:
        put_text(board, entry["label"], entry["position"], 27, (84, 61, 40), font)
    exports["board_xiangqi"] = board
    for team, pieces in data["glyphs"].items():
        with Image.open(directory / f"贴图/piece_{team}_blank.png") as raw:
            plain = raw.convert("RGBA")
        for role, glyph in pieces.items():
            piece = plain.copy()
            put_text(piece, glyph, (8, 7), 10, tuple(data["pieceColors"][team]), font)
            exports[f"piece_{team}_{role}"] = piece
    recipe["components"] = [part for part in recipe["components"] if part["id"] not in exports]
    for name, image in exports.items():
        source = f"母版/{name}.png"
        image.save(directory / source)
        image.save(directory / f"贴图/{name}.png")
        recipe["components"].append({"id": name, "source": source, "canvas": image.size, "nativePixelMaster": True})
    data["board"] = "board_xiangqi"
    data["pieceOrder"] = [name for name in exports if name.startswith("piece_")]
    args.recipe.write_text(json.dumps(recipe, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
