#!/usr/bin/env python3

import argparse
import hashlib
import json
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageChops


def measure_animation(asset: Path, placement: dict) -> None:
    clips = placement.get("clips")
    if not clips:
        return
    _, anchor_y = placement["footAnchorPx"]
    assert list(clips) == placement["clip_order"], asset
    for clip, motion in clips.items():
        for file_key, region_key, point_key, size_key, factor in (
            ("texture", "frames", "handPoints", "gameFrame", 1),
            ("master", "masterFrames", "masterHandPoints", "masterFrame", 2),
        ):
            with Image.open(asset / motion[file_key]) as atlas:
                alpha = atlas.getchannel("A")
                assert not any(alpha.histogram()[1:-1]), motion[file_key]
                regions = motion[region_key]
                assert len(regions) == len(motion[point_key]), clip
                assert len(regions) == len({tuple(region) for region in regions}), clip
                for index, (x, y, width, height) in enumerate(regions):
                    assert [width, height] == placement[size_key], clip
                    assert (0 <= x <= atlas.width-width and 0 <= y <= atlas.height-height), clip
                    frame = alpha.crop((x, y, x+width, y+height))
                    bounds = frame.getbbox()
                    assert bounds and bounds[3] <= factor*anchor_y, (clip, index, bounds)
                    on_ground = clip in {"idle", "walk"} or (clip == "sprint" and index in {0, len(regions)//2})
                    if on_ground:
                        assert bounds[3] == factor*anchor_y, (clip, index, bounds)
                    hand_x, hand_y = motion[point_key][index]
                    assert frame.getpixel((hand_x, hand_y)) == 255, (clip, index, hand_x, hand_y)


def measure(asset: Path) -> list[dict]:
    recipe = json.loads((asset / "recipe.json").read_text(encoding="utf-8"))
    placement = recipe.get("placement", {})
    alpha_ranges = placement.get("alphaRanges", {})
    pose_order = placement.get("poseOrder")
    measure_animation(asset, placement)
    if pose_order:
        assert pose_order == [item["id"] for item in recipe["components"]], asset
        assert len(set(pose_order)) == len(pose_order), asset
    results = []
    for component in recipe["components"]:
        source = asset / component["source"]
        with Image.open(source) as master:
            assert "A" in master.getbands(), source
        identifier = component["id"]
        sprite = asset / "贴图" / f"{identifier}.png"
        with Image.open(sprite) as image:
            assert image.mode == "RGBA", sprite
            alpha = image.getchannel("A")
            assert alpha.getbbox(), sprite
            size = image.size
            if component.get("canvas"):
                assert size == tuple(component["canvas"]), sprite
            if component.get("footContactY") is not None:
                assert alpha.getbbox()[3] == component["footContactY"], sprite
                assert alpha.getextrema() == (0, 255), sprite
            if component.get("loopX"):
                width, height = size
                assert image.crop((0, 0, 1, height)).tobytes() == image.crop(
                    (width - 1, 0, width, height)
                ).tobytes(), sprite
            if identifier in alpha_ranges:
                values = [value for value, count in enumerate(alpha.histogram()) if value and count]
                assert (min(values), max(values)) == tuple(alpha_ranges[identifier]), sprite
            if component.get("emitsOver"):
                with Image.open(asset / "贴图" / f'{component["emitsOver"]}.png') as frame:
                    assert frame.size == size, sprite
                    assert not ImageChops.subtract(alpha, frame.getchannel("A")).getbbox(), sprite
        paths = [sprite]
        if component.get("normal"):
            normal = sprite.with_stem(sprite.stem + "_normal")
            with Image.open(normal) as image:
                assert image.mode == "RGB" and image.size == size, normal
            paths.append(normal)
        results.append({
            "id": identifier,
            "size": size,
            "files": {
                p.relative_to(asset).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in paths
            },
        })
    return results


def test_import(godot: str, assets: list[tuple[Path, list[dict]]]) -> None:
    with TemporaryDirectory(prefix="yongchang-cosart-import-") as directory:
        sandbox = Path(directory)
        (sandbox / "project.godot").write_text(
            'config_version=5\n\n[application]\nconfig/name="Yongchang COSArt Import QA"\n', encoding="utf-8"
        )
        expected = {}
        for asset, components in assets:
            for item in components:
                for file in item["files"]:
                    target = sandbox / asset.name / Path(file).name
                    target.parent.mkdir(exist_ok=True)
                    shutil.copy2(asset / file, target)
                    expected["res://" + target.relative_to(sandbox).as_posix()] = item["size"]
        (sandbox / "check.gd").write_text(
            'extends SceneTree\n\nfunc _initialize() -> void:\n'
            '\tvar dimensions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://expected.json"))\n'
            '\tfor resource in dimensions:\n'
            '\t\tvar texture: Texture2D = load(resource)\n'
            '\t\tvar size: Array = dimensions[resource]\n'
            '\t\tif texture == null or texture.get_size() != Vector2(size[0], size[1]):\n'
            '\t\t\tprinterr("Invalid texture: ", resource)\n'
            '\t\t\tquit(1)\n\t\t\treturn\n'
            '\tprint("Loaded ", dimensions.size(), " textures at expected dimensions")\n\tquit()\n',
            encoding="utf-8",
        )
        (sandbox / "expected.json").write_text(json.dumps(expected), encoding="utf-8")
        for arguments in (['--import'], ['--script', 'res://check.gd']):
            result = subprocess.run(
                [godot, "--headless", "--path", directory, *arguments],
                text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=True,
            )
            if "ERROR:" in result.stdout or "SCRIPT ERROR:" in result.stdout:
                raise RuntimeError(result.stdout)
            if "Loaded " in result.stdout:
                print(result.stdout.strip())


def main() -> None:
    parser = argparse.ArgumentParser(description="Verify COSArt PNG pairs and Godot import in a disposable project.")
    parser.add_argument("--godot", required=True)
    parser.add_argument("asset", type=Path, nargs="+")
    args = parser.parse_args()
    assets = [(asset, measure(asset)) for asset in args.asset]
    test_import(args.godot, assets)
    for asset, components in assets:
        print(json.dumps({"id": asset.name, "components": components}, ensure_ascii=False))


if __name__ == "__main__":
    main()
