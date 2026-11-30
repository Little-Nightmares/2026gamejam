"""Check literal res:// dependencies without treating local output paths as inputs."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
DIRECTORIES = ("scenes", "scripts", "shaders", "resources", "data", "tests", "tools")
TEXT_SUFFIXES = {".tscn", ".tres", ".gd", ".gdshader", ".json", ".cjs", ".godot"}
files = [ROOT / "project.godot"]
for directory in DIRECTORIES:
    files.extend(p for p in (ROOT / directory).rglob("*") if p.suffix in TEXT_SUFFIXES)

missing = []
references = 0
for file in files:
    for relative in re.findall(r'''res://([^\s"'(),;]+)''', file.read_text(encoding="utf-8")):
        relative = relative.rstrip("]")
        if relative.endswith("/") and (ROOT / relative).is_dir():
            continue
        if relative == ".runtime" or relative.startswith(".runtime/"):
            continue
        references += 1
        if not (ROOT / relative).is_file():
            missing.append(f"{file.relative_to(ROOT).as_posix()}: {relative}")

for failure in missing:
    print("MISSING", failure)
print(f"RESOURCE REFERENCES files={len(files)} references={references} missing={len(missing)}")
sys.exit(bool(missing))
