#!/usr/bin/env python3

import hashlib
import json
from collections import Counter
from pathlib import Path
from urllib.parse import quote

from openpyxl import load_workbook


ROOT = Path(__file__).resolve().parents[2]
WORKBOOK = ROOT / "docs/永昌刻痕_美术资产清单_v1.0.0.xlsx"
COSART = ROOT / "COSArt"
SHEETS = {
    "场景与建筑资产": "场景与建筑",
    "角色与NPC精灵": "角色与NPC",
    "道具与交互物件": "道具与交互",
    "小游戏与UI素材": "小游戏与UI",
}


def cell(value: object) -> str:
    return str(value or "").replace("|", "\\|").replace("\n", "<br>")


def main() -> None:
    workbook = load_workbook(WORKBOOK, read_only=True, data_only=True)
    lines = ["# 《永昌刻痕》COSArt 资产索引", "", "分类及优先级取自项目美术清单。状态以资产包的验证记录为准。", ""]
    counts: Counter[str] = Counter()
    seen: set[str] = set()
    for sheet, category in SHEETS.items():
        rows = iter(workbook[sheet].values)
        headers = next(rows)
        lines.extend([f"## {category}", "", "| 资产 ID | 时代 | 优先级 | 工作簿要求 | COSArt 状态 |", "| --- | --- | --- | --- | --- |"])
        for row in rows:
            if not row[0]:
                continue
            identifier, era = row[:2]
            if identifier in seen:
                raise ValueError(f"Duplicate asset ID: {identifier}")
            seen.add(identifier)
            folder = COSART / category / era / identifier
            record = folder / "验收.json"
            status = "待制作"
            if record.is_file():
                result = json.loads(record.read_text(encoding="utf-8"))
                if result["id"] != identifier:
                    raise ValueError(f"Mismatched asset ID: {record}")
                for filename in result["files"]:
                    if not (folder / filename).is_file():
                        raise FileNotFoundError(folder / filename)
                for component in result.get("components", []):
                    for filename, digest in component["files"].items():
                        actual = hashlib.sha256((folder / filename).read_bytes()).hexdigest()
                        if actual != digest:
                            raise ValueError(f"Asset changed after validation: {folder / filename}")
                status = result["status"]
            elif folder.is_dir():
                status = "制作中"
            counts[status] += 1
            label = f"`{identifier}`"
            if folder.is_dir():
                label = f"[{identifier}]({quote(folder.relative_to(COSART).as_posix())})"
            description = " · ".join(cell(value) for value in row[2:-2] if value is not None)
            priority = row[headers.index("优先级")]
            lines.append(f"| {label} | {cell(era)} | {cell(priority)} | {description} | {cell(status)} |")
        lines.append("")
    workbook.close()
    lines[4:4] = [f"工作簿共 {len(seen)} 项。" + "，".join(f"{key} {value} 项" for key, value in counts.items()) + "。", ""]
    (COSART / "资产索引.md").write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    main()
