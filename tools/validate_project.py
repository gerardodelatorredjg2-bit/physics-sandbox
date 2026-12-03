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
    "assets/sprites/generated_pack/terrain_atlas_128.png",
    "assets/sprites/generated_pack/ice_biome_atlas_128.png",
    "assets/sprites/generated_pack/lava_biome_atlas_128.png",
    "assets/sprites/generated_pack/physics_objects_atlas_128.png",
    "assets/sprites/generated_pack/mechanisms_explosives_atlas_128.png",
    "assets/sprites/generated_pack/materials_tools_atlas_128.png",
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
for method in ("_build_hud", "_paint", "_toggle_pause", "_reset", "_layout_world"):
    if not re.search(rf"\bfunc\s+{re.escape(method)}\s*\(", main):
        errors.append(f"Main controller is missing {method}()")

if 'window/handheld/orientation=0' not in project:
    errors.append("Landscape orientation is not enabled")
if 'window/stretch/aspect="expand"' not in project:
    errors.append("Panoramic landscape expansion is not enabled")
if "const GRID_H: int = 74" not in world or "const SIM_HZ: float = 20.0" not in world:
    errors.append("Low-end simulation grid/rate is not configured")
if "const RENDER_HZ: float = 15.0" not in world:
    errors.append("Low-end rendering cadence is not configured")

atlas_dir = ROOT / "assets/sprites/generated_pack"
for atlas in ("terrain_atlas_128.png", "ice_biome_atlas_128.png", "lava_biome_atlas_128.png", "physics_objects_atlas_128.png", "mechanisms_explosives_atlas_128.png", "materials_tools_atlas_128.png"):
    if not (atlas_dir / atlas).is_file():
        errors.append(f"Missing sprite atlas: assets/sprites/generated_pack/{atlas}")

if errors:
    print("Project validation FAILED:")
    for error in errors:
        print(f" - {error}")
    sys.exit(1)

print("Project structure OK: Godot scene, scripts, included sprite atlases, and ARMv7/ARM64 export preset found.")
print("Note: this check does not compile GDScript or generate/test an APK.")
