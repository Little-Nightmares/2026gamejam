"""Validate a staged street-art batch and register its approved PNGs."""

import argparse
import json
import re
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art" / "cosart"
MANIFEST = ART / "pack_street_manifest.json"
TIERS = dict(zip(("XL", "L", "M", "S", "XS"), ("xl_buildings", "l_structures", "m_props", "s_clutter", "xs_decals")))
LONG_EDGE = {"L": (256, 512), "M": (128, 256), "S": (64, 128), "XS": (32, 96)}
PREFIXES = {"ancient": "anc", "modern": "mod", "future": "fut", "common": "com"}
COMMON = {"foliage": "foliage", "water": "water_edge", "light": "lighting", "sky": "sky_far"}
SCENES = {"road", "ancient", "workshop", "alley", "dock", "modern", "ferry_deck", "future"}
FIELDS = ("path", "era", "scenes", "tier", "anchor_bottom_px", "has_emissive_parts", "notes")
FOURTH_VARIANTS = {
    "anc_prop_shop_banner_pole_v04.png",
    "anc_decal_hanging_lantern_v04.png",
    "mod_decal_shop_lightbox_v04.png",
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inspect_asset(entry, staging):
    data = {field: entry[field] for field in FIELDS}
    era = data["era"]
    tier = data["tier"]
    path = Path(data["path"])
    require(len(path.parts) == 5 and path.parts[:3] == ("art", "cosart", f"pack_street_{era}"), "invalid path")
    match = re.fullmatch(rf"{PREFIXES[era]}_([a-z0-9]+)(?:_[a-z0-9]+)+_v(0[1-4])\.png", path.name)
    require(match is not None, "invalid filename")
    require(match[2] != "04" or path.name in FOURTH_VARIANTS, "fourth variant is not in the brief")
    folder = COMMON[match[1]] if era == "common" else TIERS[tier]
    require(path.parent.name == folder, "incorrect tier or common folder")
    require(data["scenes"] and set(data["scenes"]) <= SCENES, "invalid scene selection")
    require(data["anchor_bottom_px"] == 4, "expected four transparent bottom rows")
    require(type(data["has_emissive_parts"]) is bool, "missing emissive flag")
    original = staging / path.name if staging else ROOT / path
    with Image.open(original) as image:
        require(image.format == "PNG" and image.mode == "RGBA", "expected RGBA PNG")
        image.verify()
    with Image.open(original) as image:
        image.load()
        width, height = image.size
        if tier == "XL":
            require(512 <= width <= 1024 and 384 <= height <= 768, "outside XL canvas range")
        else:
            low, high = LONG_EDGE[tier]
            require(low <= max(width, height) <= high, f"outside {tier} long-edge range")
        red, green, blue, alpha = image.split()
        require(alpha.histogram()[0] >= width * height * .02, "less than 2% transparent pixels")
        bbox = alpha.getbbox()
        require(bbox is not None and alpha.getextrema()[1] >= 32, "empty or nearly invisible sprite")
        left, top, right, bottom = bbox
        require(left >= 2 and top >= 2 and right <= width - 2, "potential top or side cropping")
        require(height - bottom == data["anchor_bottom_px"], "bottom anchor mismatch")
        clear = alpha.point(lambda n: 255 if n == 0 else 0)
        require(not Image.composite(ImageChops.lighter(red, ImageChops.lighter(green, blue)),
                                    Image.new("L", image.size), clear).getbbox(), "nonzero RGB under clear pixels")
        visible = alpha.point(lambda n: 255 if n >= 16 else 0)
        edge = ImageChops.subtract(visible, visible.filter(ImageFilter.MinFilter(5)))
        white_threshold = 190 if path.parent.name == "foliage" else 225
        near_white = ImageChops.darker(red, ImageChops.darker(green, blue)).point(
            lambda n: 255 if n >= white_threshold else 0
        )
        halo = ImageChops.multiply(edge, near_white)
        # A handful of white reflections is acceptable. A tracing of the cutout is not.
        require(halo.histogram()[255] <= max(8, edge.histogram()[255] * .035), "potential white halo on the outer two pixels")
    data.update(width=width, height=height)
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("entries", type=Path, nargs="?", help="batch inventory JSON")
    parser.add_argument("--batch", choices=list("ABCDE"))
    parser.add_argument("--staging", type=Path)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    current = json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {"assets": [], "batches": {}}
    if args.publish and not (args.entries and args.batch and args.staging):
        parser.error("--publish requires entries, --batch and --staging")
    entries = json.loads(args.entries.read_text(encoding="utf-8-sig")) if args.entries else current["assets"]
    passed = []
    seen = set()
    for entry in entries:
        try:
            require(entry["path"] not in seen, "duplicate inventory path")
            seen.add(entry["path"])
            passed.append(inspect_asset(entry, args.staging))
        except (KeyError, ValueError, OSError, SyntaxError) as error:
            print(f"FAIL {entry.get('path')}: {error}")
    print(f"Batch {args.batch or 'all'}: {len(passed)}/{len(entries)} passed")
    if not entries or len(passed) != len(entries):
        return 1
    if args.publish:
        known = {item["path"]: item for item in current["assets"]}
        for entry in passed:
            destination = ROOT / entry["path"]
            source = args.staging / destination.name
            require(not destination.exists() or destination.read_bytes() == source.read_bytes(),
                    f"destination already exists: {destination}")
        for entry in passed:
            destination = ROOT / entry["path"]
            destination.parent.mkdir(parents=True, exist_ok=True)
            if not destination.exists():
                destination.write_bytes((args.staging / destination.name).read_bytes())
            known[entry["path"]] = entry
        current["assets"] = list(known.values())
        current["batches"][args.batch] = {"passed": len(passed), "expected": len(entries)}
        pending = MANIFEST.with_suffix(".json.tmp")
        pending.write_text(json.dumps(current, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        pending.replace(MANIFEST)
    elif not args.entries:
        require(passed == current["assets"], "manifest dimensions do not match decoded images")
        disk = {path.relative_to(ROOT).as_posix() for path in ART.glob("pack_street_*/*/*.png")}
        require(disk == seen, "manifest paths do not match the art directories")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
