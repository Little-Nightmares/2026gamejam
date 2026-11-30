"""Selectively sync runtime PNG textures from COSArt/ into art/cosart/<asset_id>/ and emit data/cosart_manifest.json."""
from __future__ import annotations

import json
import shutil
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
COSART = ROOT / "COSArt"
DEST = ROOT / "art" / "cosart"
MANIFEST = ROOT / "data" / "cosart_manifest.json"


def sync() -> None:
    if not COSART.exists():
        raise SystemExit(f"Missing COSArt directory: {COSART}")
    DEST.mkdir(parents=True, exist_ok=True)
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)

    manifest: dict[str, dict] = {}
    copied = 0
    skipped = 0

    for recipe_path in sorted(COSART.rglob("recipe.json")):
        pack_dir = recipe_path.parent
        asset_id = pack_dir.name
        tex_dir = pack_dir / "贴图"
        if not tex_dir.exists():
            continue

        rel_parts = pack_dir.relative_to(COSART).parts
        category = rel_parts[0] if len(rel_parts) > 0 else ""
        era = rel_parts[1] if len(rel_parts) > 1 else ""

        out_dir = DEST / asset_id
        out_dir.mkdir(parents=True, exist_ok=True)

        textures_info: dict[str, dict] = {}
        for png in sorted(tex_dir.glob("*.png")):
            target = out_dir / png.name
            if not target.exists() or target.stat().st_size != png.stat().st_size or target.stat().st_mtime < png.stat().st_mtime:
                shutil.copy2(png, target)
                copied += 1
            else:
                skipped += 1

            if png.name.endswith("_normal.png") or png.name.endswith("_emission.png"):
                continue
            with Image.open(png) as im:
                w, h = im.size
            stem = png.stem
            textures_info[stem] = {
                "path": f"res://art/cosart/{asset_id}/{png.name}",
                "width": w,
                "height": h,
                "normal": f"res://art/cosart/{asset_id}/{stem}_normal.png" if (tex_dir / f"{stem}_normal.png").exists() else "",
                "emission": f"res://art/cosart/{asset_id}/{stem}_emission.png" if (tex_dir / f"{stem}_emission.png").exists() else "",
            }

        manifest[asset_id] = {
            "category": category,
            "era": era,
            "textures": textures_info,
        }

    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"COSART_SYNC packs={len(manifest)} copied={copied} skipped={skipped}")


if __name__ == "__main__":
    sync()
