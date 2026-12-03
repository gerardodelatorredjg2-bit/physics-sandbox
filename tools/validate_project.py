#!/usr/bin/env python3
"""Lightweight repository sanity checks; this is not a Godot/GDScript compiler."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
REQUIRED = [
    "project.godot",
    "scenes/main.tscn",
    "scripts/main.gd",
    "scripts/granular_world.gd",
    "export_presets.cfg",
    "assets/app_icon.svg",
]
errors: list[str] = []

for relative in REQUIRED:
    if not (ROOT / relative).is_file():
        errors.append(f"Missing required file: {relative}")

project = (ROOT / "project.godot").read_text(encoding="utf-8") if (ROOT / "project.godot").exists() else ""
scene = (ROOT / "scenes/main.tscn").read_text(encoding="utf-8") if (ROOT / "scenes/main.tscn").exists() else ""
export = (ROOT / "export_presets.cfg").read_text(encoding="utf-8") if (ROOT / "export_presets.cfg").exists() else ""
world = (ROOT / "scripts/granular_world.gd").read_text(encoding="utf-8") if (ROOT / "scripts/granular_world.gd").exists() else ""
main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8") if (ROOT / "scripts/main.gd").exists() else ""

if 'run/main_scene="res://scenes/main.tscn"' not in project:
    errors.append("project.godot does not point to scenes/main.tscn")
if 'path="res://scripts/main.gd"' not in scene:
    errors.append("main.tscn does not attach scripts/main.gd")
for abi in ("architectures/armeabi-v7a=true", "architectures/arm64-v8a=true"):
    if abi not in export:
        errors.append(f"Android universal preset missing ABI: {abi}")
for method in ("paint_screen", "reset_world", "_simulate_step", "_step_granular", "_step_liquid"):
    if not re.search(rf"\bfunc\s+{re.escape(method)}\s*\(", world):
        errors.append(f"Granular simulation is missing {method}()")
for method in ("_build_hud", "_paint", "_toggle_pause", "_reset"):
    if not re.search(rf"\bfunc\s+{re.escape(method)}\s*\(", main):
        errors.append(f"Main controller is missing {method}()")

atlas_dir = ROOT / "assets/sprites/generated_pack"
for atlas in ("ice_biome_atlas_128.png", "lava_biome_atlas_128.png"):
    if not (atlas_dir / atlas).is_file():
        errors.append(f"Missing sprite atlas: assets/sprites/generated_pack/{atlas}")

if errors:
    print("Project validation FAILED:")
    for error in errors:
        print(f" - {error}")
    sys.exit(1)

print("Project structure OK: Godot scene, scripts, included sprite atlases, and ARMv7/ARM64 export preset found.")
print("Note: this check does not compile GDScript or generate/test an APK.")
